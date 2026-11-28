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

  static Future<void> _preloadFirstVideoIfNeeded() async {
    if (AppAuth.instance.currentUser == null) return;

    try {
      final feedCandidates = await PostRepository().getInitialFeed(limit: 12);
      final firstVideo = feedCandidates.firstWhere(
        (post) => post.isReadyForPlayback && post.isPublished,
        orElse: () => throw Exception('no video'),
      );

      final url = firstVideo.videoUrl;
      if (url == null || url.isEmpty) return;

      final controller = videoControllerFor(url);
      await controller.initialize();
      await controller.seekTo(Duration.zero);
      await controller.setLooping(true);
      await controller.setVolume(0.0);
      await controller.pause();

      VideoPrewarmCache().put(url, controller);
    } catch (_) {}
  }
}
