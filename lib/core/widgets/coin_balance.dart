import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'pressable.dart';
import 'unreel_format.dart';

/// The user's coin balance: a surface-1 pill with an apricot coin (Fill) and
/// the number in moon with a thousands separator. With [showAdd] a small
/// apricot "+" sits at the end of the pill (tap opens the coin shop).
class CoinBalance extends StatelessWidget {
  const CoinBalance({
    super.key,
    required this.coins,
    this.onTap,
    this.showAdd = false,
  });

  /// Null while loading.
  final int? coins;
  final VoidCallback? onTap;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    final label = coins == null ? '–' : UnreelFormat.number(coins!);
    final pill = Container(
      height: AppSize.coin,
      padding: EdgeInsets.only(left: 12, right: showAdd ? 5 : 12),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            PhosphorIconsFill.coins,
            size: 18,
            color: AppColors.apricot,
          ),
          const SizedBox(width: 6),
          Text(label, style: AppText.label),
          if (showAdd) ...[
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColors.apricot,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                PhosphorIconsBold.plus,
                size: 13,
                color: AppColors.onApricot,
              ),
            ),
          ],
        ],
      ),
    );
    return Pressable(
      onTap: onTap,
      semanticLabel:
          coins == null
              ? 'Coins'
              : showAdd
              ? '${UnreelFormat.coins(coins!)}, get coins'
              : UnreelFormat.coins(coins!),
      child: pill,
    );
  }
}

/// The Unreel+ badge: an opal pill with ink text, 700 weight.
class UnreelPlusBadge extends StatelessWidget {
  const UnreelPlusBadge({super.key, this.onTap, this.small = false});

  final VoidCallback? onTap;

  /// 26px version for inline use (settings rows, tiles).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      height: small ? AppSize.tag : AppSize.coin,
      padding: EdgeInsets.symmetric(horizontal: small ? 10 : 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppEffects.opal,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        'Unreel+',
        style: (small ? AppText.micro : AppText.label).copyWith(
          color: AppColors.onOpal,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (onTap == null) return badge;
    return Pressable(onTap: onTap, semanticLabel: 'Unreel+', child: badge);
  }
}
