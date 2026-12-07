import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../theme/app_theme_extension.dart';
import '../../theme/tokens/app_colors.dart';
import '../../theme/tokens/app_icons.dart';
import '../../theme/tokens/app_radius.dart';
import '../../theme/tokens/app_shadows.dart';
import '../../theme/tokens/app_spacing.dart';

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
    final elevatedBg = ext.surfaceElevatedColor.withValues(
      alpha: isDark ? 0.96 : 0.98,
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
            child: Container(
              decoration: BoxDecoration(
                color: elevatedBg,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(color: ext.borderHairline, width: 0.6),
              ),
              child: BottomNavigationBar(
                currentIndex: currentIndex,
                onTap: onTap,
                items: items,
                elevation: 0,
                backgroundColor: AppColors.transparent,
                type: BottomNavigationBarType.fixed,
                iconSize: AppIconSize.nav,
                selectedFontSize: isMini ? 11.0 : 12.0,
                unselectedFontSize: 11.0,
                showSelectedLabels: true,
                showUnselectedLabels: false,
              ),
            ),
          ),
        ),
      ),
    );

    final Widget barContent;
    if (onSearchTap != null) {
      final searchSize = isMini ? 52.0 : 58.0;
      final searchButton = RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: elevatedBg,
            border: Border.all(color: ext.borderHairline, width: 0.6),
            boxShadow: navShadows,
          ),
          child: SizedBox.square(
            dimension: searchSize,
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
