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
  static const Color primarySurfaceDark = Color(0x29FF383C); // Dark tonal surface
  static const Color primaryText = Color(0xFFC81E24); // >= 4.5:1 on white/chalk
  static const Color primaryTextDark = Color(0xFFFF8E91); // >= 4.5:1 on zinc-950 & dark tonal chips

  // ── Secondary Accent (Culinary Amber — ratings, highlights) ────────────────
  static const Color secondary = Color(0xFFEA7B00);
  static const Color secondaryLight = Color(0xFFFFB347);
  static const Color secondaryDark = Color(0xFFB85D00);

  // ── Neutrals — Light Mode (Liquid Native v3.0) ────────────────────────────
  static const Color bgLight = Color(0xFFFFFFFF);
  static const Color bgGroupedLight = Color(0xFFF5F5F7);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFEFEFF2);
  static const Color surfaceElevatedLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0x1409090B);
  static const Color borderLight = Color(0x1409090B);
  static const Color glassLight = Color(0x99FFFFFF); // 0.60 frosted glass
  static const Color glassBorderLight = Color(0x2409090B); // 14% crisp edge
  static const Color glassSpecularLight = Color(0xB8FFFFFF); // 0.72 top rim
  static const Color ambientGlowLight = Color(0x0AFF383C); // 4% brand halo
  static const Color ambientTintLight = Color(0x0809090B); // 3% neutral tint
  static const Color outlineVariantLight = Color(0xFFD4D4D8);
  static const Color shimmerBase = Color(0xFFEFEFF2);
  static const Color shimmerHighlight = Color(0xFFFFFFFF);

  // ── Neutrals — Dark Mode (Liquid Native v3.0) ─────────────────────────────
  static const Color bgDark = Color(0xFF09090B);
  static const Color bgGroupedDark = Color(0xFF121215);
  static const Color surfaceDark = Color(0xFF18181B);
  static const Color surfaceAltDark = Color(0xFF222226);
  static const Color surfaceElevatedDark = Color(0xFF27272C);
  static const Color cardDark = Color(0xFF18181B);
  static const Color dividerDark = Color(0x1AFFFFFF);
  static const Color borderDark = Color(0x1AFFFFFF);
  static const Color glassDark = Color(0x9E18181B); // 0.62 frosted glass
  static const Color glassBorderDark = Color(0x2EFFFFFF); // 18% specular edge
  static const Color glassSpecularDark = Color(0x29FFFFFF); // 0.16 top rim
  static const Color ambientGlowDark = Color(0x14FF383C); // 8% brand halo
  static const Color ambientTintDark = Color(0x0FFFFFFF); // 6% neutral tint
  static const Color outlineVariantDark = Color(0xFF27272A);

  // ── Text — Light Mode (WCAG AA tuned) ─────────────────────────────────────
  static const Color textPrimary = Color(0xFF09090B);
  static const Color textSecondary = Color(0xFF52525B);
  static const Color textTertiary = Color(0xFF5E5E66);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // ── Text — Dark Mode (WCAG AA tuned) ──────────────────────────────────────
  static const Color textPrimaryDark = Color(0xFFFAFAFA);
  static const Color textSecondaryDark = Color(0xFFA1A1AA);
  static const Color textTertiaryDark = Color(0xFF9898A0);

  // ── Tonal & Control Surfaces ──────────────────────────────────────────────
  static const Color tonalBorderLight = Color(0x26FF383C);
  static const Color tonalBorderDark = Color(0x40FF6B6E);
  static const Color disabledBgLight = Color(0xFFF4F4F5);
  static const Color disabledBgDark = Color(0xFF27272A);
  static const Color disabledTextLight = Color(0xFFA1A1AA);
  static const Color disabledTextDark = Color(0xFF71717A);
  static const Color dragHandleLight = Color(0xFFD4D4D8);
  static const Color dragHandleDark = Color(0xFF3F3F46);
  static const Color tooltipBgLight = Color(0xFF18181B);
  static const Color tooltipBgDark = Color(0xFF27272A);
  static const Color switchThumbInactiveLight = Color(0xFF71717A);
  static const Color switchThumbInactiveDark = Color(0xFFA1A1AA);
  static const Color switchTrackInactiveLight = Color(0xFFE4E4E7);
  static const Color switchTrackInactiveDark = Color(0xFF27272A);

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
  static const Color navBg = Color(0xE018181B); // dark frosted chrome (0.88)
  static const Color navBgLight = Color(0xE0FFFFFF); // light frosted chrome (0.88)
  static const Color navActive = Color(0xFFFF383C);
  static const Color navInactive = Color(0xFF5E5E66);
  static const Color navInactiveDark = Color(0xFFA1A1AA);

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
