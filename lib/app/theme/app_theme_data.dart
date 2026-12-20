import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme_extension.dart';
import 'tokens/app_animations.dart';
import 'tokens/app_colors.dart';
import 'tokens/app_icons.dart';
import 'tokens/app_radius.dart';
import 'tokens/app_spacing.dart';
import 'tokens/app_typography.dart';

//  8. THEME DATA (Unified Light & Dark Factory)
// ─────────────────────────────────────────────────────────────────────────────

ThemeData get appLightTheme => _buildTheme(
  brightness: Brightness.light,
  ext: AppThemeExtension.light,
  overlayStyle: const SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bgLight,
    systemNavigationBarDividerColor: AppColors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ),
  colorScheme: const ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.textOnPrimary,
    primaryContainer: AppColors.primaryLighter,
    onPrimaryContainer: AppColors.primaryDarker,
    secondary: AppColors.secondary,
    onSecondary: AppColors.textOnPrimary,
    secondaryContainer: AppColors.warningSurface,
    onSecondaryContainer: AppColors.warningText,
    tertiary: AppColors.aiText,
    onTertiary: AppColors.textOnPrimary,
    tertiaryContainer: AppColors.aiSurface,
    onTertiaryContainer: AppColors.aiText,
    surface: AppColors.surfaceLight,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.surfaceAlt,
    onSurfaceVariant: AppColors.textSecondary,
    error: AppColors.error,
    onError: AppColors.textOnPrimary,
    errorContainer: AppColors.errorSurface,
    onErrorContainer: AppColors.errorText,
    outline: AppColors.dividerLight,
    outlineVariant: AppColors.outlineVariantLight,
    shadow: AppColors.black,
    scrim: AppColors.scrim,
    inverseSurface: AppColors.bgDark,
    onInverseSurface: AppColors.textPrimaryDark,
    inversePrimary: AppColors.primaryLight,
  ),
  navBg: AppColors.navBgLight,
  navInactive: AppColors.navInactive,
  navIndicator: AppColors.primarySurface,
  disabledBg: AppColors.disabledBgLight,
  disabledText: AppColors.disabledTextLight,
  dragHandle: AppColors.dragHandleLight,
  tooltipBg: AppColors.tooltipBgLight,
  tooltipText: AppColors.textOnDark,
  switchThumbInactive: AppColors.switchThumbInactiveLight,
  switchTrackInactive: AppColors.switchTrackInactiveLight,
  snackBarBg: AppColors.surfaceDark,
  snackBarFg: AppColors.textPrimaryDark,
  tabSelectedBg: AppColors.primarySurface,
  tabSelectedFg: AppColors.primaryText,
  chipSelectedBg: AppColors.primarySurface,
  chipSelectedFg: AppColors.primaryText,
  trackInactive: AppColors.primaryLighter,
  popupElevation: 6,
  menuBorder: AppColors.dividerLight,
  dateHeaderBg: AppColors.primary,
);

ThemeData get appDarkTheme => _buildTheme(
  brightness: Brightness.dark,
  ext: AppThemeExtension.dark,
  overlayStyle: const SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.bgDark,
    systemNavigationBarDividerColor: AppColors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  ),
  colorScheme: const ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.textOnPrimary,
    primaryContainer: AppColors.primaryDarker,
    onPrimaryContainer: AppColors.primaryLighter,
    secondary: AppColors.secondary,
    onSecondary: AppColors.textOnPrimary,
    secondaryContainer: AppColors.warningSurfaceDark,
    onSecondaryContainer: AppColors.warningTextDark,
    tertiary: AppColors.aiTextDark,
    onTertiary: AppColors.bgDark,
    tertiaryContainer: AppColors.aiSurfaceDark,
    onTertiaryContainer: AppColors.aiTextDark,
    surface: AppColors.surfaceDark,
    onSurface: AppColors.textPrimaryDark,
    surfaceContainerHighest: AppColors.surfaceAltDark,
    onSurfaceVariant: AppColors.textSecondaryDark,
    error: AppColors.errorDark,
    onError: AppColors.textPrimary,
    errorContainer: AppColors.errorSurfaceDark,
    onErrorContainer: AppColors.errorTextDark,
    outline: AppColors.dividerDark,
    outlineVariant: AppColors.outlineVariantDark,
    shadow: AppColors.black,
    scrim: AppColors.scrim,
    inverseSurface: AppColors.surfaceLight,
    onInverseSurface: AppColors.textPrimary,
    inversePrimary: AppColors.primaryDark,
  ),
  navBg: AppColors.navBg,
  navInactive: AppColors.navInactiveDark,
  navIndicator: AppColors.primarySurfaceDark,
  disabledBg: AppColors.disabledBgDark,
  disabledText: AppColors.disabledTextDark,
  dragHandle: AppColors.dragHandleDark,
  tooltipBg: AppColors.tooltipBgDark,
  tooltipText: AppColors.textPrimaryDark,
  switchThumbInactive: AppColors.switchThumbInactiveDark,
  switchTrackInactive: AppColors.switchTrackInactiveDark,
  snackBarBg: AppColors.surfaceElevatedDark,
  snackBarFg: AppColors.textPrimaryDark,
  tabSelectedBg: AppColors.primarySurfaceDark,
  tabSelectedFg: AppColors.primaryTextDark,
  chipSelectedBg: AppColors.primarySurfaceDark,
  chipSelectedFg: AppColors.primaryTextDark,
  trackInactive: AppColors.primaryDarker,
  popupElevation: 10,
  menuBorder: AppColors.borderDark,
  dateHeaderBg: AppColors.primaryDark,
);

ThemeData _buildTheme({
  required Brightness brightness,
  required AppThemeExtension ext,
  required SystemUiOverlayStyle overlayStyle,
  required ColorScheme colorScheme,
  required Color navBg,
  required Color navInactive,
  required Color navIndicator,
  required Color disabledBg,
  required Color disabledText,
  required Color dragHandle,
  required Color tooltipBg,
  required Color tooltipText,
  required Color switchThumbInactive,
  required Color switchTrackInactive,
  required Color snackBarBg,
  required Color snackBarFg,
  required Color tabSelectedBg,
  required Color tabSelectedFg,
  required Color chipSelectedBg,
  required Color chipSelectedFg,
  required Color trackInactive,
  required double popupElevation,
  required Color menuBorder,
  required Color dateHeaderBg,
}) {
  final isDark = brightness == Brightness.dark;
  final primaryOverlay = AppColors.primary.withValues(alpha: 0.06);
  final primaryFocus = AppColors.primary.withValues(alpha: 0.10);
  final primaryHighlight = AppColors.primary.withValues(alpha: 0.04);
  final iconSplash = (isDark ? AppColors.white : AppColors.black).withValues(
    alpha: 0.06,
  );
  final buttonSplash = AppColors.white.withValues(alpha: 0.12);

  final sharedTextTheme = _buildTextTheme(
    primary: ext.textPrimary,
    secondary: ext.textSecondary,
    tertiary: ext.textTertiary,
  );

  final pillButtonStyle = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? disabledBg
          : AppColors.primary,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? disabledText
          : AppColors.textOnPrimary,
    ),
    overlayColor: WidgetStateProperty.all(buttonSplash),
    elevation: WidgetStateProperty.all(0),
    shadowColor: WidgetStateProperty.all(AppColors.transparent),
    minimumSize: WidgetStateProperty.all(const Size(64, AppSpacing.hitTarget)),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: WidgetStateProperty.all(
      const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.base,
      ),
    ),
    shape: WidgetStateProperty.all(SleraShapes.pill()),
    textStyle: WidgetStateProperty.all(AppTypography.buttonLarge),
    animationDuration: AppAnimations.fast,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppTypography.fontFamily,
    platform: TargetPlatform.iOS,
    visualDensity: VisualDensity.standard,
    canvasColor: ext.cardColor,
    scaffoldBackgroundColor: isDark ? ext.bgColor : ext.bgGrouped,
    colorScheme: colorScheme,
    extensions: [ext],
    iconTheme: IconThemeData(color: ext.textPrimary, size: AppIconSize.nav),

    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? ext.bgColor : ext.bgGrouped,
      foregroundColor: ext.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppColors.transparent,
      centerTitle: false,
      titleSpacing: AppSpacing.screenPadding,
      actionsPadding: const EdgeInsetsDirectional.only(
        end: AppSpacing.screenPadding,
      ),
      titleTextStyle: AppTypography.title3Emphasized.copyWith(
        color: ext.textPrimary,
      ),
      iconTheme: IconThemeData(color: ext.textPrimary, size: AppIconSize.nav),
      systemOverlayStyle: overlayStyle,
    ),

    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (BuildContext context) =>
          const AppIcon(AppIcons.back, size: AppIconSize.control),
      closeButtonIconBuilder: (BuildContext context) =>
          const AppIcon(AppIcons.close, size: AppIconSize.control),
    ),

    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.transparent,
      selectedItemColor: AppColors.navActive,
      unselectedItemColor: navInactive,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      showSelectedLabels: true,
      showUnselectedLabels: false,
      selectedIconTheme: const IconThemeData(size: AppIconSize.nav),
      unselectedIconTheme: const IconThemeData(size: AppIconSize.nav),
      selectedLabelStyle: AppTypography.caption2Emphasized,
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: navBg,
      indicatorColor: navIndicator,
      elevation: 0,
      height: AppSpacing.xxxl,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.navActive
              : navInactive,
          size: AppIconSize.nav,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) =>
            (states.contains(WidgetState.selected)
                    ? AppTypography.caption2Emphasized
                    : AppTypography.caption2)
                .copyWith(
                  color: states.contains(WidgetState.selected)
                      ? AppColors.navActive
                      : navInactive,
                ),
      ),
    ),

    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: ext.surfaceElevatedColor,
      indicatorColor: navIndicator,
      indicatorShape: SleraShapes.pill(),
      selectedIconTheme: const IconThemeData(
        color: AppColors.navActive,
        size: AppIconSize.nav,
      ),
      unselectedIconTheme: IconThemeData(
        color: navInactive,
        size: AppIconSize.nav,
      ),
      selectedLabelTextStyle: AppTypography.caption2Emphasized.copyWith(
        color: ext.primaryText,
      ),
      unselectedLabelTextStyle: AppTypography.caption2.copyWith(
        color: navInactive,
      ),
    ),

    cardTheme: CardThemeData(
      color: ext.cardColor,
      elevation: 0,
      shadowColor: AppColors.transparent,
      margin: EdgeInsets.zero,
      shape: SleraShapes.card(
        side: BorderSide(color: ext.borderHairline, width: 1.0),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(style: pillButtonStyle),
    filledButtonTheme: FilledButtonThemeData(style: pillButtonStyle),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? disabledText
              : ext.primaryText,
        ),
        backgroundColor: WidgetStateProperty.all(AppColors.transparent),
        overlayColor: WidgetStateProperty.all(primaryOverlay),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.focused)
                ? AppColors.primary
                : ext.dividerColor,
            width: states.contains(WidgetState.focused) ? 1.5 : 1.0,
          ),
        ),
        minimumSize: WidgetStateProperty.all(
          const Size(64, AppSpacing.hitTarget),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.base,
          ),
        ),
        shape: WidgetStateProperty.all(SleraShapes.pill()),
        textStyle: WidgetStateProperty.all(
          AppTypography.buttonLarge.copyWith(color: ext.primaryText),
        ),
        animationDuration: AppAnimations.fast,
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? disabledText
              : ext.primaryText,
        ),
        overlayColor: WidgetStateProperty.all(primaryOverlay),
        minimumSize: WidgetStateProperty.all(
          const Size(AppSpacing.hitTarget, 40),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.sm,
          ),
        ),
        shape: WidgetStateProperty.all(SleraShapes.pill()),
        textStyle: WidgetStateProperty.all(AppTypography.buttonMedium),
        animationDuration: AppAnimations.fast,
      ),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.textOnPrimary,
      elevation: 4,
      focusElevation: 6,
      hoverElevation: 6,
      highlightElevation: 2,
      shape: CircleBorder(),
      extendedTextStyle: AppTypography.buttonMedium,
    ),

    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(ext.textPrimary),
        overlayColor: WidgetStateProperty.all(iconSplash),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: WidgetStateProperty.all(const EdgeInsets.all(AppSpacing.sm)),
        minimumSize: WidgetStateProperty.all(
          const Size(AppSpacing.hitTarget, AppSpacing.hitTarget),
        ),
        shape: WidgetStateProperty.all(const CircleBorder()),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ext.surfaceAltColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.base,
      ),
      border: const OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(color: ext.borderHairline),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      hintStyle: AppTypography.subheadline.copyWith(color: ext.textTertiary),
      labelStyle: AppTypography.footnoteEmphasized.copyWith(
        color: ext.textSecondary,
      ),
      floatingLabelStyle: AppTypography.footnoteEmphasized.copyWith(
        color: ext.primaryText,
      ),
      errorStyle: AppTypography.caption1.copyWith(color: ext.errorText),
      prefixIconColor: ext.textTertiary,
      suffixIconColor: ext.textTertiary,
    ),

    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: AppTypography.subheadline.copyWith(color: ext.textPrimary),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(ext.surfaceElevatedColor),
        surfaceTintColor: const WidgetStatePropertyAll(AppColors.transparent),
        elevation: WidgetStatePropertyAll(popupElevation),
        shadowColor: const WidgetStatePropertyAll(AppColors.cardShadowDark),
        shape: WidgetStatePropertyAll(
          SleraShapes.card(
            radius: AppRadius.md,
            side: BorderSide(color: menuBorder, width: 0.5),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.surfaceAltColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.base,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide(color: ext.borderHairline),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        hintStyle: AppTypography.subheadline.copyWith(color: ext.textTertiary),
        labelStyle: AppTypography.footnoteEmphasized.copyWith(
          color: ext.textSecondary,
        ),
        prefixIconColor: ext.textTertiary,
        suffixIconColor: ext.textTertiary,
      ),
    ),

    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStateProperty.all(ext.surfaceAltColor),
      elevation: WidgetStateProperty.all(0),
      hintStyle: WidgetStateProperty.all(
        AppTypography.subheadline.copyWith(color: ext.textTertiary),
      ),
      textStyle: WidgetStateProperty.all(
        AppTypography.subheadline.copyWith(color: ext.textPrimary),
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : BorderSide(color: ext.borderHairline),
      ),
      shape: WidgetStateProperty.all(
        const RoundedRectangleBorder(borderRadius: AppRadius.inputRadius),
      ),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: ext.surfaceAltColor,
      selectedColor: chipSelectedBg,
      disabledColor: disabledBg,
      deleteIconColor: ext.textSecondary,
      labelStyle: AppTypography.footnoteEmphasized.copyWith(
        color: ext.textPrimary,
      ),
      secondaryLabelStyle: AppTypography.footnoteEmphasized.copyWith(
        color: chipSelectedFg,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: 0,
      ),
      labelPadding: EdgeInsets.zero,
      shape: SleraShapes.pill(),
      side: BorderSide.none,
      elevation: 0,
      pressElevation: 0,
      showCheckmark: false,
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? chipSelectedBg
              : ext.surfaceAltColor,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? chipSelectedFg
              : ext.textPrimary,
        ),
        side: WidgetStateProperty.all(
          BorderSide(color: ext.borderHairline, width: 0.8),
        ),
        textStyle: WidgetStateProperty.all(AppTypography.footnoteEmphasized),
        shape: WidgetStateProperty.all(SleraShapes.pill()),
      ),
    ),

    dividerTheme: DividerThemeData(
      color: ext.dividerColor,
      thickness: 0.5,
      space: 1,
    ),

    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      minLeadingWidth: 0,
      iconColor: ext.textSecondary,
      textColor: ext.textPrimary,
      titleTextStyle: AppTypography.subheadlineEmphasized.copyWith(
        color: ext.textPrimary,
      ),
      subtitleTextStyle: AppTypography.footnote.copyWith(
        color: ext.textSecondary,
      ),
      shape: SleraShapes.card(radius: AppRadius.md),
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: ext.cardColor,
      modalBackgroundColor: ext.cardColor,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      modalElevation: 0,
      dragHandleColor: dragHandle,
      dragHandleSize: const Size(36, 4),
      shape: SleraShapes.sheet(),
      showDragHandle: true,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: ext.surfaceElevatedColor,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      shadowColor: AppColors.transparent,
      shape: SleraShapes.card(
        radius: AppRadius.dialog,
        side: BorderSide(color: ext.borderHairline, width: 0.5),
      ),
      titleTextStyle: AppTypography.title3Emphasized.copyWith(
        color: ext.textPrimary,
      ),
      contentTextStyle: AppTypography.subheadline.copyWith(
        color: ext.textSecondary,
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: snackBarBg,
      contentTextStyle: AppTypography.subheadlineEmphasized.copyWith(
        color: snackBarFg,
      ),
      actionTextColor: AppColors.primaryLight,
      behavior: SnackBarBehavior.floating,
      elevation: 4,
      showCloseIcon: true,
      closeIconColor: AppColors.textSecondaryDark,
      shape: SleraShapes.card(
        radius: AppRadius.md,
        side: BorderSide(color: ext.borderHairline, width: 0.5),
      ),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: ext.surfaceElevatedColor,
      elevation: popupElevation,
      shadowColor: AppColors.cardShadowDark,
      shape: SleraShapes.card(
        radius: AppRadius.md,
        side: BorderSide(color: menuBorder, width: 0.5),
      ),
      textStyle: AppTypography.subheadline.copyWith(color: ext.textPrimary),
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: trackInactive,
      circularTrackColor: trackInactive,
      linearMinHeight: 4,
    ),

    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: trackInactive,
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.12),
      valueIndicatorColor: AppColors.primaryDark,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      trackHeight: 4,
      valueIndicatorTextStyle: AppTypography.caption1Emphasized.copyWith(
        color: AppColors.textOnPrimary,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.textOnPrimary
            : switchThumbInactive,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : switchTrackInactive,
      ),
      trackOutlineColor: WidgetStateProperty.all(AppColors.transparent),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.transparent,
      ),
      checkColor: WidgetStateProperty.all(AppColors.textOnPrimary),
      overlayColor: WidgetStateProperty.all(primaryOverlay),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.xxsRadius),
      side: BorderSide(color: ext.dividerColor, width: 1.5),
    ),

    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : ext.textTertiary,
      ),
      overlayColor: WidgetStateProperty.all(primaryOverlay),
    ),

    tabBarTheme: TabBarThemeData(
      labelColor: tabSelectedFg,
      unselectedLabelColor: ext.textSecondary,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppColors.transparent,
      indicator: BoxDecoration(
        color: tabSelectedBg,
        borderRadius: AppRadius.cardRadius,
      ),
      labelStyle: AppTypography.footnoteEmphasized,
      unselectedLabelStyle: AppTypography.footnote,
      labelPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: AppSpacing.xs6,
      ),
      overlayColor: WidgetStateProperty.all(primaryOverlay),
    ),

    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: tooltipBg,
        borderRadius: AppRadius.badgeRadius,
      ),
      textStyle: AppTypography.caption1.copyWith(color: tooltipText),
      waitDuration: AppAnimations.tooltipWait,
    ),

    badgeTheme: const BadgeThemeData(
      backgroundColor: AppColors.primary,
      textColor: AppColors.textOnPrimary,
      textStyle: AppTypography.caption2Emphasized,
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.xs6,
        vertical: AppSpacing.xxs,
      ),
      largeSize: 20,
      smallSize: 8,
    ),

    datePickerTheme: DatePickerThemeData(
      backgroundColor: ext.surfaceElevatedColor,
      headerBackgroundColor: dateHeaderBg,
      headerForegroundColor: AppColors.textOnPrimary,
      todayBorder: const BorderSide(color: AppColors.primary, width: 1),
      todayBackgroundColor: WidgetStateProperty.all(AppColors.transparent),
      todayForegroundColor: WidgetStateProperty.all(ext.primaryText),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.primary
            : null,
      ),
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.textOnPrimary
            : ext.textPrimary,
      ),
      shape: SleraShapes.card(),
    ),

    timePickerTheme: TimePickerThemeData(
      backgroundColor: ext.surfaceElevatedColor,
      dialBackgroundColor: ext.surfaceAltColor,
      dialHandColor: AppColors.primary,
      hourMinuteColor: ext.surfaceAltColor,
      hourMinuteTextColor: ext.textPrimary,
      dayPeriodColor: ext.surfaceAltColor,
      dayPeriodTextColor: ext.textPrimary,
      shape: SleraShapes.card(),
    ),

    textTheme: sharedTextTheme,

    splashColor: primaryOverlay,
    highlightColor: primaryHighlight,
    hoverColor: primaryHighlight,
    focusColor: primaryFocus,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _GrubPageTransitionsBuilder(),
        TargetPlatform.iOS: kIsWeb
            ? _InstantPageTransitionsBuilder()
            : CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: kIsWeb
            ? _InstantPageTransitionsBuilder()
            : CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: _GrubPageTransitionsBuilder(),
        TargetPlatform.linux: _GrubPageTransitionsBuilder(),
        TargetPlatform.fuchsia: _GrubPageTransitionsBuilder(),
      },
    ),
  );
}

TextTheme _buildTextTheme({
  required Color primary,
  required Color secondary,
  required Color tertiary,
}) {
  return TextTheme(
    displayLarge: AppTypography.largeTitleEmphasized.copyWith(color: primary),
    displayMedium: AppTypography.title1Emphasized.copyWith(color: primary),
    displaySmall: AppTypography.title2Emphasized.copyWith(color: primary),
    headlineLarge: AppTypography.title2Emphasized.copyWith(color: primary),
    headlineMedium: AppTypography.title3Emphasized.copyWith(color: primary),
    headlineSmall: AppTypography.headline.copyWith(color: primary),
    titleLarge: AppTypography.title3Emphasized.copyWith(color: primary),
    titleMedium: AppTypography.headline.copyWith(color: primary),
    titleSmall: AppTypography.labelLarge.copyWith(color: primary),
    bodyLarge: AppTypography.body.copyWith(color: primary),
    bodyMedium: AppTypography.subheadline.copyWith(color: primary),
    bodySmall: AppTypography.footnote.copyWith(color: secondary),
    labelLarge: AppTypography.labelLarge.copyWith(color: primary),
    labelMedium: AppTypography.labelMedium.copyWith(color: secondary),
    labelSmall: AppTypography.labelSmall.copyWith(color: tertiary),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  8a. CUSTOM PAGE TRANSITION
// ─────────────────────────────────────────────────────────────────────────────

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class _GrubPageTransitionsBuilder extends PageTransitionsBuilder {
  const _GrubPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (kIsWeb) return child;
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppAnimations.enter,
      reverseCurve: AppAnimations.exit,
    );

    // Pure GPU slide without nested full-screen FadeTransition `saveLayer`s.
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.06, 0),
        end: Offset.zero,
      ).animate(enter),
      child: child,
    );
  }
}
