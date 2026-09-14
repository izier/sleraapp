import 'package:flutter/material.dart';
import 'slera_tabs.dart';

export 'slera_tabs.dart';

/// A shared [SliverPersistentHeaderDelegate] that renders a pinned [SleraMainTabBar]
/// with a consistent bottom border. Import this in every page that needs a
/// sticky tab bar instead of duplicating the delegate and its styling.
class SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  const SliverTabBarDelegate({this.tabController, required this.tabs});

  final TabController? tabController;
  final List<Widget> tabs;

  /// Fixed height for the tab bar row.
  static const double height = SleraMainTabBar.height;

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
    return SleraMainTabBar(
      controller: tabController,
      tabs: tabs,
    );
  }

  @override
  bool shouldRebuild(SliverTabBarDelegate oldDelegate) =>
      oldDelegate.tabController != tabController || oldDelegate.tabs != tabs;
}
