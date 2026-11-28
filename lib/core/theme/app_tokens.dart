import 'package:flutter/animation.dart';

/// 4px spacing grid (Branding/Unreel/tokens.css `--space-*`).
class AppSpace {
  AppSpace._();

  /// Icon to label inside chips, tight meta gaps.
  static const double s1 = 4;

  /// Gap between chips and pills; between buttons in a row.
  static const double s2 = 8;

  /// Gap between cards in a row or grid; avatar to text.
  static const double s3 = 12;

  /// Card and field padding.
  static const double s4 = 16;

  /// Screen edge padding on every screen. Sheet side padding.
  static const double s5 = 20;

  /// Dialog padding; space above a sheet's actions.
  static const double s6 = 24;

  /// Between sections on a screen.
  static const double s8 = 32;

  /// Large breaks: paywall hero to benefits.
  static const double s10 = 40;

  /// Top of empty states.
  static const double s12 = 48;

  /// Screen edge.
  static const double edge = s5;
}

/// Corner radii (`--radius-*`).
class AppRadius {
  AppRadius._();

  /// Small thumbnails in notification rows.
  static const double sm = 8;

  /// Image tiles in rows and the style picker; spell row cards.
  static const double thumb = 12;

  /// List rows and small inputs.
  static const double field = 14;

  /// Cards, prompt field, hero spell card, plan options, toasts.
  static const double card = 16;

  /// Top corners of bottom sheets; all corners of centered dialogs.
  static const double sheet = 24;

  /// Buttons, chips, coin balance, Unreel+ badge, tab pill, tags.
  static const double pill = 999;
}

/// Component sizes (`--size-*`).
class AppSize {
  AppSize._();

  static const double button = 54;
  static const double buttonCompact = 42;
  static const double dialogButton = 48;
  static const double chip = 36;
  static const double chipAccent = 38;
  static const double tag = 26;
  static const double coin = 34;
  static const double tabPillW = 58;
  static const double tabPillH = 38;
  static const double tabbar = 84;
  static const double icon = 24;
  static const double iconTab = 25;
  static const double iconRail = 32;
  static const double iconChip = 17;
  static const double iconButton = 20;
  static const double avatarProfile = 80;
  static const double avatarRail = 46;
  static const double avatarRow = 44;
  static const double touch = 44;
  static const double promptField = 196;
  static const double promptFieldCompact = 150;
}

/// Motion durations (`--dur-*`).
class AppDuration {
  AppDuration._();

  /// Tap feedback, like, toggles.
  static const Duration micro = Duration(milliseconds: 160);

  /// Screen and tab transitions, sheet open.
  static const Duration base = Duration(milliseconds: 320);

  /// Cards and toasts floating in (fade plus 8px rise).
  static const Duration float = Duration(milliseconds: 480);

  /// Ambient loop: the Unreeling mark drifting 4px up and down.
  static const Duration drift = Duration(milliseconds: 3000);

  /// How long a toast stays.
  static const Duration toast = Duration(seconds: 4);
}

/// Motion curves (`--ease-*`). Nothing snaps or bounces.
class AppCurves {
  AppCurves._();

  /// Every enter and transition: a soft, floating settle.
  static const Curve float = Cubic(0.22, 1, 0.36, 1);

  /// Ambient loops (Unreeling drift, shimmer).
  static const Curve drift = Cubic(0.45, 0, 0.55, 1);

  /// Elements leaving: sheets closing, toasts fading out.
  static const Curve exit = Cubic(0.4, 0, 1, 1);

  /// Enter rise distance for floating elements.
  static const double riseOffset = 8;

  /// Press scale for taps and likes.
  static const double pressScale = 0.96;
}
