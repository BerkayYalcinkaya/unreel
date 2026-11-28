import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'pressable.dart';

enum UnreelChipVariant {
  /// surface-2 (surface-3 inside sheets), moon text.
  normal,

  /// apricot-tint fill, apricot text. One per filter row.
  selected,

  /// apricot fill, on-apricot text, 38px. Only "Unreel this" on the feed.
  accent,

  /// 26px tag on top of an image, dark translucent (Use prompt).
  tag,

  /// 26px apricot tag (Release on Unreleased tiles, Cast spell).
  tagAccent,
}

/// Kit Chip: a pill for options, filters and quick actions next to content.
class UnreelChip extends StatelessWidget {
  const UnreelChip({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.variant = UnreelChipVariant.normal,
    this.caret = false,
    this.fill = false,
    this.inSheet = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final UnreelChipVariant variant;

  /// Shows a text-3 caret when the chip opens a sheet (Style: Cinematic).
  final bool caret;

  /// Stretches to the width it is given and centers its content (equal
  /// chips side by side, e.g. Style and Model).
  final bool fill;
  final bool inSheet;

  bool get _isTag =>
      variant == UnreelChipVariant.tag || variant == UnreelChipVariant.tagAccent;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (variant) {
      UnreelChipVariant.normal => (
        inSheet ? AppColors.surface3 : AppColors.surface2,
        AppColors.moon,
      ),
      UnreelChipVariant.selected => (AppColors.apricotTint, AppColors.apricot),
      UnreelChipVariant.accent => (AppColors.apricot, AppColors.onApricot),
      UnreelChipVariant.tag => (AppColors.scrim, AppColors.onVideo),
      UnreelChipVariant.tagAccent => (AppColors.apricot, AppColors.onApricot),
    };

    final height = switch (variant) {
      UnreelChipVariant.accent => AppSize.chipAccent,
      UnreelChipVariant.tag || UnreelChipVariant.tagAccent => AppSize.tag,
      _ => AppSize.chip,
    };

    final textStyle = _isTag
        ? AppText.micro.copyWith(color: fg, fontWeight: FontWeight.w600)
        : AppText.label.copyWith(color: fg);
    final iconSize = _isTag ? 13.0 : AppSize.iconChip;

    final chip = Container(
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: _isTag ? 10 : (variant == UnreelChipVariant.accent ? 16 : 14),
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      // LayoutBuilder: only flex the label when the width is bounded, so the
      // chip also works as a plain child of a Row.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final text = Text(
            label,
            style: textStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
          return Row(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: iconSize, color: fg),
                SizedBox(width: _isTag ? 4 : 6),
              ],
              if (constraints.hasBoundedWidth) Flexible(child: text) else text,
              if (caret) ...[
                const SizedBox(width: 6),
                Icon(
                  PhosphorIconsRegular.caretDown,
                  size: 14,
                  color: inSheet ? AppColors.text2 : AppColors.text3,
                ),
              ],
            ],
          );
        },
      ),
    );

    if (onTap == null) return chip;
    return Pressable(onTap: onTap, semanticLabel: label, child: chip);
  }
}
