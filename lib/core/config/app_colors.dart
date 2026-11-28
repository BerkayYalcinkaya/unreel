import 'package:flutter/material.dart';

/// Unreel "Lucid night" palette (Branding/Unreel/tokens.css).
///
/// Every screen sits on [night] and layers by tone: [surface1] → [surface2]
/// → [surface3]. [apricot] is the only brand accent; opal is reserved for a
/// reel being generated and for Unreel+.
class AppColors {
  AppColors._();

  // ── Kit tokens ──────────────────────────────────────────────────────────
  /// Page background for every screen.
  static const Color night = Color(0xFF13111C);

  /// Prompt field, in-flow cards, list rows, coin pill, empty tiles.
  static const Color surface1 = Color(0xFF1C1927);

  /// Chips, secondary buttons on night, bottom sheets and dialogs.
  static const Color surface2 = Color(0xFF252233);

  /// Controls inside sheets and dialogs, pressed rows, toasts.
  /// [text3] never sits on it; use [text2].
  static const Color surface3 = Color(0xFF302C40);

  /// Primary text and icons.
  static const Color moon = Color(0xFFF3EDE2);

  /// Secondary text: descriptions, meta rows, supporting copy.
  static const Color text2 = Color(0xFFB4ADC0);

  /// Hints, placeholders, timestamps, inactive tabs (night, surface-1/2 only).
  static const Color text3 = Color(0xFF958FA6);

  /// The one brand accent.
  static const Color apricot = Color(0xFFFFB088);

  /// Pressed state of any apricot fill.
  static const Color apricotPress = Color(0xFFF29A6E);

  /// Background of a selected chip / row; its text and icon are [apricot].
  static const Color apricotTint = Color(0x24FFB088); // 14%

  /// Text and icons on apricot fills. Never white on apricot.
  static const Color onApricot = Color(0xFF2A1608);

  /// Warm opal gradient stops (120deg rose → peach → cream).
  static const Color opalRose = Color(0xFFFFB3C7);
  static const Color opalPeach = Color(0xFFFFC9A3);
  static const Color opalCream = Color(0xFFFFF0B8);

  /// Text and icons on any opal fill.
  static const Color onOpal = night;

  static const Color success = Color(0xFF7FD8A6);
  static const Color warning = Color(0xFFF5C76B);
  static const Color danger = Color(0xFFFF6B66);

  /// Text on a [danger] fill.
  static const Color onDanger = Color(0xFF2B0A09);

  /// Hairlines: dividers, prompt field border, tab underline track.
  static const Color line = Color(0x14F3EDE2); // 8%

  /// Sheet handle, emphasized dividers, the divider inside a cost button.
  static const Color lineStrong = Color(0x29F3EDE2); // 16%

  /// Text and icons drawn directly over video, always above a scrim.
  static const Color onVideo = Color(0xFFFFFFFF);

  /// End color of the transparent → scrim gradient over video.
  static const Color scrim = Color(0x990A0914); // 60%

  /// End color behind titles on image cards.
  static const Color scrimStrong = Color(0xD10A0914); // 82%

  /// Backdrop behind bottom sheets and centered dialogs.
  static const Color dim = Color(0x9E08070C); // 62%

  // ── Third-party logos (share target buttons only) ───────────────────────
  /// WhatsApp brand green behind its logo.
  static const Color whatsappGreen = Color(0xFF25D366);

  /// TikTok brand black behind its logo.
  static const Color tiktokBlack = Color(0xFF000000);

  /// Instagram brand gradient behind its logo (bottom left to top right).
  static const List<Color> instagramGradient = [
    Color(0xFFFEDA75),
    Color(0xFFFA7E1E),
    Color(0xFFD62976),
    Color(0xFF962FBF),
    Color(0xFF4F5BD5),
  ];

  // ── Legacy names (kept so existing pages keep compiling) ────────────────
  static const Color primary = apricot;
  static const Color accent = apricot;
  static const Color secondary = text2;
  static const Color background = night;
  static const Color surface = surface1;
  static const Color surfaceHigh = surface2;
  static const Color textWhite = moon;

  /// Text on apricot / primary fills.
  static const Color textBlack = onApricot;
}
