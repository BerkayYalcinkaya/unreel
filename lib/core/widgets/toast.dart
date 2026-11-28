import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';

enum ToastTone { info, success, warning, error }

/// Shows a kit Toast: surface-3 card, lift shadow, 16px from the sides and
/// above the tab bar, a leading Fill icon, a bold first line and an optional
/// text-2 second line. Stays 4 seconds. One at a time.
///
/// Copy: plain fact first ("Released. Your reel is out in the world.").
void showToast(
  BuildContext context,
  String message, {
  String? detail,
  ToastTone tone = ToastTone.info,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = AppDuration.toast,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        clipBehavior: Clip.none,
        duration: duration,
        dismissDirection: DismissDirection.down,
        content: Toast(
          message: message,
          detail: detail,
          tone: tone,
          icon: icon,
          actionLabel: actionLabel,
          onAction: onAction == null
              ? null
              : () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
        ),
      ),
    );
}

/// The toast card itself.
class Toast extends StatelessWidget {
  const Toast({
    super.key,
    required this.message,
    this.detail,
    this.tone = ToastTone.info,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? detail;
  final ToastTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (IconData defaultIcon, Color color) = switch (tone) {
      ToastTone.info => (PhosphorIconsFill.bellRinging, AppColors.apricot),
      ToastTone.success => (PhosphorIconsFill.checkCircle, AppColors.success),
      ToastTone.warning => (PhosphorIconsFill.warning, AppColors.warning),
      ToastTone.error => (PhosphorIconsFill.warningCircle, AppColors.danger),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppEffects.lift,
      ),
      child: Row(
        children: [
          Icon(icon ?? defaultIcon, size: 22, color: color),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: AppText.label),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: AppText.caption.copyWith(color: AppColors.text2),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: AppSpace.s3),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  actionLabel!,
                  style: AppText.label.copyWith(color: AppColors.apricot),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
