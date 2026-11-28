import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/post_model.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/video_thumbnail_widget.dart';

/// The You grid: 3 columns of 9:16 tiles, 2px gutters, edge to edge.
const SliverGridDelegate kProfileGridDelegate =
    SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 9 / 16,
    );

enum ProfileTileState { shared, unreleased, generating, failed }

/// One reel in the You grid (kit VideoTile). Square corners.
class ProfileVideoTile extends StatelessWidget {
  const ProfileVideoTile({
    super.key,
    required this.post,
    required this.state,
    this.onTap,
    this.onRelease,
    this.onLongPress,
  });

  final PostModel post;
  final ProfileTileState state;
  final VoidCallback? onTap;
  final VoidCallback? onRelease;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    if (state == ProfileTileState.generating) {
      return GestureDetector(onTap: onTap, child: const UnreelingTile());
    }
    if (state == ProfileTileState.failed) {
      return GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          color: AppColors.surface1,
          padding: const EdgeInsets.all(AppSpace.s2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                PhosphorIconsFill.warningCircle,
                color: AppColors.danger,
                size: AppSize.icon,
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                'That reel got tangled.',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: AppColors.text2),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReelThumbnail(post: post),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000A0914), AppColors.scrim],
                ),
              ),
            ),
          ),
          if (state == ProfileTileState.shared)
            Positioned(
              left: 8,
              bottom: 6,
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsFill.play,
                    size: 13,
                    color: AppColors.onVideo,
                    shadows: AppEffects.videoIconShadow,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    UnreelFormat.compact(post.viewCount),
                    style: AppText.caption.copyWith(
                      color: AppColors.onVideo,
                      shadows: AppText.videoTextShadow,
                    ),
                  ),
                ],
              ),
            )
          else
            Positioned(
              left: 8,
              bottom: 8,
              child: UnreelChip(
                label: 'Release',
                variant: UnreelChipVariant.tagAccent,
                onTap: onRelease ?? onTap,
              ),
            ),
        ],
      ),
    );
  }
}

/// A reel's still frame: thumbnail, else a first frame from the video, else
/// a surface-1 block.
class ReelThumbnail extends StatelessWidget {
  const ReelThumbnail({super.key, required this.post});

  final PostModel post;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(color: AppColors.surface1);
    final thumbnailUrl = post.thumbnailUrl;
    if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) {
      return MediaImage(
        imageUrl: thumbnailUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }
    final videoUrl = post.videoUrl;
    if (videoUrl != null && videoUrl.isNotEmpty) {
      return VideoThumbnailWidget(
        key: ValueKey('thumb_${post.postId}'),
        videoUrl: videoUrl,
      );
    }
    return placeholder;
  }
}

/// Loading placeholders in the grid's final shape.
class ProfileGridSkeleton extends StatelessWidget {
  const ProfileGridSkeleton({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: kProfileGridDelegate,
      delegate: SliverChildBuilderDelegate(
        (context, index) => const SkeletonBox(radius: 0),
        childCount: count,
      ),
    );
  }
}

/// Kit ProfileTabs: two equal label tabs, active moon with a 2px apricot
/// underline, inactive text-3, a line hairline under both. Edge to edge.
class ProfileTabs extends StatelessWidget {
  const ProfileTabs({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.labels,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: SizedBox(
                    height: 46,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: AppDuration.micro,
                          curve: AppCurves.float,
                          style: AppText.label.copyWith(
                            color: i == selected
                                ? AppColors.moon
                                : AppColors.text3,
                          ),
                          child: Text(labels[i]),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: AnimatedOpacity(
                            duration: AppDuration.micro,
                            opacity: i == selected ? 1 : 0,
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                color: AppColors.apricot,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A person in a list: 44px avatar, @handle in label, name in caption.
class UserRow extends StatelessWidget {
  const UserRow({super.key, required this.user, this.onTap, this.trailing});

  final UserModel user;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final name = user.displayName;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            UnreelAvatar(
              url: user.photoURL,
              size: AppSize.avatarRow,
              name: user.username ?? name,
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '@${user.username ?? 'user'}',
                    style: AppText.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (name != null && name.isNotEmpty)
                    Text(
                      name,
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpace.s3),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Plain empty / error state: a line of copy and an optional action.
class ProfileEmptyState extends StatelessWidget {
  const ProfileEmptyState({
    super.key,
    required this.message,
    this.detail,
    this.action,
  });

  final String message;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.edge,
        AppSpace.s12,
        AppSpace.edge,
        AppSpace.s8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.text2),
          ),
          if (detail != null) ...[
            const SizedBox(height: AppSpace.s1),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.text3),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpace.s5),
            action!,
          ],
        ],
      ),
    );
  }
}
