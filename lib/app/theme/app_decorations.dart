import 'package:material_ui/material_ui.dart';

import 'app_theme_extension.dart';
import 'tokens/app_colors.dart';
import 'tokens/app_gradients.dart';
import 'tokens/app_radius.dart';
import 'tokens/app_shadows.dart';

//  10. COMPONENT STYLE HELPERS
//     Reusable decoration & style factories backed strictly by design tokens.
// ─────────────────────────────────────────────────────────────────────────────

class AppDecorations {
  AppDecorations._();

  // ── Food Card (hero photo card with rounded corners) ─────────────────────
  static BoxDecoration foodCard(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: ext.cardColor,
      borderRadius: AppRadius.cardRadius,
      border: Border.all(color: ext.borderHairline, width: 0.5),
      boxShadow: isDark ? AppShadows.none : AppShadows.subtle,
    );
  }

  // ── Category Chip (selected) ──────────────────────────────────────────────
  static const BoxDecoration categoryChipSelected = BoxDecoration(
    color: AppColors.primary,
    borderRadius: AppRadius.pillRadius,
  );

  // ── Category Chip (unselected) ────────────────────────────────────────────
  static BoxDecoration categoryChipDefault(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return BoxDecoration(
      color: ext.surfaceAltColor,
      borderRadius: AppRadius.pillRadius,
    );
  }

  // ── Promo Banner ──────────────────────────────────────────────────────────
  static const BoxDecoration promoBanner = BoxDecoration(
    gradient: AppGradients.primaryGradient,
    borderRadius: AppRadius.cardRadius,
  );

  // ── Rating Badge ──────────────────────────────────────────────────────────
  static BoxDecoration ratingBadge(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: ext.cardColor.withValues(alpha: 0.92),
      borderRadius: AppRadius.chipRadius,
      boxShadow: isDark ? AppShadows.none : AppShadows.subtle,
    );
  }

  // ── Search Bar ────────────────────────────────────────────────────────────
  static BoxDecoration searchBar(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return BoxDecoration(
      color: ext.surfaceAltColor,
      borderRadius: AppRadius.inputRadius,
    );
  }

  // ── Bottom Nav Panel (theme-aware) ───────────────────────────────────────
  static BoxDecoration navPanel(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? AppColors.navBg : AppColors.navBgLight,
      boxShadow: isDark ? AppShadows.none : AppShadows.navBar,
      borderRadius: AppRadius.sheetRadius,
    );
  }

  // ── Quantity Stepper ──────────────────────────────────────────────────────
  static BoxDecoration quantityStepper(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return BoxDecoration(
      color: ext.tonalBg,
      borderRadius: AppRadius.pillRadius,
    );
  }

  // ── Subtle Tinted Surface ─────────────────────────────────────────────────
  static BoxDecoration glass(BuildContext context, {double opacity = 0.08}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark ? AppColors.white : AppColors.black;
    return BoxDecoration(
      color: tint.withValues(alpha: opacity),
      borderRadius: AppRadius.cardRadius,
      border: Border.all(
        color: AppThemeExtension.of(context).borderHairline,
        width: 0.5,
      ),
    );
  }

  static BoxDecoration probabilistic(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return BoxDecoration(
      color: ext.surfaceAltColor.withValues(alpha: 0.55),
      borderRadius: AppRadius.cardRadius,
      border: Border.all(color: AppColors.probabilisticBorder, width: 1),
    );
  }

  // ── Order Status Badge ────────────────────────────────────────────────────
  static BoxDecoration statusBadge(Color color) => BoxDecoration(
    color: color.withValues(alpha: 0.12),
    borderRadius: AppRadius.pillRadius,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
