import 'dart:async';

import '../core/backend/app_auth.dart';
import '../core/utils/media_source.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/create/data/generation_job_manager.dart';
import '../features/feed/data/post_repository.dart';
import '../features/feed/data/video_prewarm_cache.dart';
import '../features/profile/data/user_repository.dart';

class AppInitializer {
  static const Duration minSplashDuration = Duration(seconds: 2);

  static Future<void> initialize() async {
    final splashFuture = Future<void>.delayed(minSplashDuration);

    final authRepository = AuthRepository();
    final refreshedUser = await authRepository.reloadCurrentUser();

    if (refreshedUser != null) {
      final userRepository = UserRepository();
      final exists = await userRepository.userDocumentExists(refreshedUser.uid);
      // A signed-in account without a user doc is mid profile-setup; keep it.
      if (exists) {
        await GenerationJobManager().restoreActiveJobIfAny();
      }
    }

    final preloadFuture = _preloadFirstVideoIfNeeded();

    await Future.wait([splashFuture, preloadFuture]);
  }

  /// Number of feed reels warmed during the splash so the first swipes play
  /// instantly instead of showing a frozen first frame.
  static const int _prewarmCount = 4;

  /// The splash never waits longer than this for the warm-up.
  static const Duration _prewarmBudget = Duration(seconds: 4);

  static Future<void> _preloadFirstVideoIfNeeded() async {
    if (AppAuth.instance.currentUser == null) return;

    try {
      final feedCandidates = await PostRepository().getInitialFeed(limit: 12);
      final urls =
          feedCandidates
              .where((post) => post.isReadyForPlayback && post.isPublished)
              .map((post) => post.videoUrl)
              .whereType<String>()
              .where((url) => url.isNotEmpty)
              .take(_prewarmCount)
              .toList();
      if (urls.isEmpty) return;

      // In parallel; whatever is ready within the budget is handed to the
      // feed (FeedVideoOrchestrator takes them from VideoPrewarmCache).
      _prewarmOpen = true;
      final warmups = urls.map(_prewarm).toList();
      await Future.any([
        Future.wait(warmups),
        Future<void>.delayed(_prewarmBudget),
      ]);
      // Anything finishing later would duplicate a controller the feed has
      // already opened, so late finishers are disposed instead of cached.
      _prewarmOpen = false;
    } catch (_) {}
  }

  static bool _prewarmOpen = false;

  static Future<void> _prewarm(String url) async {
    try {
      final controller = videoControllerFor(url);
      await controller.initialize();
      await controller.seekTo(Duration.zero);
      await controller.setLooping(true);
      await controller.setVolume(0.0);
      await controller.pause();
      if (_prewarmOpen) {
        VideoPrewarmCache().put(url, controller);
      } else {
        await controller.dispose();
      }
    } catch (_) {}
  }
}
