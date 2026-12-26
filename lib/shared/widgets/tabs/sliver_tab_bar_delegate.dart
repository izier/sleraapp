import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_spacing.dart';
import '../layout/adaptive_content_width.dart';
import '../layout/slera_breakpoints.dart';
import 'slera_tabs.dart';

export 'slera_tabs.dart';

/// A shared [SliverPersistentHeaderDelegate] that renders a pinned, floating
/// [SleraTabBar] capsule (or compact web underline tab bar on desktop `>= 840px`)
/// with consistent background protection and spacing.
class SliverSleraTabBarDelegate extends SliverPersistentHeaderDelegate {
  SliverSleraTabBarDelegate({
    required this.tabController,
    required this.items,
    this.isScrollable = false,
    this.collapseInactive,
    this.padding,
    this.containerKey,
    this.desktopAlignment = Alignment.center,
    this.maxWidth,
  }) : tabs = null;

  /// Backward-compatible constructor for legacy code passing [tabs].
  SliverSleraTabBarDelegate.legacy({
    this.tabController,
    required List<Widget> this.tabs,
  }) : isScrollable = false,
       collapseInactive = null,
       padding = null,
       containerKey = null,
       desktopAlignment = Alignment.center,
       maxWidth = null,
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
  final AlignmentGeometry desktopAlignment;
  final double? maxWidth;

  /// Height for the pinned floating capsule row including vertical breathing room.
  static const double height = 60.0;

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
    final isDesktop = SleraBreakpoints.isDesktop(
      MediaQuery.sizeOf(context).width,
    );

    final effectiveController =
        tabController ?? DefaultTabController.maybeOf(context);

    Widget child = effectiveController != null
        ? SleraTabBar<int>.controller(
            tabController: effectiveController,
            items: items,
            isScrollable: isScrollable,
            collapseInactive: collapseInactive,
            desktopAlignment: desktopAlignment,
          )
        : const SizedBox.shrink();

    if (isDesktop && maxWidth != null && effectiveController != null) {
      child = AdaptiveContentWidth(
        maxWidth: maxWidth!,
        alignment: Alignment.center,
        child: child,
      );
    }

    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      key: containerKey,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (overlapsContent || shrinkOffset > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 18,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.55, 1.0],
                    colors: [
                      bgColor,
                      bgColor.withValues(alpha: 0.72),
                      bgColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Align(
              alignment: Alignment.center,
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(SliverSleraTabBarDelegate oldDelegate) =>
      oldDelegate.tabController != tabController ||
      oldDelegate.items != items ||
      oldDelegate.isScrollable != isScrollable ||
      oldDelegate.collapseInactive != collapseInactive ||
      oldDelegate.padding != padding ||
      oldDelegate.containerKey != containerKey ||
      oldDelegate.desktopAlignment != desktopAlignment ||
      oldDelegate.maxWidth != maxWidth;
}

/// Backward-compatible alias for [SliverSleraTabBarDelegate].
typedef SliverTabBarDelegate = SliverSleraTabBarDelegate;
