import 'package:material_ui/material_ui.dart';

//  1. COLOR PALETTE
// ─────────────────────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  /// Completely transparent color for uncolored surfaces/borders.
  static const Color transparent = Color(0x00000000);

  /// Pure white & black primitives for scrims/overlays/surfaces.
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // ── Primary Brand (Slera Vermilion) ───────────────────────────────────────
  static const Color primary = Color(0xFFFF383C);
  static const Color primaryLight = Color(0xFFFF6B6E);
  static const Color primaryLighter = Color(0xFFFFD9DA);
  static const Color primaryDark = Color(0xFFD61E24);
  static const Color primaryDarker = Color(0xFF9E0B10);
  static const Color primarySurface = Color(0xFFFFF1F1); // Light tonal surface
  static const Color primarySurfaceDark = Color(0xFF311417); // Dark tonal surface
  static const Color primaryText = Color(0xFFC81E24); // >= 4.5:1 on white/chalk
  static const Color primaryTextDark = Color(0xFFFF7A7D); // >= 4.5:1 on charcoal

  // ── Secondary Accent (Culinary Amber — ratings, highlights) ────────────────
  static const Color secondary = Color(0xFFEA7B00);
  static const Color secondaryLight = Color(0xFFFFB347);
  static const Color secondaryDark = Color(0xFFB85D00);

  // ── Neutrals — Light Mode (Warm Editorial Chalk) ──────────────────────────
  static const Color bgLight = Color(0xFFFAF8F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF2F0EC);
  static const Color surfaceElevatedLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0xFFE6E3DD);
  static const Color borderLight = Color(0x1F1A1816); // Subtle 12% warm ink hairline
  static const Color outlineVariantLight = Color(0xFFD8D4CD);
  static const Color shimmerBase = Color(0xFFECEAE5);
  static const Color shimmerHighlight = Color(0xFFFAF8F5);

  // ── Neutrals — Dark Mode (Refined Obsidian) ───────────────────────────────
  static const Color bgDark = Color(0xFF111113); // Avoids OLED smearing
  static const Color surfaceDark = Color(0xFF1B1B1E);
  static const Color surfaceAltDark = Color(0xFF242428);
  static const Color surfaceElevatedDark = Color(0xFF28282D);
  static const Color cardDark = Color(0xFF1B1B1E);
  static const Color dividerDark = Color(0xFF2C2C30);
  static const Color borderDark = Color(0x2EFFFFFF); // Subtle 18% white hairline
  static const Color outlineVariantDark = Color(0xFF3A3A40);

  // ── Text — Light Mode (WCAG AA tuned) ─────────────────────────────────────
  static const Color textPrimary = Color(0xFF1A1918);
  static const Color textSecondary = Color(0xFF5C5955);
  static const Color textTertiary = Color(0xFF787571);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ── Text — Dark Mode (WCAG AA tuned) ──────────────────────────────────────
  static const Color textPrimaryDark = Color(0xFFF5F4F2);
  static const Color textSecondaryDark = Color(0xFFB5B5BC);
  static const Color textTertiaryDark = Color(0xFF8E8E95);

  // ── Tonal & Control Surfaces ──────────────────────────────────────────────
  static const Color tonalBorderLight = Color(0x26FF383C);
  static const Color tonalBorderDark = Color(0x40FF6B6E);
  static const Color disabledBgLight = Color(0xFFE9E7E2);
  static const Color disabledBgDark = Color(0xFF2A2A2E);
  static const Color disabledTextLight = Color(0xFF8A8782);
  static const Color disabledTextDark = Color(0xFF6B6B72);
  static const Color dragHandleLight = Color(0xFFD0CEC9);
  static const Color dragHandleDark = Color(0xFF44444A);
  static const Color tooltipBgLight = Color(0xFF262523);
  static const Color tooltipBgDark = Color(0xFF323236);
  static const Color switchThumbInactiveLight = Color(0xFF787571);
  static const Color switchThumbInactiveDark = Color(0xFFA0A0A8);
  static const Color switchTrackInactiveLight = Color(0xFFE6E3DD);
  static const Color switchTrackInactiveDark = Color(0xFF323236);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF1F9D57);
  static const Color successSurface = Color(0xFFEAF7F0);
  static const Color successSurfaceDark = Color(0xFF132A1C);
  static const Color successText = Color(0xFF146C3B);
  static const Color successTextDark = Color(0xFF52D98A);

  static const Color warning = Color(0xFFE09200);
  static const Color warningSurface = Color(0xFFFFF6E5);
  static const Color warningSurfaceDark = Color(0xFF2D220D);
  static const Color warningText = Color(0xFF9A5800);
  static const Color warningTextDark = Color(0xFFFFC44D);

  static const Color error = Color(0xFFC8232C);
  static const Color errorDark = Color(0xFFFF6B70); // WCAG AA on dark surfaces
  static const Color errorSurface = Color(0xFFFFF0F1);
  static const Color errorSurfaceDark = Color(0xFF2E1416);
  static const Color errorText = Color(0xFFA81B23);
  static const Color errorTextDark = Color(0xFFFF8589);

  static const Color info = Color(0xFF2563EB);
  static const Color infoSurface = Color(0xFFEFF5FF);
  static const Color infoSurfaceDark = Color(0xFF10243E);
  static const Color infoText = Color(0xFF1D4ED8);
  static const Color infoTextDark = Color(0xFF7AB2FF);

  // ── Rating Star ───────────────────────────────────────────────────────────
  static const Color star = Color(0xFFF5A623);

  // ── Overlay / Gradient / Scrim ───────────────────────────────────────────
  static const Color overlayDark = Color(0xCC000000); // 80% black
  static const Color overlayMid = Color(0x80000000); // 50% black
  static const Color overlayLight = Color(0x33000000); // 20% black
  static const Color overlaySubtleWhite = Color(0x1FFFFFFF); // 12% white
  static const Color overlayMidWhite = Color(0x3DFFFFFF); // 24% white
  static const Color scrim = Color(0xFF000000);
  static const Color cardShadowDark = Color(0x33000000);
  static const Color floatingShadowDark = Color(0x52000000);
  static const Color cardShadowLight = Color(0x12000000);
  static const Color ctaShadow = Color(0x38FF383C);
  static const Color inputFocusShadow = Color(0x2EFF383C);

  // ── Bottom Nav ────────────────────────────────────────────────────────────
  static const Color navBg = Color(0xFF1B1B1E); // dark mode
  static const Color navBgLight = Color(0xFFFFFFFF); // light mode
  static const Color navActive = Color(0xFFFF383C);
  static const Color navInactive = Color(0xFF787571);
  static const Color navInactiveDark = Color(0xFF8E8E95);

  // ── AI & Probabilistic ────────────────────────────────────────────────────
  static const Color aiProcessing = Color(0xFF8E8E93);
  static const Color aiMagic = Color(0xFF5856D6);
  static const Color aiSurface = Color(0xFFF0EFFF);
  static const Color aiSurfaceDark = Color(0xFF212040);
  static const Color aiText = Color(0xFF4745B5); // >= 4.5:1 on white/aiSurface
  static const Color aiTextDark = Color(0xFFA8A6FF); // >= 4.5:1 on obsidian
  static const Color aiGlass = Color(0x1AFFFFFF);
  static const Color probabilisticBorder = Color(0x4D8E8E93);

  // ── Nutri-Score & Food Standards ──────────────────────────────────────────
  static const Color nutriScoreA = Color(0xFF038141);
  static const Color nutriScoreB = Color(0xFF85BB2F);
  static const Color nutriScoreC = Color(0xFFFECB02);
  static const Color nutriScoreD = Color(0xFFEE8100);
  static const Color nutriScoreE = Color(0xFFE63E11);

  // ── Brand Integrations & Subscription Tiers ───────────────────────────────
  static const Color brandWhatsApp = Color(0xFF25D366);
  static const Color brandTelegram = Color(0xFF0088CC);
  static const Color brandTwitter = Color(0xFF1D9BF0);
  static const Color tierPlus = Color(0xFF1D9BF0);
  static const Color tierPro = Color(0xFFF5A623);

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
