import 'dart:async';

import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/models/live_stream_model.dart';
import '../../../core/widgets/kit.dart';
import '../../../navigation/main_tab_controller.dart';
import '../../live/data/live_repository.dart';
import '../../live/widgets/live_feed_item.dart';
import '../data/feed_video_orchestrator.dart';
import '../data/post_repository.dart';
import '../widgets/comment_section_widget.dart';
import '../widgets/feed_overlay.dart';
import '../widgets/post_actions.dart';
import '../widgets/share_sheet.dart';
import '../widgets/video_action_buttons.dart';
import '../../create/pages/create_page.dart';
import '../../profile/data/user_repository.dart';
import '../../profile/pages/profile_page.dart';
import '../../profile/pages/search_page.dart';
import '../../../core/widgets/modern_video_player_widget.dart';

class HomePage extends StatefulWidget {
  final FeedVideoOrchestrator? orchestrator;

  const HomePage({super.key, this.orchestrator});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  final PageController _pageController = PageController();
  final PostRepository _postRepository = PostRepository();
  late final FeedVideoOrchestrator _orchestrator;
  bool _ownsOrchestrator = false;

  List<PostModel> _videos = const <PostModel>[];
  StreamSubscription<List<PostModel>>? _postsSubscription;
  final LiveRepository _liveRepository = LiveRepository();
  StreamSubscription<List<LiveStreamModel>>? _livesSubscription;
  List<String> _liveIds = const <String>[];

  /// Author lookups, one request per uid.
  final Map<String, Future<UserModel?>> _authorFutures = {};

  /// Posts and running lives, interleaved (see [_buildEntries]).
  List<_FeedEntry> _entries = const <_FeedEntry>[];

  /// Index into [_entries] (the PageView page).
  int _currentIndex = 0;
  bool _didInitialAutoplayCheck = false;
  bool _hasLoadedPosts = false;
  bool _isMuted = false;
  bool _showMuteIndicator = false;
  Timer? _muteIndicatorTimer;

  @override
  void initState() {
    super.initState();
    if (widget.orchestrator != null) {
      _orchestrator = widget.orchestrator!;
      _ownsOrchestrator = false;
    } else {
      _orchestrator = FeedVideoOrchestrator();
      _ownsOrchestrator = true;
    }
    _postsSubscription = _postRepository.streamReadyPosts().listen(
      _onPostsUpdated,
    );
    _livesSubscription = _liveRepository.streamActiveLives().listen(
      _onLivesUpdated,
    );
  }

  // ── Feed entries (posts + lives) ───────────────────────────────────────
  static const int _firstLiveIndex = 1;
  static const int _liveEvery = 6;

  static List<_FeedEntry> _buildEntries(
    List<PostModel> posts,
    List<String> liveIds,
  ) {
    final out = <_FeedEntry>[];
    var pi = 0;
    var li = 0;
    while (pi < posts.length || li < liveIds.length) {
      final idx = out.length;
      final isLiveSlot =
          idx == _firstLiveIndex ||
          (idx > _firstLiveIndex && (idx - _firstLiveIndex) % _liveEvery == 0);
      if (li < liveIds.length && (isLiveSlot || pi >= posts.length)) {
        out.add(_FeedEntry.live(liveIds[li++]));
      } else if (pi < posts.length) {
        out.add(_FeedEntry.post(posts[pi], pi));
        pi++;
      } else {
        break;
      }
    }
    return out;
  }

  _FeedEntry? get _currentEntry =>
      _currentIndex >= 0 && _currentIndex < _entries.length
          ? _entries[_currentIndex]
          : null;

  /// Rebuilds [_entries] and keeps the page the user is looking at.
  void _rebuildEntries() {
    final currentKey = _currentEntry?.key;
    final entries = _buildEntries(_videos, _liveIds);
    var index =
        currentKey == null ? 0 : entries.indexWhere((e) => e.key == currentKey);
    if (index < 0) {
      index = _currentIndex.clamp(0, entries.isEmpty ? 0 : entries.length - 1);
    }
    final jump = index != _currentIndex;
    setState(() {
      _entries = entries;
      _currentIndex = index;
    });
    if (jump) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients && _entries.isNotEmpty) {
          _pageController.jumpToPage(_currentIndex);
        }
      });
    }
  }

  void _onLivesUpdated(List<LiveStreamModel> lives) {
    if (!mounted) return;
    final ids = lives.map((l) => l.liveId).toList();
    if (ids.join('|') == _liveIds.join('|')) return;
    _liveIds = ids;
    _rebuildEntries();
    unawaited(_syncOrchestratorState());
  }

  void _onPostsUpdated(List<PostModel> posts) {
    if (!mounted) return;
    if (!_hasLoadedPosts) setState(() => _hasLoadedPosts = true);
    final videos =
        posts
            .where((post) => post.isReadyForPlayback && post.isPublished)
            .toList();

    final oldSignature = _videos.map((post) => post.postId).join('|');
    final newSignature = videos.map((post) => post.postId).join('|');

    if (oldSignature == newSignature) {
      unawaited(_orchestrator.bindPosts(videos));
      return;
    }

    _videos = videos;
    _authorFutures.clear();
    _rebuildEntries();
    unawaited(_syncOrchestratorState());
  }

  Future<void> _syncOrchestratorState() async {
    await _orchestrator.bindPosts(_videos);
    if (_videos.isEmpty) return;
    final entry = _currentEntry;
    if (entry == null || entry.isLive) {
      await _orchestrator.setSuppressed(true);
      return;
    }
    await _orchestrator.setSuppressed(false);
    await _orchestrator.setCurrentIndex(entry.postIndex);
    // The first controller can finish initializing while several play
    // requests race each other, leaving the first video paused right after
    // sign-in. Re-assert playback once shortly after the first bind.
    if (!_didInitialAutoplayCheck) {
      _didInitialAutoplayCheck = true;
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        final e = _currentEntry;
        if (mounted && _videos.isNotEmpty && e != null && !e.isLive) {
          unawaited(_orchestrator.setCurrentIndex(e.postIndex));
        }
      });
    }
  }

  @override
  void dispose() {
    _muteIndicatorTimer?.cancel();
    _postsSubscription?.cancel();
    _livesSubscription?.cancel();
    _pageController.dispose();
    if (_ownsOrchestrator) unawaited(_orchestrator.dispose());
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    final entry = _currentEntry;
    if (entry == null) return;
    if (entry.isLive) {
      unawaited(_orchestrator.setSuppressed(true));
      return;
    }
    unawaited(_orchestrator.setSuppressed(false));
    unawaited(_orchestrator.setCurrentIndex(entry.postIndex));
  }

  Future<UserModel?> _author(String uid) => _authorFutures.putIfAbsent(
    uid,
    () => _postRepository.getUserDocument(uid),
  );

  /// Pauses the feed while [route] is on top.
  Future<void> _pushPausingFeed(Route<void> route) async {
    unawaited(_orchestrator.setPageVisible(false));
    await Navigator.of(context).push(route);
    if (mounted) unawaited(_orchestrator.setPageVisible(true));
  }

  void _openSearch() => _pushPausingFeed(
    MaterialPageRoute(builder: (context) => const SearchPage()),
  );

  void _openProfile(String uid) => _pushPausingFeed(
    MaterialPageRoute(builder: (_) => ProfilePage(userId: uid)),
  );

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (_entries.isEmpty) {
      content = _hasLoadedPosts ? _buildEmptyState() : _buildLoadingState();
    } else {
      content = PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        allowImplicitScrolling: true,
        itemCount: _entries.length,
        onPageChanged: _onPageChanged,
        physics: const ClampingScrollPhysics(),
        itemBuilder: (context, index) {
          if (index >= _entries.length) return const SizedBox.shrink();
          final entry = _entries[index];
          if (entry.isLive) {
            return ValueListenableBuilder<bool>(
              key: ValueKey(entry.key),
              valueListenable: _orchestrator.pageVisible,
              builder:
                  (context, visible, _) => LiveFeedItem(
                    liveId: entry.liveId!,
                    isActive: visible && index == _currentIndex,
                  ),
            );
          }
          return _buildVideoFeedItem(entry.post!);
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.night,
      body: Stack(
        children: [
          Positioned.fill(child: content),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FeedTopBar(onSearch: _openSearch),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const SkeletonBox(radius: 0, color: AppColors.surface1);
  }

  Widget _buildEmptyState() {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.edge, 0, AppSpace.edge, bottom),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppMark(size: 44),
            const SizedBox(height: AppSpace.s6),
            const Text(
              'No reels yet.',
              textAlign: TextAlign.center,
              style: AppText.title,
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              'Your first one is a prompt away.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.text2),
            ),
            const SizedBox(height: AppSpace.s8),
            UnreelButton.primary(
              label: 'Unreel it',
              onPressed: () => MainTabController().openCreate(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoFeedItem(PostModel post) {
    final snapshotListenable = _orchestrator.snapshotOf(post.postId);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ValueListenableBuilder<FeedVideoSnapshot?>(
      valueListenable: snapshotListenable,
      builder: (context, snapshot, _) {
        final controller = _orchestrator.controllerOf(post.postId);
        final ready = controller != null && controller.value.isInitialized;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (!_canDisplayPost(post))
              const FeedVideoError()
            else
              DoubleTapLike(
                onDoubleTap: () => _likeFromDoubleTap(post),
                child:
                    ready
                        ? SizedBox.expand(
                          child: ModernVideoPlayerWidget(
                            key: ValueKey('home_video_${post.postId}'),
                            controller: controller,
                            muted: _isMuted,
                            onLongPress: _toggleMute,
                            onTap:
                                () => unawaited(
                                  _orchestrator.togglePlayPauseForPost(
                                    post.postId,
                                  ),
                                ),
                          ),
                        )
                        : FeedVideoPlaceholder(
                          thumbnailUrl:
                              snapshot?.placeholderThumbnailUrl ??
                              post.thumbnailUrl,
                        ),
              ),
            const FeedBottomScrim(),
            const FeedRailScrim(),
            if (_showMuteIndicator) MuteIndicator(muted: _isMuted),
            FutureBuilder<UserModel?>(
              future: _author(post.uid),
              builder: (context, userSnapshot) {
                final user = userSnapshot.data;
                final username = user?.username ?? 'user';
                return Stack(
                  children: [
                    FeedBottomOverlay(
                      bottom: bottomInset + 20,
                      rail: [
                        RailCreatorAvatar(
                          uid: post.uid,
                          photoUrl: user?.photoURL,
                          name: username,
                          onTap: () => _openProfile(post.uid),
                        ),
                        VideoLikeButton(
                          post: post,
                          postRepository: _postRepository,
                        ),
                        RailCommentButton(
                          post: post,
                          postRepository: _postRepository,
                          onOpen:
                              (current) => showCommentsSheet(context, current),
                        ),
                        RailAction(
                          icon: PhosphorIconsFill.shareFat,
                          label: 'Share',
                          semanticLabel: 'Share',
                          onTap: () => showReelShareSheet(context, post),
                        ),
                        if ((post.prompt ?? '').trim().isNotEmpty)
                          RailUnreelThis(onTap: () => _unreelThis(post)),
                        RailAction(
                          icon: PhosphorIconsFill.dotsThree,
                          semanticLabel: 'More',
                          onTap: () => _showHomeMoreOptions(post),
                        ),
                      ],
                      caption: FeedCaption(
                        handle: username,
                        description: post.description,
                        hashtags: post.hashtags,
                        prompt: post.prompt,
                        onHandleTap: () => _openProfile(post.uid),
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomInset + 6,
              child: FeedProgressLine(controller: ready ? controller : null),
            ),
          ],
        );
      },
    );
  }

  bool _canDisplayPost(PostModel post) {
    return post.status == PostStatus.ready && post.hasVideoSource;
  }

  Future<void> _likeFromDoubleTap(PostModel post) async {
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _postRepository.toggleLikePostQueued(post.postId, uid);
    } catch (_) {}
  }

  void _toggleMute() {
    _muteIndicatorTimer?.cancel();
    setState(() {
      _isMuted = !_isMuted;
      _showMuteIndicator = true;
    });
    _muteIndicatorTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _showMuteIndicator = false);
    });
  }

  Future<void> _showHomeMoreOptions(PostModel post) async {
    final currentUid = AppAuth.instance.currentUser?.uid;
    final isOwnPost = currentUid != null && currentUid == post.uid;
    var targetHandle = 'user';
    if (!isOwnPost) {
      final author = await _postRepository.getUserDocument(post.uid);
      final u = author?.username;
      if (u != null && u.isNotEmpty) targetHandle = u;
    }
    if (!mounted) return;

    await showPostOptionsSheet(
      context,
      options: [
        PostOption(
          label: 'Share',
          icon: PhosphorIconsRegular.shareFat,
          onSelected: () => showReelShareSheet(context, post),
        ),
        if (!isOwnPost) ...[
          PostOption(
            label: 'Report',
            icon: PhosphorIconsRegular.flag,
            onSelected: () => showReportReelSheet(context, post),
          ),
          PostOption(
            label: 'Block @$targetHandle',
            icon: PhosphorIconsRegular.prohibit,
            destructive: true,
            onSelected: () => _blockUser(post, targetHandle),
          ),
        ],
      ],
    );
  }

  Future<void> _blockUser(PostModel post, String targetHandle) async {
    final currentUid = AppAuth.instance.currentUser?.uid;
    if (currentUid == null) return;
    if (!await confirmBlockUser(context, targetHandle)) return;
    try {
      await UserRepository().blockUser(currentUid, post.uid);
      if (!mounted) return;
      // Remove blocked user's posts from the list immediately
      final blockedUid = post.uid;
      _videos = _videos.where((p) => p.uid != blockedUid).toList();
      _rebuildEntries();
      unawaited(_syncOrchestratorState());
      showToast(
        context,
        '@$targetHandle is blocked.',
        detail: "You won't see their reels anymore.",
        tone: ToastTone.success,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "Couldn't block @$targetHandle.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  /// "Unreel this": opens the Unreel screen with this reel's prompt.
  void _unreelThis(PostModel post) {
    if (post.prompt != null && post.prompt!.isNotEmpty) {
      // TODO(data): pass the reel's style too once posts store it.
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CreatePage(initialPrompt: post.prompt),
        ),
      );
    } else {
      showToast(
        context,
        'This reel has no prompt to reuse.',
        detail: 'Try another one.',
        tone: ToastTone.warning,
      );
    }
  }
}

/// One page of the home feed: a post or a running live stream.
class _FeedEntry {
  final PostModel? post;
  final int postIndex;
  final String? liveId;

  const _FeedEntry.post(PostModel this.post, this.postIndex) : liveId = null;
  const _FeedEntry.live(String this.liveId) : post = null, postIndex = -1;

  bool get isLive => liveId != null;
  String get key => isLive ? 'live_$liveId' : 'post_${post!.postId}';
}
