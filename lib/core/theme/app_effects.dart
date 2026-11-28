import 'package:flutter/material.dart';

import '../config/app_colors.dart';

/// Gradients, glows and scrims from the kit. Flat everywhere else: surfaces
/// separate by tone, never by shadow.
class AppEffects {
  AppEffects._();

  /// Warm opal, 120deg rose → peach → cream. Only for a reel being generated
  /// and for Unreel+.
  static const LinearGradient opal = LinearGradient(
    begin: Alignment(-0.87, -0.5),
    end: Alignment(0.87, 0.5),
    colors: [AppColors.opalRose, AppColors.opalPeach, AppColors.opalCream],
    stops: [0, 0.55, 1],
  );

  /// Soft opal radial light used at the top of the paywall.
  static RadialGradient opalLight({double opacity = 0.32}) => RadialGradient(
    center: const Alignment(0, -1.1),
    radius: 1.1,
    colors: [
      AppColors.opalPeach.withValues(alpha: opacity),
      AppColors.opalRose.withValues(alpha: opacity * 0.45),
      AppColors.night.withValues(alpha: 0),
    ],
    stops: const [0, 0.45, 1],
  );

  /// Warm glow under the primary apricot button and the center tab pill.
  static const List<BoxShadow> glowApricot = [
    BoxShadow(
      color: Color(0x61FFB088), // 38%
      blurRadius: 28,
      offset: Offset(0, 8),
    ),
  ];

  /// Glow under the opal paywall button and the paywall app icon.
  static const List<BoxShadow> glowOpal = [
    BoxShadow(
      color: Color(0x59FFC9A3), // 35%
      blurRadius: 28,
      offset: Offset(0, 8),
    ),
  ];

  /// Toasts only.
  static const List<BoxShadow> lift = [
    BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 12)),
  ];

  /// Transparent → scrim, top down (chrome over video, 160px).
  static const LinearGradient scrimTop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.scrim, Color(0x000A0914)],
  );

  /// Transparent → scrim-strong, bottom up (caption over video, 430px).
  static const LinearGradient scrimBottom = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [AppColors.scrimStrong, Color(0x000A0914)],
  );

  /// Transparent → scrim-strong behind titles on image cards.
  static const LinearGradient cardScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x000A0914), AppColors.scrimStrong],
    stops: [0.45, 1],
  );

  /// Right-edge transparent → scrim behind the feed action rail.
  static const LinearGradient railScrim = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0x000A0914), Color(0x590A0914)],
  );

  /// Soft dark shadow for icons drawn over video.
  static const List<Shadow> videoIconShadow = [
    Shadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 1)),
  ];
}
