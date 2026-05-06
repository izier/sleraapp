import 'package:flutter/material.dart';

//  2. TYPOGRAPHY (Apple HIG Inspired with Custom Fonts)
// ─────────────────────────────────────────────────────────────────────────────
//
// Primary: Plus Jakarta Sans - Modern, clean, highly readable
// Secondary: Inter - Excellent for UI elements and smaller text
// Both fonts complement Apple's design language while providing unique character

class AppTypography {
  AppTypography._();

  // ── Font Families ────────────────────────────────────────────────────────
  static const String primaryFont = 'Plus Jakarta Sans';
  static const String secondaryFont = 'Inter';

  // ── Display / Hero (iOS Large Title) ──────────────────────────────────────
  static const TextStyle heroTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.37,
    height: 1.2,
    fontFamily: primaryFont,
  );

  static const TextStyle heroTitleLight = heroTitle;

  // ── Section Headings (iOS Titles) ─────────────────────────────────────────
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.36,
    height: 1.2,
    fontFamily: primaryFont,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.35,
    height: 1.25,
    fontFamily: primaryFont,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.38,
    height: 1.3,
    fontFamily: primaryFont,
  );

  static const TextStyle h4 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
    height: 1.35,
    fontFamily: primaryFont,
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.41,
    height: 1.3,
    fontFamily: primaryFont,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.24,
    height: 1.35,
    fontFamily: primaryFont,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.08,
    height: 1.4,
    fontFamily: secondaryFont,
  );

  // ── Labels / UI ───────────────────────────────────────────────────────────
  static const TextStyle labelLarge = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
    fontFamily: secondaryFont,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.24,
    fontFamily: secondaryFont,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.08,
    fontFamily: secondaryFont,
  );

  // ── Button ────────────────────────────────────────────────────────────────
  static const TextStyle buttonLarge = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.41,
    fontFamily: secondaryFont,
  );

  static const TextStyle buttonMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.24,
    fontFamily: secondaryFont,
  );

  // ── Caption / Tag ─────────────────────────────────────────────────────────
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    fontFamily: secondaryFont,
  );

  static const TextStyle tag = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.06,
    fontFamily: secondaryFont,
  );
}
