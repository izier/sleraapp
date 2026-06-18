import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../shared/providers/shared_intent_provider.dart';
import '../../../shared/widgets/layout/bumbu_breakpoints.dart';
import '../../../services/firebase/notification_service.dart';
import '../../../features/activity/presentation/providers/notification_provider.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _showImportSheet(BuildContext context, WidgetRef ref, String url) {
    if (ref.read(isImportSheetVisibleProvider)) return;

    ref.read(isImportSheetVisibleProvider.notifier).state = true;
    RecipeImportSheet.show(context, initialInput: url).then((_) {
      ref.read(isImportSheetVisibleProvider.notifier).state = false;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final notificationCount = ref.watch(notificationCountProvider);
    final chatCount = ref.watch(unreadChatsCountProvider);

    // Listen for shared links
    ref.listen(sharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        _showImportSheet(context, ref, url);
      }
    });

    // Listen for initial shared link (app cold start)
    ref.listen(initialSharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        _showImportSheet(context, ref, url);
      }
    });

    return AppShellNavigationFrame(
      currentIndex: navigationShell.currentIndex,
      onTap: _onTap,
      items: appShellNavigationItems(
        t: t,
        notificationCount: notificationCount,
        chatCount: chatCount,
      ),
      body: navigationShell,
    );
  }
}

List<BottomNavigationBarItem> appShellNavigationItems({
  required AppLocalizations t,
  required int notificationCount,
  required int chatCount,
}) {
  return [
    BottomNavigationBarItem(
      icon: const Icon(CupertinoIcons.house),
      activeIcon: const Icon(CupertinoIcons.house_fill),
      label: t.home,
    ),
    BottomNavigationBarItem(
      icon: const Icon(CupertinoIcons.archivebox),
      activeIcon: const Icon(CupertinoIcons.archivebox_fill),
      label: t.kitchen,
    ),
    BottomNavigationBarItem(
      icon: Badge.count(
        count: notificationCount,
        isLabelVisible: notificationCount > 0,
        child: const Icon(CupertinoIcons.rectangle_stack),
      ),
      activeIcon: Badge.count(
        count: notificationCount,
        isLabelVisible: notificationCount > 0,
        child: const Icon(CupertinoIcons.rectangle_stack_fill),
      ),
      label: t.activity,
    ),
    BottomNavigationBarItem(
      icon: Badge.count(
        count: chatCount,
        isLabelVisible: chatCount > 0,
        child: const Icon(CupertinoIcons.chat_bubble),
      ),
      activeIcon: Badge.count(
        count: chatCount,
        isLabelVisible: chatCount > 0,
        child: const Icon(CupertinoIcons.chat_bubble_fill),
      ),
      label: t.chat,
    ),
    BottomNavigationBarItem(
      icon: const Icon(CupertinoIcons.person),
      activeIcon: const Icon(CupertinoIcons.person_fill),
      label: t.profile,
    ),
  ];
}

class AppShellNavigationFrame extends StatelessWidget {
  const AppShellNavigationFrame({
    super.key,
    required this.body,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final Widget body;
  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final navigationMode = BumbuBreakpoints.navigationModeForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final safeIndex = items.isEmpty
        ? 0
        : currentIndex.clamp(0, items.length - 1).toInt();

    if (navigationMode == BumbuNavigationMode.bottom) {
      return Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: body,
        bottomNavigationBar: FloatingNavBar(
          currentIndex: safeIndex,
          onTap: onTap,
          items: items,
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Row(
        children: [
          SafeArea(
            child: NavigationRail(
              selectedIndex: safeIndex,
              extended: navigationMode == BumbuNavigationMode.extendedRail,
              labelType: navigationMode == BumbuNavigationMode.rail
                  ? NavigationRailLabelType.selected
                  : NavigationRailLabelType.none,
              onDestinationSelected: onTap,
              destinations: items.map(_railDestinationForItem).toList(),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
    );
  }

  NavigationRailDestination _railDestinationForItem(
    BottomNavigationBarItem item,
  ) {
    return NavigationRailDestination(
      icon: item.icon,
      selectedIcon: item.activeIcon,
      label: Text(item.label ?? '', maxLines: 1, overflow: TextOverflow.fade),
    );
  }
}
