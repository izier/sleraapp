import 'dart:ui';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../theme/app_theme_extension.dart';
import '../../theme/tokens/app_colors.dart';
import '../../theme/tokens/app_radius.dart';
import '../../theme/tokens/app_shadows.dart';
import '../../theme/tokens/app_spacing.dart';

class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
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

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final horizontalPadding = SleraBreakpoints.of(context).isMini
        ? AppSpacing.md
        : AppSpacing.xl;
    final bottomPadding = _bottomOuterPadding(context);

    return SafeArea(
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(
          left: horizontalPadding,
          right: horizontalPadding,
          bottom: bottomPadding,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillRadius,
            boxShadow: isDark
                ? AppShadows.floatingNavDark
                : AppShadows.floatingNav,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.pillRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: ext.surfaceElevatedColor.withValues(
                    alpha: isDark ? 0.94 : 0.96,
                  ),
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
                  showSelectedLabels: true,
                  showUnselectedLabels: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static double _bottomOuterPadding(BuildContext context) {
    return SleraBreakpoints.of(context).isMini ? AppSpacing.md : AppSpacing.lg;
  }
}
