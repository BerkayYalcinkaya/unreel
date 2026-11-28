import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';

import '../theme/theme.dart';
import 'pressable.dart';
import 'unreel_format.dart';

/// The user's coin balance: a surface-1 pill with an apricot coin (Fill) and
/// the number in moon with a thousands separator.
class CoinBalance extends StatelessWidget {
  const CoinBalance({super.key, required this.coins, this.onTap});

  /// Null while loading.
  final int? coins;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = coins == null ? '–' : UnreelFormat.number(coins!);
    final pill = Container(
      height: AppSize.coin,
      padding: const EdgeInsets.symmetric(horizontal: 12),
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
        ],
      ),
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: coins == null ? 'Coins' : UnreelFormat.coins(coins!),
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
