import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_effects.dart';

/// Brand asset paths (copied from Branding/Unreel/assets/Logos).
class BrandAssets {
  BrandAssets._();

  static const String wordmark = 'assets/brand/unreel-wordmark.svg';
  static const String wordmarkInk = 'assets/brand/unreel-wordmark-ink.svg';
  static const String mark = 'assets/brand/unreel-mark.svg';
  static const String markInk = 'assets/brand/unreel-mark-ink.svg';
  static const String appIcon = 'assets/brand/unreel-app-icon.svg';
  static const String appIconNight = 'assets/brand/unreel-app-icon-night.svg';
}

/// The Unreel wordmark: the striped U followed by "nreel".
///
/// [size] is the wordmark height (feed: 24, minimum 16). Use [ink] on light
/// grounds (opal, cream, light photos). Never recolor it.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 24, this.ink = false});

  final double size;
  final bool ink;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Unreel',
      image: true,
      child: SvgPicture.asset(
        ink ? BrandAssets.wordmarkInk : BrandAssets.wordmark,
        height: size < 16 ? 16 : size,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// The striped U alone. Opal bands for dark grounds; [ink] for opal or light
/// grounds (system notification disc, Unreeling card). Minimum 20px.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 24, this.ink = false});

  /// Mark height.
  final double size;
  final bool ink;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      ink ? BrandAssets.markInk : BrandAssets.mark,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// The primary app icon (opal ground, ink bands), optionally with glow-opal.
class AppIconImage extends StatelessWidget {
  const AppIconImage({super.key, this.size = 96, this.glow = false});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset(
      BrandAssets.appIcon,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    if (!glow) return icon;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.225),
        boxShadow: AppEffects.glowOpal,
      ),
      child: icon,
    );
  }
}

/// System avatar for reel-ready notifications: an opal disc with the ink
/// mark.
class SystemAvatar extends StatelessWidget {
  const SystemAvatar({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppEffects.opal,
      ),
      child: AppMark(size: size * 0.46, ink: true),
    );
  }
}
