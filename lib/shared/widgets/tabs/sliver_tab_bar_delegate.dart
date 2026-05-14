import 'package:flutter/material.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';

/// A shared [SliverPersistentHeaderDelegate] that renders a pinned [TabBar]
/// with a consistent bottom border.  Import this in every page that needs a
/// sticky tab bar instead of duplicating the delegate and its styling.
class SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  const SliverTabBarDelegate({
    required this.tabController,
    required this.tabs,
  });

  final TabController tabController;
  final List<Widget> tabs;

  /// Fixed height for the tab bar row.
  static const double height = 48.0;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenPadding,
      ),
      child: TabBar(
        controller: tabController,
        dividerColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        // indicatorPadding: const EdgeInsets.symmetric(horizontal: -AppSpacing.xl),
        // labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        labelStyle: AppTypography.h4.copyWith(
          fontWeight: FontWeight.bold,
          letterSpacing: -0.02,
        ),
        unselectedLabelStyle: AppTypography.h4.copyWith(
          fontWeight: FontWeight.normal,
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: -0.02,
        ),
        tabs: tabs,
      ),
    );
  }

  @override
  bool shouldRebuild(SliverTabBarDelegate oldDelegate) =>
      oldDelegate.tabController != tabController ||
          oldDelegate.tabs != tabs;
}