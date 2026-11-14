import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

//  6. GRADIENTS
// ─────────────────────────────────────────────────────────────────────────────

class AppGradients {
  AppGradients._();

  // Hero card overlay — food image darkening
  static const LinearGradient heroOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.transparent, AppColors.overlayDark],
    stops: [0.35, 1.0],
  );

  // Hero overlay — top & bottom (for text on both edges)
  static const LinearGradient heroOverlayDouble = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.overlayMid, AppColors.transparent, AppColors.overlayDark],
    stops: [0.0, 0.4, 1.0],
  );

  // Primary brand gradient (CTA buttons, banners)
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [AppColors.primary, AppColors.primaryLight],
  );

  // Warm amber gradient (promo banners)
  static const LinearGradient amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.secondary, AppColors.secondaryLight],
  );

  // Light background shimmer
  static const LinearGradient shimmer = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColors.shimmerBase,
      AppColors.shimmerHighlight,
      AppColors.shimmerBase,
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // Dark background shimmer
  static const LinearGradient shimmerDark = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColors.surfaceDark,
      AppColors.surfaceAltDark,
      AppColors.surfaceDark,
    ],
    stops: [0.0, 0.5, 1.0],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
