import 'package:flutter/material.dart';
import 'package:unreel/core/theme/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_constants.dart';
import '../services/purchases_service.dart';
import 'kit.dart';

/// The Unreel+ paywall. Full screen, no tab bar. Unreel has no store
/// integration yet, so this is a local screen; it pops with a
/// [PaywallResult].
// TODO(data): plan names, prices and trials come from RevenueCat offerings
// once the store is wired; only the weekly plan from AppConstants exists now.
class ProPaywallPage extends StatefulWidget {
  const ProPaywallPage({super.key});

  @override
  State<ProPaywallPage> createState() => _ProPaywallPageState();
}

class _ProPaywallPageState extends State<ProPaywallPage> {
  bool _busy = false;

  Future<void> _subscribe() async {
    setState(() => _busy = true);
    try {
      await PurchasesService.purchasePro();
      if (mounted) Navigator.of(context).pop(PaywallResult.purchased);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(
        context,
        "That purchase didn't go through",
        detail: 'Nothing was charged. Try again?',
        tone: ToastTone.error,
      );
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final restored = await PurchasesService.restorePurchases();
    if (!mounted) return;
    if (restored) {
      Navigator.of(context).pop(PaywallResult.restored);
      return;
    }
    setState(() => _busy = false);
    showToast(
      context,
      'No Unreel+ membership found',
      detail: 'Restore checks the account you are signed in with.',
      tone: ToastTone.warning,
    );
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    const weeklyCoins = AppConstants.proWeeklyCoins;
    const reelsPerWeek = AppConstants.proWeeklyCoins ~/ AppConstants.reelCoins;

    return Scaffold(
      backgroundColor: AppColors.night,
      body: Stack(
        children: [
          // Soft opal light at the top.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.55,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppEffects.opalLight()),
            ),
          ),
          Column(
            children: [
              SizedBox(height: padding.top),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, AppSpace.s4, 0),
                  child: UnreelIconButton(
                    icon: PhosphorIconsRegular.x,
                    semanticLabel: 'Close',
                    disc: true,
                    discSize: 36,
                    size: 18,
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context)
                            .pop(PaywallResult.cancelled),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.edge,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpace.s2),
                      const AppIconImage(size: 88, glow: true),
                      const SizedBox(height: AppSpace.s5),
                      // The name itself is the headline, in opal.
                      ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (bounds) =>
                            AppEffects.opal.createShader(bounds),
                        child: const Text(
                          'Unreel+',
                          textAlign: TextAlign.center,
                          style: AppText.displayXl,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        'More reels, less waiting.',
                        textAlign: TextAlign.center,
                        style: AppText.bodyLg.copyWith(color: AppColors.text2),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _Benefit(
                        icon: PhosphorIconsRegular.coins,
                        text: '${UnreelFormat.number(weeklyCoins)} coins '
                            'every week',
                      ),
                      const _Benefit(
                        icon: PhosphorIconsRegular.filmStrip,
                        text: 'About $reelsPerWeek reels a week',
                      ),
                      const _Benefit(
                        icon: PhosphorIconsRegular.storefront,
                        text: 'Top up anytime in the coin shop',
                      ),
                      const _Benefit(
                        icon: PhosphorIconsRegular.broadcast,
                        text: 'Spend coins on reels, spells and live',
                      ),
                      const SizedBox(height: AppSpace.s5),
                      const _PlanOption(
                        name: 'Weekly',
                        price: '${AppConstants.proWeeklyPrice} / week',
                        selected: true,
                      ),
                      const SizedBox(height: AppSpace.s4),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.edge,
                  AppSpace.s3,
                  AppSpace.edge,
                  (padding.bottom > 0 ? padding.bottom : AppSpace.s4),
                ),
                child: Column(
                  children: [
                    UnreelButton.opal(
                      label: 'Start Unreel+',
                      loading: _busy,
                      onPressed: _subscribe,
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _footerText('Cancel anytime'),
                        _dot(),
                        _FooterLink(
                          label: 'Restore purchase',
                          onTap: _busy ? null : _restore,
                        ),
                        _dot(),
                        _FooterLink(
                          label: 'Terms',
                          onTap: () => _open(AppConstants.termsUrl),
                        ),
                        _dot(),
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
        ],
      ),
    );
  }

  Widget _footerText(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: _footerStyle),
  );

  Widget _dot() => Text(' · ', style: _footerStyle);
}

/// Footer links: 14px in text-2 so they read on the dark background.
final TextStyle _footerStyle = AppText.caption.copyWith(
  fontSize: 14,
  color: AppColors.text2,
);

/// One benefit row: icon in an apricot-tint disc, label in body-lg.
class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.apricotTint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.apricot),
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(child: Text(text, style: AppText.bodyLg)),
        ],
      ),
    );
  }
}

/// Kit PlanOption. Selected: a 1.5px warm-opal ring around surface-1.
class _PlanOption extends StatelessWidget {
  const _PlanOption({
    required this.name,
    required this.price,
    required this.selected,
  });

  final String name;
  final String price;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: BorderRadius.circular(
          selected ? AppRadius.card - 1.5 : AppRadius.card,
        ),
        border: selected ? null : Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.headline),
                const SizedBox(height: 4),
                Text(
                  price,
                  style: AppText.bodyLg.copyWith(
                    color: AppColors.moon,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            const Icon(
              PhosphorIconsFill.checkCircle,
              size: 28,
              color: AppColors.opalPeach,
            ),
        ],
      ),
    );

    if (!selected) return inner;
    return Semantics(
      selected: true,
      child: Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          gradient: AppEffects.opal,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: inner,
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(label, style: _footerStyle),
      ),
    );
  }
}
