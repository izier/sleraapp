import 'package:flutter/material.dart';

import 'bumbu_breakpoints.dart';

class AdaptiveNavigationDestination {
  const AdaptiveNavigationDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Widget icon;
  final Widget selectedIcon;
  final String label;
}

class AdaptiveNavigationScaffold extends StatelessWidget {
  const AdaptiveNavigationScaffold({
    super.key,
    required this.body,
    required this.destinations,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.floatingActionButton,
    this.resizeToAvoidBottomInset,
    this.extendBody = true,
  });

  final Widget body;
  final List<AdaptiveNavigationDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget? floatingActionButton;
  final bool? resizeToAvoidBottomInset;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final navigationMode = BumbuBreakpoints.navigationModeForWidth(width);

    if (navigationMode == BumbuNavigationMode.bottom) {
      return Scaffold(
        extendBody: extendBody,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: onDestinationSelected,
          items: destinations
              .map(
                (destination) => BottomNavigationBarItem(
                  icon: destination.icon,
                  activeIcon: destination.selectedIcon,
                  label: destination.label,
                ),
              )
              .toList(growable: false),
          type: BottomNavigationBarType.fixed,
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Row(
        children: [
          SafeArea(
            child: NavigationRail(
              extended: navigationMode == BumbuNavigationMode.extendedRail,
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              labelType: navigationMode == BumbuNavigationMode.rail
                  ? NavigationRailLabelType.selected
                  : NavigationRailLabelType.none,
              destinations: destinations
                  .map(
                    (destination) => NavigationRailDestination(
                      icon: destination.icon,
                      selectedIcon: destination.selectedIcon,
                      label: Text(destination.label),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
