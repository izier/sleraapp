import 'dart:ui';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../theme/tokens/app_radius.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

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
    return 64.0 +
        _bottomOuterPadding(context) +
        MediaQuery.paddingOf(context).bottom;
  }

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavigationBarItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Glass tint: pulls from your navBgLight / navBg tokens via the theme
    // surface is the closest semantic match for a frosted container
    final bgColor = isDark
        ? theme.colorScheme.surface.withValues(alpha: 0.55)
        : theme.colorScheme.surface.withValues(alpha: 0.72);

    final borderColor = isDark
        ? theme.colorScheme.outlineVariant.withValues(alpha: 0.15)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.90);

    final shadowColor = theme.colorScheme.shadow.withValues(
      alpha: isDark ? 0.40 : 0.08,
    );
    final horizontalPadding = SleraBreakpoints.of(context).isMini ? 16.0 : 32.0;
    final bottomPadding = _bottomOuterPadding(context);

    return SafeArea(
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(
          left: horizontalPadding,
          right: horizontalPadding,
          bottom: bottomPadding,
        ),
        child: ClipRRect(
          borderRadius: AppRadius.pillRadius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: AppRadius.pillRadius,
                border: Border.all(color: borderColor, width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: shadowColor,
                    blurRadius: 32,
                    offset: const Offset(0, 8),
                  ),
                ],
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
    );
  }

  static double _bottomOuterPadding(BuildContext context) {
    return SleraBreakpoints.of(context).isMini ? 16.0 : 24.0;
  }
}
