import 'package:flutter/material.dart';

import '../config/app_colors.dart';

/// Unreel type scale (Branding/Unreel/tokens.css `--text-*`).
///
/// Bricolage Grotesque SemiBold (−0.02em) for titles and headings only;
/// Instrument Sans for everything else. Never below [micro] (12px).
class AppText {
  AppText._();

  static const String displayFamily = 'Bricolage Grotesque';
  static const String uiFamily = 'Instrument Sans';

  // ── Bricolage Grotesque SemiBold ────────────────────────────────────────
  /// Paywall and onboarding hero only. 40/44.
  static const TextStyle displayXl = TextStyle(
    fontFamily: displayFamily,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    color: AppColors.moon,
  );

  /// Screen titles (Unreel, Spells, Activity). 32/36.
  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.64,
    color: AppColors.moon,
  );

  /// Sheet and dialog titles, profile name, hero card title. 24/28.
  static const TextStyle title = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    height: 28 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.48,
    color: AppColors.moon,
  );

  /// Section headings, @handle in the profile bar. 20/24.
  static const TextStyle headline = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    height: 24 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: AppColors.moon,
  );

  /// Card titles over images (15px of the headline style).
  static const TextStyle cardTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.onVideo,
  );

  // ── Instrument Sans ─────────────────────────────────────────────────────
  /// The prompt field (typed text and placeholder). 17/24.
  static const TextStyle bodyLg = TextStyle(
    fontFamily: uiFamily,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w400,
    color: AppColors.moon,
  );

  /// Default copy: descriptions, bios, feed captions, dialog body. 16/22.
  static const TextStyle body = TextStyle(
    fontFamily: uiFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.moon,
  );

  /// Buttons, list-row titles, tab names in profile tabs. 15/20.
  static const TextStyle label = TextStyle(
    fontFamily: uiFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    color: AppColors.moon,
  );

  /// Label at 16px, used inside 54px block buttons.
  static const TextStyle buttonLabel = TextStyle(
    fontFamily: uiFamily,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.moon,
  );

  /// Meta rows, counts, timestamps, helper text under buttons. 13/18.
  static const TextStyle caption = TextStyle(
    fontFamily: uiFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: AppColors.text2,
  );

  /// Tab bar labels and tags. 12/16. Never smaller.
  static const TextStyle micro = TextStyle(
    fontFamily: uiFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: AppColors.text3,
  );

  /// Notification row copy (14/19).
  static const TextStyle row = TextStyle(
    fontFamily: uiFamily,
    fontSize: 14,
    height: 19 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.moon,
  );

  /// Feed action-rail counts: bold and shadowed so they read over video.
  static const TextStyle railCount = TextStyle(
    fontFamily: uiFamily,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    color: AppColors.onVideo,
    shadows: videoTextShadow,
  );

  /// Soft dark shadow for text and icons drawn over video.
  static const List<Shadow> videoTextShadow = [
    Shadow(color: Color(0x8C000000), blurRadius: 8, offset: Offset(0, 1)),
    Shadow(color: Color(0x40000000), blurRadius: 2, offset: Offset(0, 0.5)),
  ];
}
