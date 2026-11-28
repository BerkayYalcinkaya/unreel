import 'dart:async';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/video_download_service.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/modern_video_player_widget.dart';
import '../data/feed_video_orchestrator.dart';
import '../data/post_repository.dart';
import '../widgets/comment_section_widget.dart';
import '../widgets/feed_overlay.dart';
import '../widgets/post_actions.dart';
import '../widgets/share_sheet.dart';
import '../widgets/video_action_buttons.dart';
import '../../create/data/generation_job_manager.dart';
import '../../create/pages/create_page.dart';
import '../../profile/data/user_repository.dart';
import '../../profile/pages/profile_page.dart';

/// Full-screen reel viewer opened from a profile, search or Activity.
/// Released reels get the same rail as Home; Unreleased reels get
/// Release / Save / Share / Delete.
class InstagramPostView extends StatefulWidget {
  final List<PostModel> posts;
  final int initialIndex;
  final FeedVideoOrchestrator? orchestrator;
  final bool showDownload;

  const InstagramPostView({
    super.key,
    required this.posts,
    this.initialIndex = 0,
    this.orchestrator,
    this.showDownload = false,
  });

  @override
  State<InstagramPostView> createState() => _InstagramPostViewState();
}

class _InstagramPostViewState extends State<InstagramPostView> {
  late PageController _pageController;
  final PostRepository _postRepository = PostRepository();
  late final FeedVideoOrchestrator _orchestrator;
  late final bool _ownsOrchestrator;
  final Map<String, Future<UserModel?>> _authorFutures = {};
  int _currentIndex = 0;
  bool _isExiting = false;
  StreamSubscription<GenerationResultEvent>? _generationResultSubscription;

  @override
  void initState() {
    super.initState();
    _orchestrator = widget.orchestrator ?? FeedVideoOrchestrator();
    _ownsOrchestrator = widget.orchestrator == null;
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    unawaited(_orchestrator.bindPosts(widget.posts));
    unawaited(_orchestrator.setCurrentIndex(_currentIndex));
    unawaited(_orchestrator.setPageVisible(true));
    _generationResultSubscription = GenerationJobManager().events.listen((
      event,
    ) {
      if (!event.isSuccess || !mounted || _isExiting) return;
      unawaited(_orchestrator.setPageVisible(false));
    });
  }

  Future<void> _prepareToExit() async {
    if (_isExiting) return;
    _isExiting = true;
    await _orchestrator.setPageVisible(false);
  }

  @override
  void dispose() {
    _isExiting = true;
    _generationResultSubscription?.cancel();
    if (_ownsOrchestrator) {
      unawaited(_orchestrator.dispose());
    } else {
      unawaited(_orchestrator.setPageVisible(false));
    }
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (_isExiting) return;
    setState(() => _currentIndex = index);
    unawaited(_orchestrator.setCurrentIndex(index));
  }

  void _toggleVideoPlayPause(int index) {
    if (_isExiting) return;
    if (index < 0 || index >= widget.posts.length) return;
    unawaited(_orchestrator.togglePlayPauseForPost(widget.posts[index].postId));
  }

  Future<UserModel?> _author(String uid) => _authorFutures.putIfAbsent(
    uid,
    () => _postRepository.getUserDocument(uid),
  );

  /// Leaves the viewer (after a release, delete or block).
  void _exit() {
    unawaited(_prepareToExit());
    Navigator.of(context).pop();
  }

  /// "Unreel this": opens the Unreel screen with this reel's prompt.
  Future<void> _unreelThis(PostModel post) async {
    final prompt = post.prompt;
    if (prompt == null || prompt.trim().isEmpty) return;
    unawaited(_orchestrator.setPageVisible(false));
    // TODO(data): pass the reel's style too once posts store it.
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CreatePage(initialPrompt: prompt)),
    );
    if (mounted && !_isExiting) unawaited(_orchestrator.setPageVisible(true));
  }

  Future<void> _openProfile(String uid) async {
    unawaited(_orchestrator.setPageVisible(false));
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfilePage(userId: uid)),
    );
    if (mounted) unawaited(_orchestrator.setPageVisible(true));
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.viewPaddingOf(context).top;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) unawaited(_prepareToExit());
      },
      child: Scaffold(
        backgroundColor: AppColors.night,
        body: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: widget.posts.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  return _buildPostItem(widget.posts[index], index);
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: top + 110,
              child: const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: AppEffects.scrimTop),
                ),
              ),
            ),
            Positioned(
              top: top + 4,
              left: 8,
              child: UnreelIconButton(
                icon: PhosphorIconsRegular.caretLeft,
                color: AppColors.onVideo,
                shadows: AppEffects.videoIconShadow,
                semanticLabel: 'Back',
                onPressed: _exit,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostItem(PostModel post, int index) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ValueListenableBuilder<FeedVideoSnapshot?>(
      valueListenable: _orchestrator.snapshotOf(post.postId),
      builder: (context, snapshot, _) {
        final controller = _orchestrator.controllerOf(post.postId);
        final ready = controller != null && controller.value.isInitialized;
        final isReleased = post.isPublished;
        return Stack(
          fit: StackFit.expand,
          children: [
            DoubleTapLike(
              onDoubleTap: () => _likeFromDoubleTap(post),
              child:
                  ready
                      ? ModernVideoPlayerWidget(
                        key: ValueKey('video_${post.postId}'),
                        controller: controller,
                        onTap: () => _toggleVideoPlayPause(index),
                      )
                      : snapshot?.hasError == true &&
                          (snapshot?.placeholderThumbnailUrl ??
                                  post.thumbnailUrl ??
                                  '')
                              .isEmpty
                      ? const FeedVideoError()
                      : FeedVideoPlaceholder(
                        thumbnailUrl:
                            snapshot?.placeholderThumbnailUrl ??
                            post.thumbnailUrl,
                      ),
            ),
            const FeedBottomScrim(),
            const FeedRailScrim(),
            FutureBuilder<UserModel?>(
              future: _author(post.uid),
              builder: (context, userSnapshot) {
                final user = userSnapshot.data;
                final username = user?.username ?? 'user';
                return Stack(
                  children: [
                    FeedBottomOverlay(
                      bottom: bottomInset + 24,
                      rail:
                          isReleased
                              ? [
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
                                      (current) =>
                                          showCommentsSheet(context, current),
                                ),
                                _shareAction(post),
                                if ((post.prompt ?? '').trim().isNotEmpty)
                                  RailUnreelThis(
                                    onTap: () => _unreelThis(post),
                                  ),
                                _saveAction(post),
                                RailAction(
                                  icon: PhosphorIconsFill.dotsThree,
                                  semanticLabel: 'More',
                                  onTap:
                                      () => unawaited(
                                        _showMoreOptions(post, index),
                                      ),
                                ),
                              ]
                              : [
                                RailAction(
                                  icon: PhosphorIconsFill.paperPlaneTilt,
                                  label: 'Release',
                                  semanticLabel: 'Release',
                                  onTap: () => _release(post),
                                ),
                                _saveAction(post),
                                _shareAction(post),
                                RailAction(
                                  icon: PhosphorIconsFill.trash,
                                  label: 'Delete',
                                  color: AppColors.danger,
                                  semanticLabel: 'Delete',
                                  onTap: () => _confirmDelete(post),
                                ),
                              ],
                      caption: FeedCaption(
                        handle: username,
                        description: post.description,
                        hashtags: post.hashtags,
                        prompt: post.prompt,
                        onHandleTap: () => _openProfile(post.uid),
                        placeholder:
                            isReleased
                                ? null
                                : 'Add a caption when you release it.',
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomInset + 8,
              child: FeedProgressLine(controller: ready ? controller : null),
            ),
          ],
        );
      },
    );
  }

  Future<void> _likeFromDoubleTap(PostModel post) async {
    if (!post.isPublished) return;
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _postRepository.toggleLikePostQueued(post.postId, uid);
    } catch (_) {}
  }

  Widget _saveAction(PostModel post) {
    return RailAction(
      icon: PhosphorIconsFill.downloadSimple,
      label: 'Save',
      semanticLabel: 'Save to photos',
      onTap: () async {
        final videoUrl = post.videoUrl ?? '';
        if (videoUrl.isNotEmpty) {
          await VideoDownloadService.saveToGallery(context, videoUrl);
        }
      },
    );
  }

  Widget _shareAction(PostModel post) {
    return RailAction(
      icon: PhosphorIconsFill.shareFat,
      label: 'Share',
      semanticLabel: 'Share',
      onTap: () => showReelShareSheet(context, post),
    );
  }

  Future<void> _release(PostModel post) async {
    if (!await confirmReleaseReel(context)) return;
    try {
      await _postRepository.publishPost(post.postId);
      if (!mounted) return;
      _exit();
      showToast(
        context,
        'Released.',
        detail: 'Your reel is out in the world.',
        tone: ToastTone.success,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "That reel didn't release.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  Future<void> _showMoreOptions(PostModel post, int index) async {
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
        if (isOwnPost) ...[
          PostOption(
            label: 'Move to Unreleased',
            subtitle: 'Only you will see it',
            icon: PhosphorIconsRegular.eyeSlash,
            onSelected: () => _unrelease(post),
          ),
          PostOption(
            label: 'Delete',
            icon: PhosphorIconsRegular.trash,
            destructive: true,
            onSelected: () => _confirmDelete(post),
          ),
        ] else ...[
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

  Future<void> _unrelease(PostModel post) async {
    try {
      await _postRepository.unpublishPost(post.postId);
      if (!mounted) return;
      _exit();
      showToast(
        context,
        'Moved to Unreleased.',
        detail: 'Only you can see it now.',
        tone: ToastTone.success,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "That didn't work.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  Future<void> _blockUser(PostModel post, String displayHandle) async {
    final currentUid = AppAuth.instance.currentUser?.uid;
    if (currentUid == null) return;
    if (!await confirmBlockUser(context, displayHandle)) return;
    try {
      await UserRepository().blockUser(currentUid, post.uid);
      if (mounted) {
        showToast(
          context,
          '@$displayHandle is blocked.',
          detail: "You won't see their reels anymore.",
          tone: ToastTone.success,
        );
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "Couldn't block @$displayHandle.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  Future<void> _confirmDelete(PostModel post) async {
    if (!await confirmDeleteReel(context)) return;
    try {
      await _postRepository.deletePost(post.postId);
      if (!mounted) return;
      _exit();
      showToast(context, 'Reel deleted.', tone: ToastTone.success);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          "That reel didn't delete.",
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }
}
