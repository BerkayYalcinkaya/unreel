import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:unreel/core/utils/media_source.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/keyboard_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../../navigation/main_tab_controller.dart';
import '../../../navigation/profile_tab_controller.dart';
import '../../auth/pages/invite_friends_page.dart';
import '../../create/data/storage_service.dart';
import '../../feed/data/feed_video_orchestrator.dart';
import '../../feed/data/post_repository.dart';
import '../../feed/pages/instagram_post_view.dart';
import '../../feed/widgets/share_sheet.dart';
import '../data/follow_repository.dart';
import '../data/user_repository.dart';
import '../widgets/follow_button.dart';
import '../widgets/profile_grid.dart';
import 'draft_publish_page.dart';
import 'settings_page.dart';

/// You: your profile (no [userId]) or someone else's.
class ProfilePage extends StatefulWidget {
  final String? userId;

  const ProfilePage({super.key, this.userId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const int _profileReadyThumbCount = 6;

  final _bioController = TextEditingController();
  final _userRepository = UserRepository();
  final _postRepository = PostRepository();
  final _followRepository = FollowRepository();
  final _storage = StorageService();
  UserModel? _userModel;
  int _selectedVideoTab = 0;
  bool _isPreparingVisibleThumbnails = true;
  String _visiblePreparationSignature = '';
  StreamSubscription<int>? _tabRequestSubscription;
  final FeedVideoOrchestrator _profileExpandOrchestrator =
      FeedVideoOrchestrator();

  // Streams are created once per profile so rebuilds don't resubscribe.
  String? _streamsUid;
  Stream<UserModel?>? _userStream;
  Stream<UserModel?>? _viewerStream;
  Stream<List<PostModel>>? _countStream;
  Stream<List<PostModel>>? _sharedStream;
  Stream<List<PostModel>>? _unreleasedStream;

  String? get _currentUid => AppAuth.instance.currentUser?.uid;

  bool get _isOwnProfile =>
      widget.userId == null || widget.userId == _currentUid;

  @override
  void initState() {
    super.initState();
    _tabRequestSubscription = ProfileTabController().tabRequests.listen((
      tabIndex,
    ) {
      if (!mounted) return;
      setState(() => _selectedVideoTab = tabIndex.clamp(0, 1));
    });
  }

  @override
  void dispose() {
    _tabRequestSubscription?.cancel();
    _bioController.dispose();
    unawaited(_profileExpandOrchestrator.dispose());
    super.dispose();
  }

  void _ensureStreams(String targetUid) {
    if (_streamsUid == targetUid) return;
    _streamsUid = targetUid;
    final own = _isOwnProfile;
    _userStream = _userRepository.streamUser(targetUid);
    _viewerStream = own ? null : _userRepository.streamUser(_currentUid ?? '');
    // Unreleased reels are private: on other users' profiles only released
    // reels are readable/counted.
    _countStream = own
        ? _postRepository.streamUserPosts(targetUid)
        : _postRepository.streamUserPublicReadyPosts(targetUid);
    _sharedStream = _postRepository.streamUserPublicReadyPosts(targetUid);
    _unreleasedStream = own
        ? _postRepository.streamUserDraftPosts(targetUid)
        : Stream<List<PostModel>>.value(const <PostModel>[]);
  }

  @override
  Widget build(BuildContext context) {
    final targetUid = widget.userId ?? _currentUid;
    if (targetUid != null) _ensureStreams(targetUid);

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: targetUid == null
            ? Column(
                children: [
                  _buildTopBar(null),
                  const Expanded(
                    child: Center(
                      child: ProfileEmptyState(
                        message: 'Sign in to see your profile.',
                      ),
                    ),
                  ),
                ],
              )
            : StreamBuilder<UserModel?>(
                stream: _userStream,
                builder: (context, snapshot) {
                  final loading =
                      snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData;
                  _userModel = snapshot.data;
                  return Column(
                    children: [
                      _buildTopBar(_userModel),
                      Expanded(
                        child: loading
                            ? _buildLoadingBody()
                            : _buildBody(targetUid),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  // ── Top bar ──────────────────────────────────────────────────────────────

  Widget _buildTopBar(UserModel? user) {
    final canPop = Navigator.canPop(context);
    final handle = user?.username;
    return ScreenHeader(
      title: handle == null || handle.isEmpty ? 'You' : '@$handle',
      headline: true,
      leading: canPop
          ? UnreelIconButton(
              icon: PhosphorIconsRegular.caretLeft,
              semanticLabel: 'Back',
              onPressed: () => Navigator.pop(context),
            )
          : null,
      actions: [
        // 44pt touch targets; nudged so the last icon sits on the edge.
        Transform.translate(
          offset: const Offset(10, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              UnreelIconButton(
                icon: PhosphorIconsRegular.shareNetwork,
                semanticLabel: 'Share profile',
                onPressed: handle == null ? null : () => _shareProfile(handle),
              ),
              if (_isOwnProfile)
                UnreelIconButton(
                  icon: PhosphorIconsRegular.gearSix,
                  semanticLabel: 'Settings',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsPage(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _shareProfile(String handle) =>
      showProfileShareSheet(context, handle);

  // ── Body ────────────────────────────────────────────────────────────────

  Widget _buildLoadingBody() {
    return CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
            child: Row(
              children: [
                const SkeletonBox(width: 90, height: 90, shape: BoxShape.circle),
                const SizedBox(width: AppSpace.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonBox(width: 140, height: 24, radius: 8),
                      SizedBox(height: AppSpace.s2),
                      SkeletonBox(width: 200, height: 16, radius: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s8)),
        const ProfileGridSkeleton(),
      ],
    );
  }

  Widget _buildBody(String targetUid) {
    final own = _isOwnProfile;
    return StreamBuilder<List<PostModel>>(
      stream: _unreleasedStream,
      builder: (context, unreleasedSnap) {
        final unreleased = unreleasedSnap.data ?? const <PostModel>[];
        final unreleasedLabel = unreleased.isEmpty
            ? 'Unreleased'
            : 'Unreleased · ${unreleased.length}';
        final bottomInset = MediaQuery.paddingOf(context).bottom;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildProfileHeader(targetUid: targetUid, own: own),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s5)),
            SliverToBoxAdapter(
              child: own
                  ? ProfileTabs(
                      selected: _selectedVideoTab,
                      labels: ['Shared', unreleasedLabel],
                      onSelect: (i) => setState(() => _selectedVideoTab = i),
                    )
                  : const Divider(height: 1, color: AppColors.line),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 2)),
            if (own && _selectedVideoTab == 1)
              _buildUnreleasedGrid(unreleasedSnap)
            else
              _buildSharedGrid(own),
            SliverToBoxAdapter(child: SizedBox(height: bottomInset + 24)),
          ],
        );
      },
    );
  }

  // ── ProfileHeader ───────────────────────────────────────────────────────

  Widget _buildProfileHeader({required String targetUid, required bool own}) {
    final user = _userModel;
    final photoUrl = user?.photoURL;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final displayName = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.username ?? '');
    final bio = user?.bio?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (own) {
                    _onOwnAvatarTap(hasPhoto ? photoUrl : null, targetUid);
                  } else if (hasPhoto) {
                    _showProfilePhotoPreview(photoUrl, targetUid);
                  }
                },
                child: Hero(
                  tag: 'profile-photo-$targetUid',
                  child: UnreelAvatar(
                    url: photoUrl,
                    size: AppSize.avatarProfile,
                    name: displayName,
                    ring: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppText.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: AppSpace.s3,
                      runSpacing: 2,
                      children: [
                        _buildPostCountItem(),
                        _buildStatItem(
                          user?.followersCount ?? 0,
                          'followers',
                          onTap: () => _showUserListSheet(
                            'Followers',
                            () => _followRepository.fetchFollowers(targetUid),
                          ),
                        ),
                        _buildStatItem(
                          user?.followingCount ?? 0,
                          'following',
                          onTap: () => _showUserListSheet(
                            'Following',
                            () => _followRepository.fetchFollowing(targetUid),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          if (bio.isNotEmpty)
            GestureDetector(
              onTap: own ? _showEditBioSheet : null,
              child: Text(
                bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(color: AppColors.text2),
              ),
            )
          else if (own)
            Pressable(
              onTap: _showEditBioSheet,
              semanticLabel: 'Add a bio',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    PhosphorIconsRegular.pencilSimple,
                    size: 18,
                    color: AppColors.text2,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Add a bio',
                    style: AppText.body.copyWith(color: AppColors.text2),
                  ),
                ],
              ),
            ),
          if (bio.isNotEmpty || own) const SizedBox(height: AppSpace.s4),
          if (own)
            Row(
              children: [
                Expanded(
                  child: UnreelButton.secondary(
                    label: 'Edit profile',
                    size: UnreelButtonSize.compact,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AccountSettingsPage(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                UnreelIconButton(
                  icon: PhosphorIconsRegular.userPlus,
                  semanticLabel: 'Find friends',
                  size: 20,
                  disc: true,
                  onPressed: _openInviteFriends,
                ),
              ],
            )
          else if (user != null)
            StreamBuilder<UserModel?>(
              stream: _viewerStream,
              builder: (context, viewerSnap) {
                final viewer = viewerSnap.data;
                final isBlocked =
                    viewer?.blockedUsers.contains(user.uid) ?? false;
                if (isBlocked) {
                  return _UnblockButton(
                    targetUid: user.uid,
                    userRepository: _userRepository,
                  );
                }
                return FollowButton(
                  targetUser: user,
                  followRepository: _followRepository,
                  large: true,
                );
              },
            ),
        ],
      ),
    );
  }

  void _openInviteFriends() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InviteFriendsPage(
          onContinue: () => Navigator.pop(context),
          photoURL: _userModel?.photoURL,
          showCloseButton: true,
        ),
      ),
    );
  }

  Widget _buildPostCountItem() {
    return StreamBuilder<List<PostModel>>(
      stream: _countStream,
      builder: (context, snapshot) {
        final posts = snapshot.data ?? const <PostModel>[];
        final postCount = posts.where((post) => post.isReadyForPlayback).length;
        return _buildStatItem(postCount, postCount == 1 ? 'video' : 'videos');
      },
    );
  }

  Widget _buildStatItem(int count, String label, {VoidCallback? onTap}) {
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: UnreelFormat.compact(count),
            style: AppText.caption.copyWith(
              color: AppColors.moon,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: ' $label', style: AppText.caption),
        ],
      ),
    );
    // Same vertical padding with or without onTap, so every stat in the
    // row shares one baseline.
    final padded = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: text,
    );
    if (onTap == null) return padded;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: padded,
    );
  }

  // ── Avatar ──────────────────────────────────────────────────────────────

  Future<void> _onOwnAvatarTap(String? photoUrl, String targetUid) async {
    if (photoUrl == null) {
      await _pickAndUploadPhoto();
      return;
    }
    final choice = await showUnreelSheet<String>(
      context: context,
      builder: (ctx) => UnreelSheet(
        title: 'Profile photo',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetOption(
              icon: PhosphorIconsRegular.image,
              label: 'See photo',
              onTap: () => Navigator.of(ctx).pop('view'),
            ),
            SheetOption(
              icon: PhosphorIconsRegular.camera,
              label: 'Change photo',
              onTap: () => Navigator.of(ctx).pop('change'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'view') _showProfilePhotoPreview(photoUrl, targetUid);
    if (choice == 'change') await _pickAndUploadPhoto();
  }

  void _showProfilePhotoPreview(String photoUrl, String targetUid) {
    showGeneralDialog(
      context: context,
      barrierLabel: 'Close photo',
      barrierDismissible: true,
      barrierColor: AppColors.night.withValues(alpha: 0.96),
      transitionDuration: AppDuration.base,
      transitionBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, animation, secondaryAnimation) {
        return GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: Hero(
                        tag: 'profile-photo-$targetUid',
                        child: MediaImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.contain,
                          errorWidget: (context, url, error) => const Icon(
                            PhosphorIconsRegular.imageBroken,
                            color: AppColors.text2,
                            size: 44,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 12,
                    child: UnreelIconButton(
                      icon: PhosphorIconsRegular.x,
                      semanticLabel: 'Close',
                      disc: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadPhoto() async {
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    try {
      if (mounted) {
        unawaited(
          showUnreelDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const UnreelDialog(
              title: 'Updating your photo…',
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        );
      }
      final url = await _storage.uploadProfilePhoto(
        uid: uid,
        file: File(picked.path),
      );
      await _userRepository.updateUserDocument(uid: uid, photoURL: url);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      showToast(context, 'Photo updated.', tone: ToastTone.success);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      showToast(
        context,
        'That photo didn\'t upload.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  // ── Bio ─────────────────────────────────────────────────────────────────

  Future<void> _saveBio() async {
    final uid = AppAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _userRepository.updateUserDocument(
        uid: uid,
        bio: _bioController.text.trim(),
      );
      if (mounted) {
        showToast(context, 'Bio saved.', tone: ToastTone.success);
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          'Your bio didn\'t save.',
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    }
  }

  void _showEditBioSheet() {
    _bioController.text = _userModel?.bio ?? '';
    showUnreelSheet<void>(
      context: context,
      builder: (ctx) => UnreelSheet(
        title: 'Your bio',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _bioController,
              maxLines: 4,
              maxLength: 150,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) => dismissKeyboard(ctx),
              onSubmitted: (_) => dismissKeyboard(ctx),
              style: AppText.body,
              decoration: InputDecoration(
                hintText: 'A line or two about you',
                hintStyle: AppText.body.copyWith(color: AppColors.text2),
                filled: true,
                fillColor: AppColors.surface3,
                counterStyle: AppText.micro.copyWith(color: AppColors.text2),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.field),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.field),
                  borderSide: const BorderSide(
                    color: AppColors.apricot,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            UnreelButton.primary(
              label: 'Save',
              onPressed: () async {
                dismissKeyboard(ctx);
                Navigator.of(ctx).pop();
                await _saveBio();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUserListSheet(
    String title,
    Future<List<UserModel>> Function() loader,
  ) {
    showUnreelSheet<void>(
      context: context,
      builder: (ctx) => _UserListSheet(title: title, loader: loader),
    );
  }

  // ── Grids ───────────────────────────────────────────────────────────────

  Widget _buildSharedGrid(bool own) {
    return StreamBuilder<List<PostModel>>(
      stream: _sharedStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const ProfileGridSkeleton();
        }
        if (snapshot.hasError) {
          return const SliverToBoxAdapter(
            child: ProfileEmptyState(
              message: 'These reels didn\'t load.',
              detail: 'Check your connection and try again.',
            ),
          );
        }
        final videos = (snapshot.data ?? const <PostModel>[])
            .where((p) => p.status != PostStatus.error)
            .toList();
        _scheduleVisibleThumbnailPreparation(videos);
        if (videos.isEmpty) {
          return SliverToBoxAdapter(
            child: own
                ? ProfileEmptyState(
                    message: 'No reels yet. Your first one is a prompt away.',
                    action: UnreelButton.primary(
                      label: 'Unreel it',
                      expand: false,
                      onPressed: _openUnreel,
                    ),
                  )
                : const ProfileEmptyState(message: 'No reels yet.'),
          );
        }
        if (_isPreparingVisibleThumbnails) return const ProfileGridSkeleton();
        return SliverGrid(
          gridDelegate: kProfileGridDelegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) => ProfileVideoTile(
              post: videos[index],
              state: ProfileTileState.shared,
              onTap: () => _openViewer(videos, index, showDownload: false),
            ),
            childCount: videos.length,
          ),
        );
      },
    );
  }

  Widget _buildUnreleasedGrid(AsyncSnapshot<List<PostModel>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const ProfileGridSkeleton();
    }
    if (snapshot.hasError) {
      return const SliverToBoxAdapter(
        child: ProfileEmptyState(
          message: 'These reels didn\'t load.',
          detail: 'Check your connection and try again.',
        ),
      );
    }
    final all = snapshot.data ?? const <PostModel>[];
    // The reel being made comes first, then finished and failed ones.
    final generating =
        all.where((p) => p.status == PostStatus.generating).toList();
    final rest = all.where((p) => p.status != PostStatus.generating).toList();
    final videos = [...generating, ...rest];
    _scheduleVisibleThumbnailPreparation(rest);

    if (videos.isEmpty) {
      return SliverToBoxAdapter(
        child: ProfileEmptyState(
          message: 'Nothing Unreleased. New reels land here first.',
          detail: 'Only you can see Unreleased reels.',
          action: UnreelButton.primary(
            label: 'Unreel it',
            expand: false,
            onPressed: _openUnreel,
          ),
        ),
      );
    }
    if (_isPreparingVisibleThumbnails && rest.isNotEmpty) {
      return const ProfileGridSkeleton();
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverGrid(
          gridDelegate: kProfileGridDelegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) => _buildUnreleasedTile(videos[index]),
            childCount: videos.length,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.edge,
              AppSpace.s5,
              AppSpace.edge,
              0,
            ),
            child: Text(
              'Only you can see Unreleased reels.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.text3),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnreleasedTile(PostModel post) {
    if (post.status == PostStatus.generating) {
      return ProfileVideoTile(
        post: post,
        state: ProfileTileState.generating,
        onTap: () => showToast(
          context,
          'Still unreeling.',
          detail: 'Rolling the film. About 1 min.',
        ),
      );
    }
    if (post.status == PostStatus.error || !post.isReadyForPlayback) {
      return ProfileVideoTile(
        post: post,
        state: ProfileTileState.failed,
        onTap: () => showToast(
          context,
          'That reel got tangled.',
          detail: 'Try it again from Unreel.',
          tone: ToastTone.error,
        ),
        onLongPress: () => _showUnreleasedActions(post),
      );
    }
    return ProfileVideoTile(
      post: post,
      state: ProfileTileState.unreleased,
      onTap: () => _showPublishSheet(post),
      onRelease: () => _showPublishSheet(post),
      onLongPress: () => _showUnreleasedActions(post),
    );
  }

  void _openViewer(
    List<PostModel> posts,
    int index, {
    required bool showDownload,
  }) {
    if (FeatureFlags.kProfileExpandVideoV2Enabled) {
      unawaited(
        _profileExpandOrchestrator.prime(posts: posts, currentIndex: index),
      );
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => InstagramPostView(
          posts: posts,
          initialIndex: index,
          orchestrator: FeatureFlags.kProfileExpandVideoV2Enabled
              ? _profileExpandOrchestrator
              : null,
          showDownload: showDownload,
        ),
      ),
    );
  }

  void _openUnreel() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    MainTabController().openCreate();
  }

  Future<void> _showUnreleasedActions(PostModel post) async {
    final ready = post.isReadyForPlayback;
    final choice = await showUnreelSheet<String>(
      context: context,
      builder: (ctx) => UnreelSheet(
        title: 'This reel',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ready)
              SheetOption(
                icon: PhosphorIconsRegular.paperPlaneTilt,
                label: 'Release',
                onTap: () => Navigator.of(ctx).pop('release'),
              ),
            if (ready)
              SheetOption(
                icon: PhosphorIconsRegular.play,
                label: 'Watch',
                onTap: () => Navigator.of(ctx).pop('watch'),
              ),
            SheetOption(
              icon: PhosphorIconsRegular.trash,
              label: 'Delete reel',
              destructive: true,
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'release':
        _showPublishSheet(post);
      case 'watch':
        _openViewer([post], 0, showDownload: true);
      case 'delete':
        await _confirmDelete(post);
    }
  }

  Future<void> _confirmDelete(PostModel post) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this reel?',
      message:
          'It disappears from your profile and the feed. There\'s no undo.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;
    try {
      await _postRepository.deletePost(post.postId);
      if (!mounted) return;
      showToast(context, 'Reel deleted.', tone: ToastTone.success);
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'That reel didn\'t delete.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  void _showPublishSheet(PostModel post) {
    if (FeatureFlags.kProfileExpandVideoV2Enabled) {
      unawaited(
        _profileExpandOrchestrator.prime(posts: [post], currentIndex: 0),
      );
    }
    DraftPublishPage.show(
      context,
      post: post,
      orchestrator: _profileExpandOrchestrator,
      onPublish: ({
        required String postId,
        String? description,
        List<String>? hashtags,
      }) async {
        await _publishDraft(
          postId,
          description: description,
          hashtags: hashtags,
        );
        if (mounted) Navigator.of(context).pop();
      },
    );
  }

  Future<void> _publishDraft(
    String postId, {
    String? description,
    List<String>? hashtags,
  }) async {
    try {
      await PostRepository().publishPostWith(
        postId,
        description:
            description != null && description.isNotEmpty ? description : null,
      );
      if (!mounted) return;
      showToast(
        context,
        'Released.',
        detail: 'Your reel is out in the world.',
        tone: ToastTone.success,
      );
    } catch (_) {
      if (!mounted) return;
      showToast(
        context,
        'That reel didn\'t release.',
        detail: 'Try again in a moment.',
        tone: ToastTone.error,
      );
    }
  }

  // ── Thumbnail warm-up ───────────────────────────────────────────────────

  void _scheduleVisibleThumbnailPreparation(List<PostModel> videos) {
    final visiblePosts = videos.take(_profileReadyThumbCount).toList();
    final signature = visiblePosts
        .map((post) => '${post.postId}:${post.thumbnailUrl ?? ''}')
        .join('|');
    if (signature == _visiblePreparationSignature) return;
    _visiblePreparationSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() => _isPreparingVisibleThumbnails = true);
      final tasks = <Future<void>>[];
      for (final post in visiblePosts) {
        final thumb = post.thumbnailUrl;
        if (thumb != null && thumb.isNotEmpty) {
          tasks.add(_precacheThumbnail(thumb));
        }
      }
      await Future.wait(tasks);
      if (!mounted || _visiblePreparationSignature != signature) return;
      setState(() => _isPreparingVisibleThumbnails = false);
    });
  }

  Future<void> _precacheThumbnail(String thumbnailUrl) async {
    try {
      await precacheImage(mediaImageProvider(thumbnailUrl), context);
    } catch (_) {}
  }
}

// ─── Followers / following sheet ─────────────────────────────────────────────

class _UserListSheet extends StatefulWidget {
  final String title;
  final Future<List<UserModel>> Function() loader;

  const _UserListSheet({required this.title, required this.loader});

  @override
  State<_UserListSheet> createState() => _UserListSheetState();
}

class _UserListSheetState extends State<_UserListSheet> {
  late final Future<List<UserModel>> _future = widget.loader();

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    return UnreelSheet(
      title: widget.title,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: FutureBuilder<List<UserModel>>(
          future: _future,
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  4,
                  (_) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        SkeletonBox(
                          width: AppSize.avatarRow,
                          height: AppSize.avatarRow,
                          shape: BoxShape.circle,
                          color: AppColors.surface3,
                        ),
                        SizedBox(width: AppSpace.s3),
                        SkeletonBox(
                          width: 140,
                          height: 16,
                          radius: 8,
                          color: AppColors.surface3,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: Text(
                  'This list didn\'t load. Try again in a moment.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
              );
            }
            final users = snap.data ?? const <UserModel>[];
            if (users.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: Text(
                  'No one here yet.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: users.length,
              itemBuilder: (ctx, i) {
                final user = users[i];
                return UserRow(
                  user: user,
                  trailing: const Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: AppColors.text2,
                  ),
                  onTap: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => ProfilePage(userId: user.uid),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _UnblockButton extends StatefulWidget {
  final String targetUid;
  final UserRepository userRepository;

  const _UnblockButton({required this.targetUid, required this.userRepository});

  @override
  State<_UnblockButton> createState() => _UnblockButtonState();
}

class _UnblockButtonState extends State<_UnblockButton> {
  bool _loading = false;

  Future<void> _unblock() async {
    final currentUid = AppAuth.instance.currentUser?.uid;
    if (currentUid == null || _loading) return;
    setState(() => _loading = true);
    try {
      await widget.userRepository.unblockUser(currentUid, widget.targetUid);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'That didn\'t go through.',
          detail: 'Try again in a moment.',
          tone: ToastTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UnreelButton.secondary(
      label: 'Unblock',
      size: UnreelButtonSize.compact,
      loading: _loading,
      onPressed: _unblock,
    );
  }
}
