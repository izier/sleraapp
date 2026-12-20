import 'package:material_ui/material_ui.dart';

import 'tokens/app_colors.dart';

//  12. THEME EXTENSION — Custom tokens via ThemeExtension
// ─────────────────────────────────────────────────────────────────────────────

@immutable
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  const AppThemeExtension({
    required this.bgColor,
    required this.cardColor,
    required this.surfaceAltColor,
    required this.surfaceElevatedColor,
    required this.borderHairline,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primaryText,
    required this.tonalBg,
    required this.tonalBorder,
    required this.starColor,
    required this.priceColor,
    required this.tagBg,
    required this.tagText,
    required this.deliveryBadgeBg,
    required this.deliveryBadgeText,
    required this.successBg,
    required this.successText,
    required this.warningBg,
    required this.warningText,
    required this.errorBg,
    required this.errorText,
    required this.infoBg,
    required this.infoText,
    required this.aiBg,
    required this.aiText,
    this.bgGrouped = AppColors.bgGroupedLight,
    this.glassBg = AppColors.glassLight,
    this.glassBorder = AppColors.glassBorderLight,
    this.glassSpecular = AppColors.glassSpecularLight,
  });

  final Color bgColor;
  final Color cardColor;
  final Color surfaceAltColor;
  final Color surfaceElevatedColor;
  final Color borderHairline;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primaryText;
  final Color tonalBg;
  final Color tonalBorder;
  final Color starColor;
  final Color priceColor;
  final Color tagBg;
  final Color tagText;
  final Color deliveryBadgeBg;
  final Color deliveryBadgeText;
  final Color successBg;
  final Color successText;
  final Color warningBg;
  final Color warningText;
  final Color errorBg;
  final Color errorText;
  final Color infoBg;
  final Color infoText;
  final Color aiBg;
  final Color aiText;
  final Color bgGrouped;
  final Color glassBg;
  final Color glassBorder;
  final Color glassSpecular;

  /// Resolves [AppThemeExtension] safely from [context], falling back to the
  /// matching brightness preset if a standalone test widget didn't attach one.
  static AppThemeExtension of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppThemeExtension>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  static const light = AppThemeExtension(
    bgColor: AppColors.bgLight,
    cardColor: AppColors.cardLight,
    surfaceAltColor: AppColors.surfaceAlt,
    surfaceElevatedColor: AppColors.surfaceElevatedLight,
    borderHairline: AppColors.borderLight,
    dividerColor: AppColors.dividerLight,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    primaryText: AppColors.primaryText,
    tonalBg: AppColors.primarySurface,
    tonalBorder: AppColors.tonalBorderLight,
    starColor: AppColors.star,
    priceColor: AppColors.primaryText,
    tagBg: AppColors.surfaceAlt,
    tagText: AppColors.textSecondary,
    deliveryBadgeBg: AppColors.successSurface,
    deliveryBadgeText: AppColors.successText,
    successBg: AppColors.successSurface,
    successText: AppColors.successText,
    warningBg: AppColors.warningSurface,
    warningText: AppColors.warningText,
    errorBg: AppColors.errorSurface,
    errorText: AppColors.errorText,
    infoBg: AppColors.infoSurface,
    infoText: AppColors.infoText,
    aiBg: AppColors.aiSurface,
    aiText: AppColors.aiText,
  );

  static const dark = AppThemeExtension(
    bgColor: AppColors.bgDark,
    cardColor: AppColors.cardDark,
    surfaceAltColor: AppColors.surfaceAltDark,
    surfaceElevatedColor: AppColors.surfaceElevatedDark,
    borderHairline: AppColors.borderDark,
    dividerColor: AppColors.dividerDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textTertiary: AppColors.textTertiaryDark,
    primaryText: AppColors.primaryTextDark,
    tonalBg: AppColors.primarySurfaceDark,
    tonalBorder: AppColors.tonalBorderDark,
    starColor: AppColors.star,
    priceColor: AppColors.primaryTextDark,
    tagBg: AppColors.surfaceAltDark,
    tagText: AppColors.textSecondaryDark,
    deliveryBadgeBg: AppColors.successSurfaceDark,
    deliveryBadgeText: AppColors.successTextDark,
    successBg: AppColors.successSurfaceDark,
    successText: AppColors.successTextDark,
    warningBg: AppColors.warningSurfaceDark,
    warningText: AppColors.warningTextDark,
    errorBg: AppColors.errorSurfaceDark,
    errorText: AppColors.errorTextDark,
    infoBg: AppColors.infoSurfaceDark,
    infoText: AppColors.infoTextDark,
    aiBg: AppColors.aiSurfaceDark,
    aiText: AppColors.aiTextDark,
    bgGrouped: AppColors.bgGroupedDark,
    glassBg: AppColors.glassDark,
    glassBorder: AppColors.glassBorderDark,
    glassSpecular: AppColors.glassSpecularDark,
  );

  @override
  AppThemeExtension copyWith({
    Color? bgColor,
    Color? cardColor,
    Color? surfaceAltColor,
    Color? surfaceElevatedColor,
    Color? borderHairline,
    Color? dividerColor,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primaryText,
    Color? tonalBg,
    Color? tonalBorder,
    Color? starColor,
    Color? priceColor,
    Color? tagBg,
    Color? tagText,
    Color? deliveryBadgeBg,
    Color? deliveryBadgeText,
    Color? successBg,
    Color? successText,
    Color? warningBg,
    Color? warningText,
    Color? errorBg,
    Color? errorText,
    Color? infoBg,
    Color? infoText,
    Color? aiBg,
    Color? aiText,
    Color? bgGrouped,
    Color? glassBg,
    Color? glassBorder,
    Color? glassSpecular,
  }) {
    return AppThemeExtension(
      bgColor: bgColor ?? this.bgColor,
      cardColor: cardColor ?? this.cardColor,
      surfaceAltColor: surfaceAltColor ?? this.surfaceAltColor,
      surfaceElevatedColor: surfaceElevatedColor ?? this.surfaceElevatedColor,
      borderHairline: borderHairline ?? this.borderHairline,
      dividerColor: dividerColor ?? this.dividerColor,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primaryText: primaryText ?? this.primaryText,
      tonalBg: tonalBg ?? this.tonalBg,
      tonalBorder: tonalBorder ?? this.tonalBorder,
      starColor: starColor ?? this.starColor,
      priceColor: priceColor ?? this.priceColor,
      tagBg: tagBg ?? this.tagBg,
      tagText: tagText ?? this.tagText,
      deliveryBadgeBg: deliveryBadgeBg ?? this.deliveryBadgeBg,
      deliveryBadgeText: deliveryBadgeText ?? this.deliveryBadgeText,
      successBg: successBg ?? this.successBg,
      successText: successText ?? this.successText,
      warningBg: warningBg ?? this.warningBg,
      warningText: warningText ?? this.warningText,
      errorBg: errorBg ?? this.errorBg,
      errorText: errorText ?? this.errorText,
      infoBg: infoBg ?? this.infoBg,
      infoText: infoText ?? this.infoText,
      aiBg: aiBg ?? this.aiBg,
      aiText: aiText ?? this.aiText,
      bgGrouped: bgGrouped ?? this.bgGrouped,
      glassBg: glassBg ?? this.glassBg,
      glassBorder: glassBorder ?? this.glassBorder,
      glassSpecular: glassSpecular ?? this.glassSpecular,
    );
  }

  @override
  AppThemeExtension lerp(AppThemeExtension? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      bgColor: Color.lerp(bgColor, other.bgColor, t)!,
      cardColor: Color.lerp(cardColor, other.cardColor, t)!,
      surfaceAltColor: Color.lerp(surfaceAltColor, other.surfaceAltColor, t)!,
      surfaceElevatedColor: Color.lerp(
        surfaceElevatedColor,
        other.surfaceElevatedColor,
        t,
      )!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      tonalBg: Color.lerp(tonalBg, other.tonalBg, t)!,
      tonalBorder: Color.lerp(tonalBorder, other.tonalBorder, t)!,
      starColor: Color.lerp(starColor, other.starColor, t)!,
      priceColor: Color.lerp(priceColor, other.priceColor, t)!,
      tagBg: Color.lerp(tagBg, other.tagBg, t)!,
      tagText: Color.lerp(tagText, other.tagText, t)!,
      deliveryBadgeBg: Color.lerp(deliveryBadgeBg, other.deliveryBadgeBg, t)!,
      deliveryBadgeText: Color.lerp(
        deliveryBadgeText,
        other.deliveryBadgeText,
        t,
      )!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      aiBg: Color.lerp(aiBg, other.aiBg, t)!,
      aiText: Color.lerp(aiText, other.aiText, t)!,
      bgGrouped: Color.lerp(bgGrouped, other.bgGrouped, t)!,
      glassBg: Color.lerp(glassBg, other.glassBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassSpecular: Color.lerp(glassSpecular, other.glassSpecular, t)!,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
