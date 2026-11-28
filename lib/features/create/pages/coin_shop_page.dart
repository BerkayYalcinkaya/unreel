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

/// The coin shop, full screen. Open it with `openCoinShop(context)` from
/// `widgets/coin_gate.dart`.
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

    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SubpageHeader(close: true),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s2,
                  AppSpace.edge,
                  bottom + AppSpace.s6,
                ),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Text('Get coins', style: AppText.display),
                      ),
                      CoinBalance(coins: currentCoins),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    'One-time packs. Every reel shows its cost before you tap.',
                    style: AppText.bodyLg.copyWith(color: AppColors.text2),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  for (var i = 0; i < _packages.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpace.s3),
                    _PackageRow(
                      package: _packages[i],
                      purchasing: _purchasingIndex == i,
                      enabled: _purchasingIndex == null,
                      onTap: () => _purchase(_packages[i], i),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    'Payments via the App Store. No subscription.',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      fontSize: 14,
                      color: AppColors.text2,
                    ),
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
            ),
          ],
        ),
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
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    UnreelFormat.coins(package.coins),
                    style: AppText.label.copyWith(fontSize: 18),
                    maxLines: 1,
                    softWrap: false,
                  ),
                  if (package.badge != null) ...[
                    const SizedBox(height: 4),
                    // Hugs its label instead of stretching across the row.
                    Container(
                      height: AppSize.tag,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.apricotTint,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          UnreelFormat.sentence(package.badge!),
                          style: AppText.micro.copyWith(
                            color: AppColors.apricot,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Container(
              height: AppSize.chip,
              constraints: const BoxConstraints(minWidth: 96),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: featured ? AppColors.apricot : AppColors.surface2,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child:
                  purchasing
                      ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              featured ? AppColors.onApricot : AppColors.moon,
                        ),
                      )
                      : Text(
                        package.price,
                        style: AppText.label.copyWith(
                          fontSize: 16,
                          color:
                              featured ? AppColors.onApricot : AppColors.moon,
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
