import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../theme/app_theme_extension.dart';
import '../../theme/tokens/app_animations.dart';
import '../../theme/tokens/app_colors.dart';
import '../../theme/tokens/app_icons.dart';
import '../../theme/tokens/app_radius.dart';
import '../../theme/tokens/app_shadows.dart';
import '../../theme/tokens/app_spacing.dart';
import '../../theme/tokens/app_typography.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.onSearchTap,
    this.searchTooltip,
  });

  /// The total vertical space the floating bar occupies.
  /// Use this to pad scrollable content so nothing hides behind it.
  static double totalHeight(BuildContext context) {
    final navigationMode = SleraBreakpoints.navigationModeForWidth(
      MediaQuery.sizeOf(context).width,
    );
    if (navigationMode != SleraNavigationMode.bottom) return 0;
    return AppSpacing.xxxl +
        _bottomOuterPadding(context) +
        MediaQuery.paddingOf(context).bottom;
  }

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavigationBarItem> items;
  final VoidCallback? onSearchTap;
  final String? searchTooltip;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMini = SleraBreakpoints.of(context).isMini;
    final horizontalPadding = isMini ? AppSpacing.md : AppSpacing.xl;
    final bottomPadding = _bottomOuterPadding(context);
    final navShadows = isDark
        ? AppShadows.floatingNavDark
        : AppShadows.floatingNav;
    final frostedSurface = kIsWeb
        ? ext.surfaceElevatedColor.withValues(alpha: isDark ? 0.94 : 0.96)
        : ext.glassBg;
    final activePillColor = isDark
        ? AppColors.primarySurfaceDark
        : AppColors.primarySurface;
    final inactiveColor = isDark
        ? AppColors.navInactiveDark
        : AppColors.navInactive;
    final safeIndex = items.isEmpty
        ? -1
        : currentIndex.clamp(0, items.length - 1).toInt();

    final navPillSurface = Container(
      constraints: BoxConstraints(minHeight: isMini ? 52.0 : 58.0),
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: frostedSurface,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: ext.glassBorder, width: 1.0),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _FloatingNavPillItem(
                key: ValueKey('floating_nav_item_$i'),
                item: items[i],
                isSelected: i == safeIndex,
                isMini: isMini,
                activePillColor: activePillColor,
                activeColor: AppColors.navActive,
                inactiveColor: inactiveColor,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );

    final navPill = RepaintBoundary(
      child: MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.85,
        maxScaleFactor: 1.15,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillRadius,
            boxShadow: navShadows,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.pillRadius,
            child: kIsWeb
                ? navPillSurface
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: navPillSurface,
                  ),
          ),
        ),
      ),
    );

    final Widget barContent;
    if (onSearchTap != null) {
      final searchSize = isMini ? 52.0 : 58.0;
      final searchButtonSurface = Container(
        width: searchSize,
        height: searchSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: frostedSurface,
          border: Border.all(color: ext.glassBorder, width: 1.0),
        ),
        child: Semantics(
          button: true,
          label: searchTooltip ?? 'Search',
          child: Tooltip(
            message: searchTooltip ?? 'Search',
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSearchTap,
                child: Center(
                  child: AppIcon(
                    AppIcons.search,
                    size: AppIconSize.nav,
                    color: ext.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final searchButton = RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: navShadows,
          ),
          child: ClipOval(
            child: kIsWeb
                ? searchButtonSurface
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: searchButtonSurface,
                  ),
          ),
        ),
      );

      barContent = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: navPill),
          const SizedBox(width: AppSpacing.sm),
          searchButton,
        ],
      );
    } else {
      barContent = navPill;
    }

    return SafeArea(
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(
          left: horizontalPadding,
          right: horizontalPadding,
          bottom: bottomPadding,
        ),
        child: barContent,
      ),
    );
  }

  static double _bottomOuterPadding(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (bottomInset > 0) return AppSpacing.xs;
    return AppSpacing.sm;
  }
}

class _FloatingNavPillItem extends StatelessWidget {
  const _FloatingNavPillItem({
    super.key,
    required this.item,
    required this.isSelected,
    required this.isMini,
    required this.activePillColor,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final BottomNavigationBarItem item;
  final bool isSelected;
  final bool isMini;
  final Color activePillColor;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = isSelected ? activeColor : inactiveColor;
    final label = item.label ?? '';

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.tooltip ?? label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppAnimations.resolve(context, AppAnimations.fast),
            curve: AppAnimations.springCurve,
            constraints: BoxConstraints(minHeight: isMini ? 44.0 : 50.0),
            padding: EdgeInsets.symmetric(
              horizontal: isMini ? 2.0 : AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: isSelected ? activePillColor : AppColors.transparent,
              borderRadius: AppRadius.pillRadius,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(
                    color: fgColor,
                    size: isMini ? 21.0 : AppIconSize.nav,
                  ),
                  child: isSelected ? item.activeIcon : item.icon,
                ),
                if (isSelected && label.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption2Emphasized.copyWith(
                      fontSize: isMini ? 10.5 : 11.0,
                      color: activeColor,
                      height: 1.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
