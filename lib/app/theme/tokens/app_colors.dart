import 'package:flutter/material.dart';

//  1. COLOR PALETTE
// ─────────────────────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  /// Completely transparent color for uncolored surfaces/borders.
  static const Color transparent = Color(0x00000000);

  // ── Primary Brand (Logo Red) ──────────────────────────────────────────────
  static const Color primary = Color(0xFFFF383C);
  static const Color primaryLight = Color(0xFFFF6B6E);
  static const Color primaryLighter = Color(0xFFFFD6D7);
  static const Color primaryDark = Color(0xFFCC1E22);
  static const Color primaryDarker = Color(0xFF99060A);
  static const Color primarySurface = Color(0xFFFFF0F0); // card tint bg

  // ── Secondary Accent (Warm Amber — ratings, badges) ───────────────────────
  static const Color secondary = Color(0xFFFF8C00);
  static const Color secondaryLight = Color(0xFFFFB84D);
  static const Color secondaryDark = Color(0xFFCC7000);

  // ── Neutrals — Light Mode ─────────────────────────────────────────────────
  static const Color bgLight = Color(0xFFF2F2F7); // systemGroupedBackground
  static const Color surfaceLight = Color(0xFFFFFFFF); // systemBackground
  static const Color surfaceAlt = Color(0xFFE5E5EA); // systemGray6
  static const Color cardLight = Color(
    0xFFFFFFFF,
  ); // secondarySystemGroupedBackground
  static const Color dividerLight = Color(0xFFC6C6C8); // separator
  static const Color shimmerBase = Color(0xFFE5E5EA);
  static const Color shimmerHighlight = Color(0xFFF2F2F7);

  // ── Neutrals — Dark Mode ──────────────────────────────────────────────────
  static const Color bgDark = Color(0xFF000000); // systemBackground (dark)
  static const Color surfaceDark = Color(
    0xFF1C1C1E,
  ); // secondarySystemBackground
  static const Color surfaceAltDark = Color(
    0xFF2C2C2E,
  ); // tertiarySystemBackground
  static const Color cardDark = Color(0xFF1C1C1E);
  static const Color dividerDark = Color(0xFF38383A); // separator (dark)

  // ── Text — Light Mode ─────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF000000); // label
  static const Color textSecondary = Color(
    0xFF3C3C43,
  ); // secondaryLabel (approx)
  static const Color textTertiary = Color(
    0xFF3C3C43,
  ); // placeholderText is 30% black approx
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ── Text — Dark Mode ──────────────────────────────────────────────────────
  static const Color textPrimaryDark = Color(0xFFFFFFFF); // label
  static const Color textSecondaryDark = Color(
    0xFFEBEBF5,
  ); // secondaryLabel (approx)
  static const Color textTertiaryDark = Color(0xFFEBEBF5); // tertiaryLabel

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF2DB66B);
  static const Color successSurface = Color(0xFFEAF7F0);
  static const Color successSurfaceDark = Color(0xFF132A1C);
  static const Color warning = Color(0xFFFFB800);
  static const Color warningSurface = Color(0xFFFFF8E6);
  static const Color warningSurfaceDark = Color(0xFF2C2410);
  static const Color error = Color(0xFFFF383C); // same as primary
  static const Color errorSurface = Color(0xFFFFF0F0);
  static const Color errorSurfaceDark = Color(0xFF2D1415);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoSurface = Color(0xFFEFF6FF);
  static const Color infoSurfaceDark = Color(0xFF102A45);

  // ── Rating Star ───────────────────────────────────────────────────────────
  static const Color star = Color(0xFFFFB800);

  // ── Overlay / Gradient / Scrim ───────────────────────────────────────────
  static const Color overlayDark = Color(0xCC000000); // 80% black
  static const Color overlayMid = Color(0x80000000); // 50% black
  static const Color overlayLight = Color(0x33000000); // 20% black
  static const Color scrim = Color(0xFF000000);
  static const Color cardShadowDark = Color(0x33000000);
  static const Color cardShadowLight = Color(0x1F000000);
  static const Color borderDark = Color(0x61FFFFFF); // 38% white border

  // ── Bottom Nav ────────────────────────────────────────────────────────────
  static const Color navBg = Color(0xFF1A1A1A); // dark mode
  static const Color navBgLight = Color(0xFFFFFFFF); // light mode
  static const Color navActive = Color(0xFFFF383C);
  static const Color navInactive = Color(0xFF6B6460);

  // ── AI & Probabilistic (New for Slera 2026 UX) ──────────────────────────
  static const Color aiProcessing = Color(0xFF8E8E93);
  static const Color aiMagic = Color(0xFF5856D6); // iOS Purple for "Magic"
  static const Color aiGlass = Color(0x1AFFFFFF);
  static const Color probabilisticBorder = Color(
    0x4D8E8E93,
  ); // Dashed/faded look

  // ── Nutri-Score & Food Standards ──────────────────────────────────────────
  static const Color nutriScoreA = Color(0xFF038141); // Dark Green
  static const Color nutriScoreB = Color(0xFF85BB2F); // Light Green
  static const Color nutriScoreC = Color(0xFFFECB02); // Yellow
  static const Color nutriScoreD = Color(0xFFEE8100); // Orange
  static const Color nutriScoreE = Color(0xFFE63E11); // Red

  // ── Brand Integrations & Subscription Tiers ───────────────────────────────
  static const Color brandWhatsApp = Color(0xFF25D366);
  static const Color brandTelegram = Color(0xFF0088CC);
  static const Color brandTwitter = Color(0xFF1D9BF0);
  static const Color tierPlus = Color(0xFF1D9BF0);
  static const Color tierPro = Color(0xFFFFB300);

  // ── Image Markup & Media Editor Tools ─────────────────────────────────────
  static const Color drawingTerracotta = Color(0xFFE05A47);
  static const Color drawingRed = Color(0xFFFF3B30);
  static const Color drawingOrange = Color(0xFFFF9500);
  static const Color drawingYellow = Color(0xFFFFCC00);
  static const Color drawingGreen = Color(0xFF34C759);
  static const Color drawingBlue = Color(0xFF007AFF);
  static const Color drawingPurple = Color(0xFF5856D6);
  static const Color drawingPink = Color(0xFFFF2D55);
  static const Color editorBarBg = Color(0xFF141414);
}

// ─────────────────────────────────────────────────────────────────────────────
