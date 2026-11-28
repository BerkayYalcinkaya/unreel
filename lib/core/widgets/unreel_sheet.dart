import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'pressable.dart';

/// Opens a kit BottomSheet: surface-2, 24px top corners, `dim` backdrop,
/// opens over dur-base with ease-float and closes with ease-exit; swipe down
/// to close. Use for every choice or side task (pickers, share, report,
/// comments, Release details, coin shop).
Future<T?> showUnreelSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool useRootNavigator = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useRootNavigator: useRootNavigator,
    useSafeArea: true,
    backgroundColor: AppColors.surface2,
    barrierColor: AppColors.dim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    clipBehavior: Clip.antiAlias,
    sheetAnimationStyle: AppTheme.sheetAnimation,
  );
}

/// The sheet body: a 40×5 handle, a `title` with a close (x) in text-3, then
/// [child]. Side padding space-5; adds the bottom safe-area inset.
class UnreelSheet extends StatelessWidget {
  const UnreelSheet({
    super.key,
    required this.child,
    this.title,
    this.showClose = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.s5),
    this.scrollable = false,
  });

  final String? title;
  final Widget child;
  final bool showClose;
  final EdgeInsets padding;

  /// Wraps [child] in a scroll view (long option lists).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final body = Padding(padding: padding, child: child);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const SheetHandle(),
          if (title != null || showClose)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s5, 14, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title ?? '',
                      style: AppText.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (showClose)
                    Pressable(
                      onTap: () => Navigator.of(context).maybePop(),
                      semanticLabel: 'Close',
                      child: const SizedBox(
                        width: AppSize.touch,
                        height: AppSize.touch,
                        child: Icon(
                          PhosphorIconsRegular.x,
                          size: 22,
                          color: AppColors.text3,
                        ),
                      ),
                    ),
                ],
              ),
            )
          else
            const SizedBox(height: 12),
          if (scrollable)
            Flexible(child: SingleChildScrollView(child: body))
          else
            Flexible(child: body),
          SizedBox(height: (bottom > 0 ? bottom : AppSpace.s5) + 4),
        ],
      ),
    );
  }
}

/// The 40×5 line-strong sheet handle.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.lineStrong,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

/// One option in a sheet list (share, report, more…): icon + label (+ hint),
/// list-row radius, pressed rows on surface-3. [destructive] uses danger.
class SheetOption extends StatefulWidget {
  const SheetOption({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.destructive = false,
    this.selected = false,
    this.trailing,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? subtitle;
  final bool destructive;
  final bool selected;
  final Widget? trailing;

  @override
  State<SheetOption> createState() => _SheetOptionState();
}

class _SheetOptionState extends State<SheetOption> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.destructive
        ? AppColors.danger
        : widget.selected
        ? AppColors.apricot
        : AppColors.moon;
    final bg = widget.selected
        ? AppColors.apricotTint
        : _pressed
        ? AppColors.surface3
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: AppDuration.micro,
          curve: AppCurves.float,
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: AppSize.icon, color: fg),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.label, style: AppText.label.copyWith(color: fg)),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: AppText.caption.copyWith(color: AppColors.text2),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailing != null)
                widget.trailing!
              else if (widget.selected)
                const Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 22,
                  color: AppColors.apricot,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
