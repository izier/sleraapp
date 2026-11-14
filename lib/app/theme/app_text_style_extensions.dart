import 'package:material_ui/material_ui.dart';

import 'tokens/app_colors.dart';

//  11. TEXT STYLE EXTENSIONS
//      Convenient color overrides for dark surfaces / overlays
// ─────────────────────────────────────────────────────────────────────────────

extension AppTextStyleX on TextStyle {
  TextStyle get onDark => copyWith(color: AppColors.textOnDark);
  TextStyle get onPrimary => copyWith(color: AppColors.textOnPrimary);
  TextStyle get muted => copyWith(color: AppColors.textSecondary);
  TextStyle get red => copyWith(color: AppColors.primaryText);
  TextStyle get amber => copyWith(color: AppColors.warningText);
  TextStyle get success => copyWith(color: AppColors.successText);
}

// ─────────────────────────────────────────────────────────────────────────────
