import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:unreel/core/backend/app_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/services/purchases_service.dart';
import '../../../core/widgets/kit.dart';
import '../providers/coin_provider.dart';

const _packages = AppConstants.coinPackages;

/// The coin shop, shown as a kit BottomSheet body. Open it with
/// `openCoinShop(context)` from `widgets/coin_gate.dart`.
class CoinShopPage extends ConsumerStatefulWidget {
  const CoinShopPage({super.key});

  @override
  ConsumerState<CoinShopPage> createState() => _CoinShopPageState();
}

class _CoinShopPageState extends ConsumerState<CoinShopPage> {
  int? _purchasingIndex;

  Future<void> _purchase(CoinPackage package, int index) async {
    if (AppAuth.instance.currentUser == null) return;

    setState(() => _purchasingIndex = index);
    try {
      // Mock purchase: no store integration yet, always succeeds.
      await PurchasesService.purchaseCoins(package.coins);
      if (!mounted) return;
      showToast(
        context,
        'Coins added',
        detail: '+${UnreelFormat.coins(package.coins)}',
        tone: ToastTone.success,
      );
    } catch (e) {
      if (!mounted) return;
      showToast(
        context,
        "That purchase didn't go through",
        detail: 'Nothing was charged. Try again?',
        tone: ToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _purchasingIndex = null);
    }
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final currentCoins = ref.watch(coinBalanceProvider).valueOrNull;

    return UnreelSheet(
      title: 'Get coins',
      scrollable: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'One-time packs. Every reel shows its cost before you tap.',
                  style: AppText.body.copyWith(color: AppColors.text2),
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              CoinBalance(coins: currentCoins),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          for (var i = 0; i < _packages.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpace.s2),
            _PackageRow(
              package: _packages[i],
              purchasing: _purchasingIndex == i,
              enabled: _purchasingIndex == null,
              onTap: () => _purchase(_packages[i], i),
            ),
          ],
          const SizedBox(height: AppSpace.s5),
          Text(
            'Payments via the App Store. No subscription.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: AppColors.text3),
          ),
          const SizedBox(height: AppSpace.s1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FooterLink(
                label: 'Terms',
                onTap: () => _open(AppConstants.termsUrl),
              ),
              Text(
                ' · ',
                style: AppText.caption.copyWith(color: AppColors.text3),
              ),
              _FooterLink(
                label: 'Privacy',
                onTap: () => _open(AppConstants.privacyUrl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PackageRow extends StatelessWidget {
  const _PackageRow({
    required this.package,
    required this.purchasing,
    required this.enabled,
    required this.onTap,
  });

  final CoinPackage package;
  final bool purchasing;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final featured = package.badge != null;
    return Pressable(
      onTap: enabled ? onTap : null,
      semanticLabel: '${UnreelFormat.coins(package.coins)}, ${package.price}',
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(
            color: featured ? AppColors.apricot : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              PhosphorIconsFill.coins,
              size: 22,
              color: AppColors.apricot,
            ),
            const SizedBox(width: AppSpace.s3),
            Flexible(
              child: Text(
                UnreelFormat.coins(package.coins),
                style: AppText.label.copyWith(fontSize: 16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (package.badge != null) ...[
              const SizedBox(width: AppSpace.s2),
              Container(
                height: AppSize.tag,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.apricotTint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  UnreelFormat.sentence(package.badge!),
                  style: AppText.micro.copyWith(
                    color: AppColors.apricot,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const Spacer(),
            const SizedBox(width: AppSpace.s2),
            Container(
              height: AppSize.chip,
              constraints: const BoxConstraints(minWidth: 84),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: featured ? AppColors.apricot : AppColors.surface2,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: purchasing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: featured ? AppColors.onApricot : AppColors.moon,
                      ),
                    )
                  : Text(
                      package.price,
                      style: AppText.label.copyWith(
                        color: featured ? AppColors.onApricot : AppColors.moon,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          style: AppText.caption.copyWith(color: AppColors.text2),
        ),
      ),
    );
  }
}
