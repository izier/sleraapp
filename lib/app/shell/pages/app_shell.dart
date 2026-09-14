import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../features/recipe_parser/domain/entities/recipe_import_job.dart';
import '../../../shared/providers/shared_intent_provider.dart';
import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../services/firebase/notification_service.dart';
import '../../../features/activity/presentation/providers/notification_provider.dart';
import '../../router/app_router.dart';
import '../../router/route_names.dart';
import '../../../features/chat/domain/entities/chat_message.dart';
import '../../../features/chat/presentation/providers/chat_provider.dart';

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
    RecipeImportSheet.show(context, initialInput: url);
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

    // Listen for parser job completion to notify user and auto-navigate
    ref.listen<AsyncValue<RecipeImportJob?>>(recipeParserControllerProvider, (
      previous,
      next,
    ) async {
      if (next.hasValue && next.value != null) {
        final job = next.value!;
        final isImported =
            job.importedRecipeId != null && job.importedRecipeId!.isNotEmpty;
        final isSuccess =
            job.status == RecipeImportStatus.imported ||
            job.reusedExistingRecipe == true ||
            isImported;

        if (isSuccess && isImported) {
          final recipeId = job.importedRecipeId!;

          // 1. Reset the controller state to clear the active job
          await ref.read(recipeParserControllerProvider.notifier).reset();

          final targetContext = rootNavigatorKey.currentContext ?? context;
          if (!targetContext.mounted) return;

          // 2. Close/pop the import sheet if visible
          if (ref.read(isImportSheetVisibleProvider)) {
            Navigator.of(targetContext).pop();
          }

          // 3. Show SnackBar
          final messenger = ScaffoldMessenger.of(targetContext);
          messenger.clearSnackBars();
          messenger.showSnackBar(
            SnackBar(
              content: Text(t.recipeImported),
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: t.openRecipe,
                onPressed: () {
                  final ctx = rootNavigatorKey.currentContext ?? targetContext;
                  GoRouter.of(ctx).push(RouteNames.recipeDetailPath(recipeId));
                },
              ),
            ),
          );

          // 4. Automatically navigate to recipe detail page
          GoRouter.of(
            targetContext,
          ).push(RouteNames.recipeDetailPath(recipeId));
        }
      }
    });

    // Listen for incoming audio/video calls
    ref.listen<AsyncValue<CallSession?>>(incomingCallStreamProvider, (previous, next) {
      final call = next.value;
      if (call != null && call.status == CallStatus.calling) {
        final targetContext = rootNavigatorKey.currentContext ?? context;
        if (!targetContext.mounted) return;

        GoRouter.of(targetContext).push(
          RouteNames.callScreen,
          extra: {
            'callId': call.id,
            'roomId': call.roomId,
            'isCaller': false,
            'receiverName': call.isGroupCall
                ? (call.groupName ?? 'Group Call')
                : call.callerName,
            'receiverAvatarUrl': call.isGroupCall
                ? call.groupAvatarUrl
                : call.callerAvatarUrl,
            'isVideo': call.type == CallType.video,
            'isGroupCall': call.isGroupCall,
          },
        );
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
    final navigationMode = SleraBreakpoints.navigationModeForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final safeIndex = items.isEmpty
        ? 0
        : currentIndex.clamp(0, items.length - 1).toInt();

    if (navigationMode == SleraNavigationMode.bottom) {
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
              extended: navigationMode == SleraNavigationMode.extendedRail,
              labelType: navigationMode == SleraNavigationMode.rail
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
