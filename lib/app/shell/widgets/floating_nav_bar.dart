import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/ds/slera_liquid_glass.dart';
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
    final width = MediaQuery.sizeOf(context).width;
    final navigationMode = SleraBreakpoints.navigationModeForWidth(width);
    if (navigationMode != SleraNavigationMode.bottom) return 0;
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final pillHeight = isMini ? 52.0 : 58.0;
    return pillHeight +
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
    final activePillColor = isDark
        ? AppColors.primarySurfaceDark
        : AppColors.primarySurface;
    final inactiveColor = isDark
        ? AppColors.navInactiveDark
        : AppColors.navInactive;
    final safeIndex = items.isEmpty
        ? 0
        : currentIndex.clamp(0, items.length - 1).toInt();
    final alignmentX = items.length <= 1
        ? 0.0
        : -1.0 + (2.0 * safeIndex / (items.length - 1));
    final duration = AppAnimations.resolve(context, AppAnimations.base);

    final navPill = RepaintBoundary(
      child: MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: 1.15,
      child: SleraLiquidGlass(
        isPill: true,
        shadows: navShadows,
        constraints: BoxConstraints(minHeight: isMini ? 52.0 : 58.0),
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (items.isNotEmpty)
              Positioned.fill(
                child: AnimatedAlign(
                  key: const ValueKey('floating_nav_active_pill'),
                  duration: duration,
                  curve: AppAnimations.springCurve,
                  alignment: Alignment(alignmentX, 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / items.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: activePillColor,
                        borderRadius: AppRadius.pillRadius,
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _FloatingNavPillItem(
                      key: ValueKey('floating_nav_item_$i'),
                      item: items[i],
                      isSelected: i == safeIndex,
                      isMini: isMini,
                      activeColor: AppColors.navActive,
                      inactiveColor: inactiveColor,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    );

    final Widget barContent;
    if (onSearchTap != null) {
      final searchSize = isMini ? 52.0 : 58.0;
      final searchButton = SleraLiquidGlass(
        isPill: true,
        width: searchSize,
        height: searchSize,
        shadows: navShadows,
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
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final BottomNavigationBarItem item;
  final bool isSelected;
  final bool isMini;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = isSelected ? activeColor : inactiveColor;
    final label = item.label ?? '';

    final labelWidget = isSelected && label.isNotEmpty
        ? Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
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
          )
        : const SizedBox.shrink();

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.tooltip ?? label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: AppRadius.pillRadius,
          splashColor: AppColors.transparent,
          highlightColor: AppColors.transparent,
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: isMini ? 44.0 : 50.0),
            padding: EdgeInsets.symmetric(
              horizontal: isMini ? 2.0 : AppSpacing.xs,
              vertical: AppSpacing.xs,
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
                labelWidget,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
