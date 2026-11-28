import 'dart:async';

import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:unreel/core/backend/app_auth.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/widgets/kit.dart';
import '../../feed/data/post_repository.dart';
import '../../feed/pages/instagram_post_view.dart';
import '../data/follow_repository.dart';
import '../data/user_repository.dart';
import '../widgets/follow_button.dart';
import '../widgets/profile_grid.dart';
import 'profile_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final UserRepository _userRepository = UserRepository();
  final PostRepository _postRepository = PostRepository();
  final FollowRepository _followRepository = FollowRepository();
  final String? _myUid = AppAuth.instance.currentUser?.uid;
  late TabController _tabController;
  Timer? _debounce;

  List<UserModel> _userResults = [];
  List<String> _hashtagResults = [];
  List<PostModel> _videoResults = [];
  bool _isLoading = false;
  String _searchQuery = '';

  List<UserModel> _discoverUsers = [];
  List<PostModel> _discoverVideos = [];
  bool _isDiscoverLoading = true;

  void _dismissKeyboard() {
    final focus = FocusScope.of(context);
    if (!focus.hasPrimaryFocus && focus.focusedChild != null) {
      focus.unfocus();
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _searchController.addListener(_onSearchChanged);
    _loadDiscoverContent();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMilliseconds),
      () {
        if (_searchController.text != _searchQuery) {
          _searchQuery = _searchController.text.trim();
          _performSearch();
        }
      },
    );
  }

  Future<void> _performSearch() async {
    if (_searchQuery.isEmpty) {
      setState(() {
        _userResults = [];
        _hashtagResults = [];
        _videoResults = [];
      });
      return;
    }
    setState(() => _isLoading = true);
    try {
      final q = _searchQuery.toLowerCase();
      final users = await _userRepository.searchUsersByNameOrUsername(
        q,
        limit: AppConstants.searchUserLimit,
      );
      final posts = await _postRepository.getReadyPublishedPosts(
        limit: AppConstants.searchPostLimit,
      );

      final queryLower = _searchQuery.toLowerCase().replaceAll('#', '');
      final Set<String> hashtags = {};
      final List<PostModel> videos = [];

      for (final post in posts) {
        for (final tag in post.hashtags) {
          if (tag.contains(queryLower)) hashtags.add('#$tag');
        }
        final combinedText =
            '${(post.description ?? '').toLowerCase()} ${(post.prompt ?? '').toLowerCase()}';
        if (combinedText.contains(_searchQuery.toLowerCase())) {
          videos.add(post);
        }
      }

      if (mounted) {
        setState(() {
          _userResults = users;
          _hashtagResults = hashtags.toList()..sort();
          _videoResults = videos;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadDiscoverContent() async {
    try {
      final users = await _userRepository.discoverUsers(
        limit: 5,
        excludeUid: _myUid,
      );
      final videos = await _postRepository.getReadyPublishedPosts(limit: 20);

      if (mounted) {
        setState(() {
          _discoverUsers = users;
          _discoverVideos = videos;
          _isDiscoverLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isDiscoverLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _dismissKeyboard,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildSearchBar(),
              if (_searchQuery.isNotEmpty) _buildFilterChips(),
              Expanded(child: _buildTabBarView()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, AppSpace.edge, 12),
      child: Row(
        children: [
          UnreelIconButton(
            icon: PhosphorIconsRegular.caretLeft,
            semanticLabel: 'Back',
            onPressed: () {
              _dismissKeyboard();
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surface1,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  const Icon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 20,
                    color: AppColors.text3,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onTapOutside: (_) => _dismissKeyboard(),
                      onSubmitted: (_) => _dismissKeyboard(),
                      style: AppText.body,
                      cursorColor: AppColors.apricot,
                      decoration: InputDecoration(
                        hintText: 'Search reels and people',
                        hintStyle: AppText.body.copyWith(
                          color: AppColors.text3,
                        ),
                        filled: false,
                        isCollapsed: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty ||
                      _searchController.text.isNotEmpty)
                    UnreelIconButton(
                      icon: PhosphorIconsRegular.x,
                      size: 18,
                      color: AppColors.text3,
                      semanticLabel: 'Clear search',
                      onPressed: () {
                        _dismissKeyboard();
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  else
                    const SizedBox(width: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final labels = [
      'People · ${_userResults.length}',
      'Tags · ${_hashtagResults.length}',
      'Reels · ${_videoResults.length}',
    ];
    return SizedBox(
      height: AppSize.chip + AppSpace.s3,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.edge,
          0,
          AppSpace.edge,
          AppSpace.s3,
        ),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.s2),
        itemBuilder: (context, i) => UnreelChip(
          label: labels[i],
          variant: _tabController.index == i
              ? UnreelChipVariant.selected
              : UnreelChipVariant.normal,
          onTap: () => _tabController.animateTo(i),
        ),
      ),
    );
  }

  Widget _buildTabBarView() {
    if (_isLoading) return _buildGridSkeleton();
    if (_searchQuery.isEmpty) return _buildDiscoverContent();
    return TabBarView(
      controller: _tabController,
      children: [_buildUsersList(), _buildHashtagsList(), _buildVideosList()],
    );
  }

  double get _bottomInset => MediaQuery.paddingOf(context).bottom + 24;

  Widget _buildUsersList() {
    if (_userResults.isEmpty) return _buildEmptyState();
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.edge,
        0,
        AppSpace.edge,
        _bottomInset,
      ),
      itemCount: _userResults.length,
      itemBuilder: (context, index) => _buildUserTile(_userResults[index]),
    );
  }

  Widget _buildUserTile(UserModel user) {
    return UserRow(
      user: user,
      onTap: () {
        _dismissKeyboard();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ProfilePage(userId: user.uid)),
        );
      },
      trailing: user.uid != _myUid
          ? FollowButton(targetUser: user, followRepository: _followRepository)
          : null,
    );
  }

  Widget _buildHashtagsList() {
    if (_hashtagResults.isEmpty) return _buildEmptyState();
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        AppSpace.edge,
        0,
        AppSpace.edge,
        _bottomInset,
      ),
      itemCount: _hashtagResults.length,
      itemBuilder: (context, index) =>
          _buildHashtagTile(_hashtagResults[index]),
    );
  }

  Widget _buildHashtagTile(String hashtag) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _dismissKeyboard();
        _searchController.text = hashtag;
        _tabController.animateTo(2);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: AppSize.avatarRow,
              height: AppSize.avatarRow,
              decoration: const BoxDecoration(
                color: AppColors.surface2,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsRegular.hash,
                color: AppColors.apricot,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(child: Text(hashtag, style: AppText.label)),
            const Icon(
              PhosphorIconsRegular.caretRight,
              size: 18,
              color: AppColors.text3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideosList() {
    if (_videoResults.isEmpty) return _buildEmptyState();
    return GridView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(bottom: _bottomInset),
      gridDelegate: kProfileGridDelegate,
      itemCount: _videoResults.length,
      itemBuilder: (context, index) => _buildVideoTile(_videoResults[index]),
    );
  }

  Widget _buildVideoTile(PostModel video) {
    return ProfileVideoTile(
      post: video,
      state: ProfileTileState.shared,
      onTap: () {
        _dismissKeyboard();
        final videoList = _searchQuery.isEmpty ? _discoverVideos : _videoResults;
        final idx = videoList.indexWhere((v) => v.postId == video.postId);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InstagramPostView(
              posts: videoList,
              initialIndex: idx >= 0 ? idx : 0,
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return const Align(
      alignment: Alignment.topCenter,
      child: ProfileEmptyState(message: 'No matches. Try another word.'),
    );
  }

  Widget _buildGridSkeleton() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: kProfileGridDelegate,
      itemCount: 9,
      itemBuilder: (_, __) => const SkeletonBox(radius: 0),
    );
  }

  Widget _buildDiscoverContent() {
    if (_isDiscoverLoading) return _buildGridSkeleton();
    if (_discoverUsers.isEmpty && _discoverVideos.isEmpty) {
      return const Align(
        alignment: Alignment.topCenter,
        child: ProfileEmptyState(
          message: 'No reels yet. Your first one is a prompt away.',
        ),
      );
    }
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (_discoverUsers.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.edge,
                AppSpace.s2,
                AppSpace.edge,
                AppSpace.s3,
              ),
              child: Text('People to follow', style: AppText.headline),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
                itemCount: _discoverUsers.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpace.s3),
                itemBuilder: (context, index) =>
                    _buildDiscoverUserCard(_discoverUsers[index]),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s8)),
        ],
        if (_discoverVideos.isNotEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpace.edge,
                0,
                AppSpace.edge,
                AppSpace.s3,
              ),
              child: Text('Fresh reels', style: AppText.headline),
            ),
          ),
          SliverGrid(
            gridDelegate: kProfileGridDelegate,
            delegate: SliverChildBuilderDelegate(
              (context, index) => _buildVideoTile(_discoverVideos[index]),
              childCount: _discoverVideos.length,
            ),
          ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: _bottomInset)),
      ],
    );
  }

  Widget _buildDiscoverUserCard(UserModel user) {
    return Pressable(
      onTap: () {
        _dismissKeyboard();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ProfilePage(userId: user.uid)),
        );
      },
      semanticLabel: '@${user.username ?? 'user'}',
      child: Container(
        width: 120,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s4,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface1,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            UnreelAvatar(
              url: user.photoURL,
              size: 60,
              name: user.username ?? user.displayName,
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              '@${user.username ?? 'user'}',
              style: AppText.caption.copyWith(color: AppColors.moon),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            if (user.uid != _myUid)
              FollowButton(
                targetUser: user,
                followRepository: _followRepository,
                compact: true,
              ),
          ],
        ),
      ),
    );
  }
}
