import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/utils/media_source.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/widgets/kit.dart';
import '../../profile/data/follow_repository.dart';

/// Kit NotificationRow: who did what, when, and a thumbnail or an action.
class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.notification,
    this.onTap,
    this.onThumbnailTap,
    this.onJoinLive,
  });

  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onThumbnailTap;
  final VoidCallback? onJoinLive;

  bool get _isSystem => notification.type == NotificationType.generationComplete;

  List<InlineSpan> _spans() {
    final actor = (notification.actorUsername?.trim().isNotEmpty ?? false)
        ? notification.actorUsername!.trim()
        : 'Someone';
    const strong = TextStyle(fontWeight: FontWeight.w600);
    switch (notification.type) {
      case NotificationType.generationComplete:
        return const [
          TextSpan(text: 'Poof. Your reel is ready.', style: strong),
          TextSpan(text: ' Release it when you like.'),
        ];
      case NotificationType.like:
        return [
          TextSpan(text: actor, style: strong),
          const TextSpan(text: ' liked your reel'),
        ];
      case NotificationType.comment:
        final text = notification.commentText?.trim() ?? '';
        return [
          TextSpan(text: actor, style: strong),
          TextSpan(
            text: text.isEmpty ? ' commented on your reel' : ' commented: "$text"',
          ),
        ];
      case NotificationType.follow:
        return [
          TextSpan(text: actor, style: strong),
          const TextSpan(text: ' started following you'),
        ];
      case NotificationType.liveStarted:
        return [
          TextSpan(text: actor, style: strong),
          const TextSpan(text: ' went live'),
        ];
    }
  }

  Widget _buildTrailing() {
    switch (notification.type) {
      case NotificationType.follow:
        return _FollowBackChip(actorUid: notification.actorUid);
      case NotificationType.liveStarted:
        return _ApricotChip(label: 'Join live', onTap: onJoinLive ?? onTap);
      case NotificationType.like:
      case NotificationType.comment:
      case NotificationType.generationComplete:
        final thumb = notification.postThumbnailUrl;
        if (thumb == null || thumb.isEmpty) return const SizedBox.shrink();
        return GestureDetector(
          onTap: onThumbnailTap ?? onTap,
          behavior: HitTestBehavior.opaque,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 40,
              height: 56,
              child: MediaImage(
                imageUrl: thumb,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    const ColoredBox(color: AppColors.surface1),
                errorWidget: (_, __, ___) =>
                    const ColoredBox(color: AppColors.surface1),
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _isSystem
        ? const SystemAvatar(size: AppSize.avatarRow)
        : UnreelAvatar(
            url: notification.actorPhotoURL,
            size: AppSize.avatarRow,
            name: notification.actorUsername,
          );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.edge,
          vertical: 10,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: AppSize.avatarRow,
              height: AppSize.avatarRow,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  avatar,
                  if (notification.isUnread)
                    Positioned(
                      top: -1,
                      left: -1,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.apricot,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.night, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(style: AppText.row, children: _spans()),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeAgo(notification.createdAt),
                    style: AppText.caption.copyWith(color: AppColors.text3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            _buildTrailing(),
          ],
        ),
      ),
    );
  }
}

class _ApricotChip extends StatelessWidget {
  const _ApricotChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.apricot,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: AppText.label.copyWith(color: AppColors.onApricot),
        ),
      ),
    );
  }
}

/// "Follow back" for follow rows; turns into a quiet "Following" once done.
class _FollowBackChip extends StatefulWidget {
  const _FollowBackChip({required this.actorUid});

  final String actorUid;

  @override
  State<_FollowBackChip> createState() => _FollowBackChipState();
}

class _FollowBackChipState extends State<_FollowBackChip> {
  final FollowRepository _followRepository = FollowRepository();
  late final Stream<bool> _isFollowing = _followRepository.streamIsFollowing(
    widget.actorUid,
  );
  bool _busy = false;

  Future<void> _followBack() async {
    if (_busy || widget.actorUid.isEmpty) return;
    setState(() => _busy = true);
    try {
      await _followRepository.follow(widget.actorUid);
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
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _isFollowing,
      builder: (context, snapshot) {
        if (snapshot.data ?? false) {
          return Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  PhosphorIconsRegular.check,
                  size: 14,
                  color: AppColors.text2,
                ),
                const SizedBox(width: 4),
                Text(
                  'Following',
                  style: AppText.label.copyWith(color: AppColors.text2),
                ),
              ],
            ),
          );
        }
        return AnimatedOpacity(
          duration: AppDuration.micro,
          opacity: _busy ? 0.5 : 1,
          child: _ApricotChip(label: 'Follow back', onTap: _followBack),
        );
      },
    );
  }
}

/// Loading placeholder in the row's final shape.
class NotificationRowSkeleton extends StatelessWidget {
  const NotificationRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.edge, vertical: 10),
      child: Row(
        children: [
          SkeletonBox(
            width: AppSize.avatarRow,
            height: AppSize.avatarRow,
            shape: BoxShape.circle,
          ),
          SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 200, height: 14, radius: 7),
                SizedBox(height: 8),
                SkeletonBox(width: 60, height: 12, radius: 6),
              ],
            ),
          ),
          SizedBox(width: AppSpace.s3),
          SkeletonBox(width: 40, height: 56, radius: AppRadius.sm),
        ],
      ),
    );
  }
}
