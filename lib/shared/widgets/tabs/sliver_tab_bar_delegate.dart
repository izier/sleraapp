import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_spacing.dart';
import 'slera_tabs.dart';

export 'slera_tabs.dart';

/// A shared [SliverPersistentHeaderDelegate] that renders a pinned, floating
/// [SleraTabBar] capsule with consistent background protection and spacing.
class SliverSleraTabBarDelegate extends SliverPersistentHeaderDelegate {
  SliverSleraTabBarDelegate({
    required this.tabController,
    required this.items,
    this.isScrollable = false,
    this.collapseInactive,
    this.padding,
    this.containerKey,
  }) : tabs = null;

  /// Backward-compatible constructor for legacy code passing [tabs].
  SliverSleraTabBarDelegate.legacy({
    this.tabController,
    required List<Widget> this.tabs,
  }) : isScrollable = false,
       collapseInactive = null,
       padding = null,
       containerKey = null,
       items = [
         for (int i = 0; i < tabs.length; i++)
           SleraTabItem<int>(
             value: i,
             label: tabs[i] is Tab ? ((tabs[i] as Tab).text ?? '') : '',
           ),
       ];

  final TabController? tabController;
  final List<SleraTabItem<int>> items;
  final List<Widget>? tabs;
  final bool isScrollable;
  final bool? collapseInactive;
  final EdgeInsetsGeometry? padding;
  final Key? containerKey;

  /// Height for the pinned capsule row including padding.
  static const double height = 56.0;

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

    final effectiveController =
        tabController ?? DefaultTabController.maybeOf(context);

    return Container(
      key: containerKey,
      height: height,
      color: theme.scaffoldBackgroundColor,
      alignment: Alignment.center,
      padding:
          padding ??
          const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: effectiveController != null
          ? SleraTabBar<int>.controller(
              tabController: effectiveController,
              items: items,
              isScrollable: isScrollable,
              collapseInactive: collapseInactive,
            )
          : const SizedBox.shrink(),
    );
  }

  @override
  bool shouldRebuild(SliverSleraTabBarDelegate oldDelegate) =>
      oldDelegate.tabController != tabController ||
      oldDelegate.items != items ||
      oldDelegate.isScrollable != isScrollable ||
      oldDelegate.collapseInactive != collapseInactive ||
      oldDelegate.padding != padding ||
      oldDelegate.containerKey != containerKey;
}

/// Backward-compatible alias for [SliverSleraTabBarDelegate].
typedef SliverTabBarDelegate = SliverSleraTabBarDelegate;
