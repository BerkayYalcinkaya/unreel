import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'pressable.dart';
import 'unreel_format.dart';

enum UnreelButtonVariant { primary, secondary, danger, opal, wait }

enum UnreelButtonSize { block, compact, dialog }

/// Kit Button: a pill whose label is a verb (1 to 3 words, no punctuation).
///
/// - primary: apricot + glow, at most one per screen.
/// - secondary: surface-2 (surface-3 when [inSheet]).
/// - danger: only in a ConfirmDialog.
/// - opal: only for buying Unreel+.
/// - wait: while a reel is Unreeling; stays tappable to explain why.
///
/// A button that spends coins shows [cost] after a divider.
class UnreelButton extends StatelessWidget {
  const UnreelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = UnreelButtonVariant.primary,
    this.size = UnreelButtonSize.block,
    this.icon,
    this.cost,
    this.loading = false,
    this.inSheet = false,
    this.expand = true,
    this.labelSize,
  });

  const UnreelButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = UnreelButtonSize.block,
    this.icon,
    this.cost,
    this.loading = false,
    this.inSheet = false,
    this.expand = true,
    this.labelSize,
  }) : variant = UnreelButtonVariant.primary;

  const UnreelButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = UnreelButtonSize.block,
    this.icon,
    this.cost,
    this.loading = false,
    this.inSheet = false,
    this.expand = true,
    this.labelSize,
  }) : variant = UnreelButtonVariant.secondary;

  const UnreelButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = UnreelButtonSize.dialog,
    this.icon,
    this.loading = false,
    this.inSheet = false,
    this.expand = true,
    this.labelSize,
  }) : variant = UnreelButtonVariant.danger,
       cost = null;

  const UnreelButton.opal({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = UnreelButtonSize.block,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.labelSize,
  }) : variant = UnreelButtonVariant.opal,
       cost = null,
       inSheet = false;

  const UnreelButton.wait({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = UnreelButtonSize.block,
    this.icon,
    this.cost,
    this.inSheet = false,
    this.expand = true,
    this.labelSize,
  }) : variant = UnreelButtonVariant.wait,
       loading = false;

  final String label;
  final VoidCallback? onPressed;
  final UnreelButtonVariant variant;
  final UnreelButtonSize size;
  final IconData? icon;
  final int? cost;
  final bool loading;
  final bool inSheet;
  final bool expand;

  /// Overrides the label size (e.g. the large "Unreel it" CTA).
  final double? labelSize;

  double get _height => switch (size) {
    UnreelButtonSize.block => AppSize.button,
    UnreelButtonSize.compact => AppSize.buttonCompact,
    UnreelButtonSize.dialog => AppSize.dialogButton,
  };

  Color get _fg => switch (variant) {
    UnreelButtonVariant.primary => AppColors.onApricot,
    UnreelButtonVariant.secondary => AppColors.moon,
    UnreelButtonVariant.danger => AppColors.onDanger,
    UnreelButtonVariant.opal => AppColors.onOpal,
    UnreelButtonVariant.wait => inSheet ? AppColors.text2 : AppColors.text3,
  };

  BoxDecoration get _decoration {
    final radius = BorderRadius.circular(AppRadius.pill);
    return switch (variant) {
      UnreelButtonVariant.primary => BoxDecoration(
        color: AppColors.apricot,
        borderRadius: radius,
        boxShadow: onPressed == null ? null : AppEffects.glowApricot,
      ),
      UnreelButtonVariant.secondary => BoxDecoration(
        color: inSheet ? AppColors.surface3 : AppColors.surface2,
        borderRadius: radius,
      ),
      UnreelButtonVariant.danger => BoxDecoration(
        color: AppColors.danger,
        borderRadius: radius,
      ),
      UnreelButtonVariant.opal => BoxDecoration(
        gradient: AppEffects.opal,
        borderRadius: radius,
        boxShadow: AppEffects.glowOpal,
      ),
      UnreelButtonVariant.wait => BoxDecoration(
        color: inSheet ? AppColors.surface3 : AppColors.surface2,
        borderRadius: radius,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final fg = _fg;
    final textStyle = (size == UnreelButtonSize.block
            ? AppText.buttonLabel
            : AppText.label)
        .copyWith(color: fg, fontSize: labelSize);

    // LayoutBuilder: flex the label and fill the width only when the width
    // is bounded, so the button also works as a plain child of a Row.
    final button = LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.hasBoundedWidth;
        final text = Text(
          label,
          style: textStyle,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );
        final Widget content = loading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: AppSize.iconButton, color: fg),
                    const SizedBox(width: AppSpace.s2),
                  ],
                  if (bounded) Flexible(child: text) else text,
                  if (cost != null) ...[
                    Container(
                      width: 1,
                      height: 20,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s3,
                      ),
                      color: variant == UnreelButtonVariant.primary
                          ? AppColors.onApricot.withValues(alpha: 0.24)
                          : AppColors.lineStrong,
                    ),
                    Icon(PhosphorIconsFill.coins, size: 18, color: fg),
                    const SizedBox(width: AppSpace.s1),
                    Text(UnreelFormat.number(cost!), style: textStyle),
                  ],
                ],
              );
        final fill = expand && bounded;
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: _height),
          child: Container(
            width: fill ? double.infinity : null,
            padding: EdgeInsets.symmetric(
              horizontal: size == UnreelButtonSize.block
                  ? AppSpace.s6
                  : AppSpace.s5,
              vertical: AppSpace.s2,
            ),
            alignment: fill ? Alignment.center : null,
            decoration: _decoration,
            child: content,
          ),
        );
      },
    );

    return Pressable(
      onTap: loading ? null : onPressed,
      semanticLabel: cost != null ? '$label, ${UnreelFormat.coins(cost!)}' : label,
      child: AnimatedOpacity(
        duration: AppDuration.micro,
        opacity: onPressed == null && !loading ? 0.45 : 1,
        child: button,
      ),
    );
  }
}

/// Icon-only button: 42 square on a disc, or a bare 44pt touch target.
class UnreelIconButton extends StatelessWidget {
  const UnreelIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.size = AppSize.icon,
    this.color = AppColors.moon,
    this.disc = false,
    this.discColor = AppColors.surface2,
    this.discSize = AppSize.buttonCompact,
    this.shadows,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final Color color;
  final bool disc;
  final Color discColor;
  final double discSize;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: size, color: color, shadows: shadows);
    return Pressable(
      onTap: onPressed,
      semanticLabel: semanticLabel,
      child: SizedBox(
        width: disc ? discSize : AppSize.touch,
        height: disc ? discSize : AppSize.touch,
        child: Center(
          child: disc
              ? Container(
                  width: discSize,
                  height: discSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: discColor,
                    shape: BoxShape.circle,
                  ),
                  child: glyph,
                )
              : glyph,
        ),
      ),
    );
  }
}
