import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:unreel/core/utils/media_source.dart';

import '../../../core/models/post_model.dart';
import 'video_prewarm_cache.dart';

class FeedVideoPolicy {
  final int urlPreloadAhead;
  final int urlPreloadBehind;
  final int controllerPreloadAhead;
  final int controllerPreloadBehind;
  final int controllerPoolSize;
  final int maxConcurrentInitializations;

  const FeedVideoPolicy({
    // Keep the next three reels initialized so swipes start playing at once.
    this.urlPreloadAhead = 4,
    this.urlPreloadBehind = 1,
    this.controllerPreloadAhead = 3,
    this.controllerPreloadBehind = 1,
    this.controllerPoolSize = 5,
    this.maxConcurrentInitializations = 3,
  });
}

class FeedVideoSnapshot {
  final String postId;
  final bool isUrlReady;
  final bool isInitializing;
  final bool isReady;
  final bool isPlaying;
  final bool hasError;
  final String? placeholderThumbnailUrl;

  const FeedVideoSnapshot({
    required this.postId,
    this.isUrlReady = false,
    this.isInitializing = false,
    this.isReady = false,
    this.isPlaying = false,
    this.hasError = false,
    this.placeholderThumbnailUrl,
  });

  FeedVideoSnapshot copyWith({
    bool? isUrlReady,
    bool? isInitializing,
    bool? isReady,
    bool? isPlaying,
    bool? hasError,
    String? placeholderThumbnailUrl,
  }) {
    return FeedVideoSnapshot(
      postId: postId,
      isUrlReady: isUrlReady ?? this.isUrlReady,
      isInitializing: isInitializing ?? this.isInitializing,
      isReady: isReady ?? this.isReady,
      isPlaying: isPlaying ?? this.isPlaying,
      hasError: hasError ?? this.hasError,
      placeholderThumbnailUrl:
          placeholderThumbnailUrl ?? this.placeholderThumbnailUrl,
    );
  }
}

class FeedVideoOrchestrator {
  FeedVideoOrchestrator({FeedVideoPolicy? policy})
    : _policy = policy ?? const FeedVideoPolicy();

  final FeedVideoPolicy _policy;

  final Map<String, ValueNotifier<FeedVideoSnapshot?>> _snapshots = {};
  final Map<String, String> _videoUrls = {};
  final Map<String, VideoPlayerController> _controllers = {};
  final Map<String, Future<String?>> _urlRequests = {};
  final Map<String, Future<void>> _initRequests = {};
  final Map<String, Completer<void>> _initCompleters = {};
  final Queue<String> _initializationQueue = Queue<String>();

  List<PostModel> _posts = const <PostModel>[];
  int _currentIndex = 0;
  bool _isPageVisible = false;

  /// True while the feed shows a non-post page (a live stream). Post videos
  /// stay paused even if the feed tab becomes visible.
  bool _suppressed = false;

  /// Feed tab visibility, for non-post feed items (live previews).
  final ValueNotifier<bool> pageVisible = ValueNotifier<bool>(false);
  int _activeInitializations = 0;
  int _playbackEpoch = 0;
  bool _isDisposed = false;

  ValueListenable<FeedVideoSnapshot?> snapshotOf(String postId) {
    return _snapshots.putIfAbsent(
      postId,
      () =>
          ValueNotifier<FeedVideoSnapshot?>(FeedVideoSnapshot(postId: postId)),
    );
  }

  VideoPlayerController? controllerOf(String postId) => _controllers[postId];

  Future<void> bindPosts(List<PostModel> posts) async {
    if (_isDisposed) return;
    _posts = posts;
    final allowedIds = posts.map((post) => post.postId).toSet();

    final removedControllerIds =
        _controllers.keys.where((id) => !allowedIds.contains(id)).toList();
    for (final id in removedControllerIds) {
      final controller = _controllers.remove(id);
      try {
        await controller?.pause();
      } catch (_) {}
      controller?.dispose();
    }

    for (final post in posts) {
      final notifier = _snapshots.putIfAbsent(
        post.postId,
        () => ValueNotifier<FeedVideoSnapshot?>(
          FeedVideoSnapshot(
            postId: post.postId,
            placeholderThumbnailUrl: post.thumbnailUrl,
          ),
        ),
      );
      final current = notifier.value ?? FeedVideoSnapshot(postId: post.postId);
      notifier.value = current.copyWith(
        placeholderThumbnailUrl: post.thumbnailUrl,
      );
    }

    _currentIndex = _currentIndex.clamp(
      0,
      posts.isEmpty ? 0 : posts.length - 1,
    );
    _schedulePreloads();
    _cleanupControllerPool();
    if (_isPageVisible && posts.isNotEmpty) {
      final currentPostId = _currentPostId;
      final alreadyPlaying =
          currentPostId != null &&
          (_controllers[currentPostId]?.value.isPlaying ?? false);
      if (!alreadyPlaying) unawaited(_playCurrentOnly());
    }
  }

  Future<void> prime({
    required List<PostModel> posts,
    required int currentIndex,
  }) async {
    if (_isDisposed) return;
    await bindPosts(posts);
    _currentIndex = currentIndex.clamp(0, posts.isEmpty ? 0 : posts.length - 1);
    _schedulePreloads();
    await _ensureCurrentControllerInitialized();
  }

  Future<void> setCurrentIndex(int index) async {
    if (_isDisposed || _posts.isEmpty) return;
    _currentIndex = index.clamp(0, _posts.length - 1);
    _schedulePreloads();
    if (_isPageVisible) await _playCurrentOnly();
    _cleanupControllerPool();
  }

  Future<void> setPageVisible(bool isVisible) async {
    if (_isDisposed) return;
    _isPageVisible = isVisible;
    pageVisible.value = isVisible;
    if (!_isPageVisible) {
      await _pauseAll();
      return;
    }
    await _playCurrentOnly();
  }

  Future<void> setSuppressed(bool suppressed) async {
    if (_isDisposed || _suppressed == suppressed) return;
    _suppressed = suppressed;
    if (suppressed) {
      await _pauseAll();
    } else if (_isPageVisible) {
      await _playCurrentOnly();
    }
  }

  Future<void> togglePlayPauseForPost(String postId) async {
    if (_isDisposed) return;
    final controller = _controllers[postId];
    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      try {
        await controller.pause();
      } catch (_) {}
      _markPlaying(postId, false);
      return;
    }

    final index = _posts.indexWhere((post) => post.postId == postId);
    if (index != -1) _currentIndex = index;
    await _playCurrentOnly();
  }

  Future<void> dispose() async {
    _isDisposed = true;
    for (final controller in _controllers.values) {
      try {
        await controller.pause();
      } catch (_) {}
      controller.dispose();
    }
    _controllers.clear();
    for (final notifier in _snapshots.values) {
      notifier.dispose();
    }
    _snapshots.clear();
    _videoUrls.clear();
    pageVisible.dispose();
    _urlRequests.clear();
    _initRequests.clear();
    _initCompleters.clear();
    _initializationQueue.clear();
  }

  void _schedulePreloads() {
    if (_posts.isEmpty) return;
    final urlStart = (_currentIndex - _policy.urlPreloadBehind).clamp(
      0,
      _posts.length - 1,
    );
    final urlEnd = (_currentIndex + _policy.urlPreloadAhead).clamp(
      0,
      _posts.length - 1,
    );
    for (int i = urlStart; i <= urlEnd; i++) {
      unawaited(_ensureVideoUrl(_posts[i]));
    }

    final controllerStart = (_currentIndex - _policy.controllerPreloadBehind)
        .clamp(0, _posts.length - 1);
    final controllerEnd = (_currentIndex + _policy.controllerPreloadAhead)
        .clamp(0, _posts.length - 1);
    for (int i = controllerStart; i <= controllerEnd; i++) {
      unawaited(_ensureController(_posts[i]));
    }
  }

  Future<String?> _ensureVideoUrl(PostModel post) {
    if (_videoUrls.containsKey(post.postId)) {
      return Future<String?>.value(_videoUrls[post.postId]);
    }
    if (_urlRequests.containsKey(post.postId)) {
      return _urlRequests[post.postId]!;
    }

    final future = () async {
      try {
        String? url = post.videoUrl;
        if ((url == null || url.isEmpty) && post.storagePath.isNotEmpty) {
          url = post.storagePath;
        }
        if (url == null || url.isEmpty) {
          _updateSnapshot(
            post.postId,
            (s) => s.copyWith(hasError: true, isInitializing: false),
          );
          return null;
        }
        _videoUrls[post.postId] = url;
        _updateSnapshot(
          post.postId,
          (s) => s.copyWith(
            isUrlReady: true,
            hasError: false,
            placeholderThumbnailUrl: post.thumbnailUrl,
          ),
        );
        return url;
      } catch (_) {
        _updateSnapshot(
          post.postId,
          (s) => s.copyWith(hasError: true, isInitializing: false),
        );
        return null;
      } finally {
        _urlRequests.remove(post.postId);
      }
    }();

    _urlRequests[post.postId] = future;
    return future;
  }

  Future<void> _ensureController(PostModel post) async {
    if (_controllers.containsKey(post.postId)) {
      _updateSnapshot(
        post.postId,
        (s) => s.copyWith(
          isReady: _controllers[post.postId]?.value.isInitialized ?? false,
        ),
      );
      return;
    }
    if (_initRequests.containsKey(post.postId)) {
      return _initRequests[post.postId]!;
    }

    _updateSnapshot(
      post.postId,
      (s) => s.copyWith(isInitializing: true, hasError: false),
    );

    final completer = Completer<void>();
    _initCompleters[post.postId] = completer;
    _initRequests[post.postId] = completer.future;
    if (!_initializationQueue.contains(post.postId)) {
      _initializationQueue.add(post.postId);
    }

    _drainInitializationQueue();
    await completer.future;
  }

  void _drainInitializationQueue() {
    if (_isDisposed) return;
    while (_activeInitializations < _policy.maxConcurrentInitializations &&
        _initializationQueue.isNotEmpty) {
      final postId = _initializationQueue.removeFirst();
      final post = _posts.where((item) => item.postId == postId).firstOrNull;
      if (post == null || _controllers.containsKey(postId)) {
        final completer = _initCompleters.remove(postId);
        if (completer != null && !completer.isCompleted) completer.complete();
        _initRequests.remove(postId);
        continue;
      }
      _activeInitializations++;
      unawaited(
        _initializeController(post).whenComplete(() {
          final completer = _initCompleters.remove(postId);
          if (completer != null && !completer.isCompleted) completer.complete();
          _initRequests.remove(postId);
          _activeInitializations--;
          _drainInitializationQueue();
        }),
      );
    }
  }

  Future<void> _initializeController(PostModel post) async {
    try {
      final url = await _ensureVideoUrl(post);
      if (_isDisposed || url == null || url.isEmpty) {
        _updateSnapshot(
          post.postId,
          (s) => s.copyWith(isInitializing: false, hasError: true),
        );
        return;
      }

      final prewarmed = VideoPrewarmCache().take(url);
      final controller = prewarmed ?? videoControllerFor(url);
      if (!controller.value.isInitialized) await controller.initialize();

      if (_isDisposed) {
        controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.setVolume(0.0);
      await controller.pause();

      _controllers[post.postId] = controller;
      _updateSnapshot(
        post.postId,
        (s) => s.copyWith(
          isInitializing: false,
          isReady: true,
          isUrlReady: true,
          hasError: false,
        ),
      );
      if (_isPageVisible && _currentPostId == post.postId) {
        await _playCurrentOnly();
      }
      _cleanupControllerPool();
    } catch (_) {
      _updateSnapshot(
        post.postId,
        (s) => s.copyWith(isInitializing: false, hasError: true),
      );
    }
  }

  Future<void> _ensureCurrentControllerInitialized() async {
    if (_posts.isEmpty) return;
    final post = _posts[_currentIndex];
    await _ensureController(post);
  }

  Future<void> _pauseAll() async {
    for (final entry in _controllers.entries) {
      try {
        if (entry.value.value.isPlaying) await entry.value.pause();
        await entry.value.setVolume(0.0);
      } catch (_) {}
      _markPlaying(entry.key, false);
    }
  }

  Future<void> _playCurrentOnly() async {
    if (_posts.isEmpty || !_isPageVisible || _suppressed) {
      await _pauseAll();
      return;
    }

    final localEpoch = ++_playbackEpoch;
    await _pauseAll();

    final post = _posts[_currentIndex];
    if (!_controllers.containsKey(post.postId)) {
      await _ensureController(post);
    }

    final controller = _controllers[post.postId];
    if (controller == null || !controller.value.isInitialized) return;
    if (!_isPageVisible ||
        _suppressed ||
        localEpoch != _playbackEpoch ||
        _isDisposed) {
      return;
    }

    try {
      await controller.setVolume(1.0);
      if (!controller.value.isPlaying) await controller.play();
      _markPlaying(post.postId, true);
    } catch (_) {
      _controllers.remove(post.postId);
      _updateSnapshot(
        post.postId,
        (s) => s.copyWith(hasError: true, isPlaying: false),
      );
    }
  }

  String? get _currentPostId {
    if (_posts.isEmpty || _currentIndex < 0 || _currentIndex >= _posts.length) {
      return null;
    }
    return _posts[_currentIndex].postId;
  }

  void _cleanupControllerPool() {
    if (_controllers.length <= _policy.controllerPoolSize || _posts.isEmpty) {
      return;
    }
    final indexed =
        _controllers.keys
            .map(
              (postId) => MapEntry(
                postId,
                _posts.indexWhere((p) => p.postId == postId),
              ),
            )
            .where((entry) => entry.value != -1)
            .toList()
          ..sort(
            (a, b) => (a.value - _currentIndex).abs().compareTo(
              (b.value - _currentIndex).abs(),
            ),
          );

    final keepIds =
        indexed.take(_policy.controllerPoolSize).map((e) => e.key).toSet();
    final removeIds =
        _controllers.keys.where((id) => !keepIds.contains(id)).toList();

    for (final id in removeIds) {
      final controller = _controllers.remove(id);
      try {
        controller?.pause();
      } catch (_) {}
      controller?.dispose();
      _updateSnapshot(id, (s) => s.copyWith(isReady: false, isPlaying: false));
    }
  }

  void _markPlaying(String postId, bool isPlaying) {
    _updateSnapshot(postId, (s) => s.copyWith(isPlaying: isPlaying));
  }

  void _updateSnapshot(
    String postId,
    FeedVideoSnapshot Function(FeedVideoSnapshot snapshot) transformer,
  ) {
    final notifier = _snapshots.putIfAbsent(
      postId,
      () =>
          ValueNotifier<FeedVideoSnapshot?>(FeedVideoSnapshot(postId: postId)),
    );
    final current = notifier.value ?? FeedVideoSnapshot(postId: postId);
    notifier.value = transformer(current);
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
