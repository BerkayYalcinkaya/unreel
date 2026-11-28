import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'unreel_button.dart';

/// Opens a kit ConfirmDialog for critical, irreversible decisions only
/// (delete a reel, delete the account, sign out, block someone, discard a
/// typed prompt). Title asks a question, body states the consequence, the
/// safe choice is on the left. Resolves to true when [confirmLabel] is tapped.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep it',
  bool destructive = true,
  IconData? icon,
}) async {
  final result = await showUnreelDialog<bool>(
    context: context,
    builder: (context) => UnreelDialog(
      icon: icon ?? (destructive ? PhosphorIconsRegular.trash : null),
      destructive: destructive,
      title: title,
      message: message,
      actions: [
        UnreelButton.secondary(
          label: cancelLabel,
          size: UnreelButtonSize.dialog,
          inSheet: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        destructive
            ? UnreelButton.danger(
                label: confirmLabel,
                onPressed: () => Navigator.of(context).pop(true),
              )
            : UnreelButton.primary(
                label: confirmLabel,
                size: UnreelButtonSize.dialog,
                onPressed: () => Navigator.of(context).pop(true),
              ),
      ],
    ),
  );
  return result ?? false;
}

/// Shows any dialog with the kit's motion: dim backdrop, fade plus an 8px
/// rise with ease-float, leaving with ease-exit.
Future<T?> showUnreelDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss',
    barrierColor: AppColors.dim,
    transitionDuration: AppDuration.base,
    useRootNavigator: true,
    pageBuilder: (context, _, __) => builder(context),
    transitionBuilder: (context, animation, _, child) =>
        FloatingTransition(animation: animation, child: child),
  );
}

/// The dialog card: surface-2, 24px corners, 24px padding, 28px from the
/// screen sides. Optional 52px icon disc, `title`, `body` text-2, then the
/// [actions] side by side (or [child] for custom content).
class UnreelDialog extends StatelessWidget {
  const UnreelDialog({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.destructive = false,
    this.child,
    this.actions = const [],
  });

  final String title;
  final String? message;
  final IconData? icon;
  final bool destructive;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final iconColor = destructive ? AppColors.danger : AppColors.apricot;
    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          28,
          24,
          28,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Material(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 24, color: iconColor),
                    ),
                    const SizedBox(height: AppSpace.s4),
                  ],
                  Text(title, textAlign: TextAlign.center, style: AppText.title),
                  if (message != null) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.text2),
                    ),
                  ],
                  if (child != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    child!,
                  ],
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s6),
                    Row(
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpace.s3),
                          Expanded(child: actions[i]),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
