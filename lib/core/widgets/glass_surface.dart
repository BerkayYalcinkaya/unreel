import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';


/// Liquid glass, used ONLY for the tab bar and the feed action rail
/// (explicit product-owner request that overrides the kit's "no glass, no
/// blur" rule for those two places). Everything else stays flat.
class GlassTokens {
  GlassTokens._();

  /// Tab bar blur.
  static const double tabBarSigma = 26;

  /// Feed action rail blur.
  static const double railSigma = 18;

  /// Night tint behind the tab bar (top → bottom).
  static const Color tabBarTintTop = Color(0x8C13111C); // 55%
  static const Color tabBarTintBottom = Color(0xB313111C); // 70%

  /// Night tint behind the rail.
  static const Color railTint = Color(0x5213111C); // 32%

  /// Specular highlight at the top of the glass.
  static const Color specular = Color(0x24FFFFFF); // 14%

  /// Hairline light border.
  static const Color border = Color(0x2EF3EDE2); // 18%

  /// Brighter top edge of the border.
  static const Color edgeHighlight = Color(0x59FFFFFF); // 35%
}

/// A frosted-glass panel: real backdrop blur, a translucent night tint, a
/// soft specular top highlight and a hairline light border.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    required this.borderRadius,
    this.sigma = GlassTokens.tabBarSigma,
    this.tintTop = GlassTokens.tabBarTintTop,
    this.tintBottom = GlassTokens.tabBarTintBottom,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double sigma;
  final Color tintTop;
  final Color tintBottom;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tintTop, tintBottom],
            ),
          ),
          child: CustomPaint(
            foregroundPainter: _GlassSheenPainter(borderRadius: borderRadius),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Specular top sheen plus a hairline border that is brighter at the top.
class _GlassSheenPainter extends CustomPainter {
  _GlassSheenPainter({required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    // Inner specular gradient over the top half.
    canvas.save();
    canvas.clipRRect(rrect);
    final sheen = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [GlassTokens.specular, Color(0x00FFFFFF)],
        stops: [0, 0.55],
      ).createShader(rect);
    canvas.drawRect(rect, sheen);
    canvas.restore();

    // Hairline border, brighter along the top edge.
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [GlassTokens.edgeHighlight, GlassTokens.border],
        stops: [0, 0.4],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.5), border);
  }

  @override
  bool shouldRepaint(covariant _GlassSheenPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}

/// The frosted capsule behind the feed action rail.
class GlassRailCapsule extends StatelessWidget {
  const GlassRailCapsule({super.key, required this.child, this.width = 64});

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(width / 2),
        sigma: GlassTokens.railSigma,
        tintTop: GlassTokens.railTint,
        tintBottom: GlassTokens.railTint,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: child,
      ),
    );
  }
}
