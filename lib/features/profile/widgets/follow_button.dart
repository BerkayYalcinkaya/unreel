import 'package:flutter/material.dart';

import '../../../core/models/user_model.dart';
import '../../../core/widgets/kit.dart';
import '../data/follow_repository.dart';

/// A self-contained follow/unfollow button that streams real-time state.
///
/// Follow is the apricot pill (accent chip style); Following is secondary.
/// [compact] — small pill for horizontal user lists.
/// [large]   — full-width 42px button for profile pages.
class FollowButton extends StatefulWidget {
  final UserModel targetUser;
  final FollowRepository followRepository;
  final bool compact;
  final bool large;

  const FollowButton({
    super.key,
    required this.targetUser,
    required this.followRepository,
    this.compact = false,
    this.large = false,
  });

  @override
  State<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<FollowButton> {
  bool _loading = false;
  late Stream<bool> _isFollowing;

  @override
  void initState() {
    super.initState();
    _isFollowing = widget.followRepository.streamIsFollowing(
      widget.targetUser.uid,
    );
  }

  @override
  void didUpdateWidget(covariant FollowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetUser.uid != widget.targetUser.uid ||
        oldWidget.followRepository != widget.followRepository) {
      _isFollowing = widget.followRepository.streamIsFollowing(
        widget.targetUser.uid,
      );
    }
  }

  Future<bool> _confirmUnfollow() async {
    final handle = widget.targetUser.username ?? 'user';
    final result = await showUnreelSheet<bool>(
      context: context,
      builder: (ctx) => UnreelSheet(
        title: 'Unfollow @$handle?',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Their reels stop showing up for you. You can follow again anytime.',
              style: AppText.body.copyWith(color: AppColors.text2),
            ),
            const SizedBox(height: AppSpace.s6),
            Row(
              children: [
                Expanded(
                  child: UnreelButton.secondary(
                    label: 'Keep following',
                    inSheet: true,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: UnreelButton.secondary(
                    label: 'Unfollow',
                    inSheet: true,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return result ?? false;
  }

  Future<void> _handleTap(bool isFollowing) async {
    if (_loading) return;
    if (isFollowing && !await _confirmUnfollow()) return;
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      if (isFollowing) {
        await widget.followRepository.unfollow(widget.targetUser.uid);
      } else {
        await widget.followRepository.follow(widget.targetUser.uid);
      }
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
    return StreamBuilder<bool>(
      stream: _isFollowing,
      builder: (context, snapshot) {
        final isFollowing = snapshot.data ?? false;
        final label = isFollowing ? 'Following' : 'Follow';

        if (widget.large) {
          return AnimatedOpacity(
            duration: AppDuration.micro,
            opacity: _loading ? 0.5 : 1,
            child: isFollowing
                ? UnreelButton.secondary(
                    label: label,
                    size: UnreelButtonSize.compact,
                    onPressed: () => _handleTap(isFollowing),
                  )
                : _FollowPill(
                    label: label,
                    height: AppSize.buttonCompact,
                    expand: true,
                    onTap: () => _handleTap(isFollowing),
                  ),
          );
        }

        return AnimatedOpacity(
          duration: AppDuration.micro,
          opacity: _loading ? 0.5 : 1,
          child: _FollowPill(
            label: label,
            following: isFollowing,
            height: widget.compact ? AppSize.tag + 2 : AppSize.chip,
            small: widget.compact,
            onTap: () => _handleTap(isFollowing),
          ),
        );
      },
    );
  }
}

class _FollowPill extends StatelessWidget {
  const _FollowPill({
    required this.label,
    required this.height,
    required this.onTap,
    this.following = false,
    this.expand = false,
    this.small = false,
  });

  final String label;
  final double height;
  final VoidCallback onTap;
  final bool following;
  final bool expand;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final fg = following ? AppColors.moon : AppColors.onApricot;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: small ? 12 : 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: following ? AppColors.surface2 : AppColors.apricot,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: (small ? AppText.micro : AppText.label).copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
