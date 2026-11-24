import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../theme/tokens/app_icons.dart';
import '../../theme/tokens/app_spacing.dart';
import '../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../features/recipe_parser/domain/entities/recipe_import_job.dart';
import '../../../shared/widgets/feedback/slera_toast.dart';
import '../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../services/firebase/notification_service.dart';
import '../../router/app_router.dart';
import '../../router/route_names.dart';
import '../../../services/audio/sound_service.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;

    // Listen for parser job completion to notify user and auto-navigate
    ref.listen<AsyncValue<RecipeImportJob?>>(recipeParserControllerProvider, (
      previous,
      next,
    ) async {
      if (next.hasValue && next.value != null) {
        final job = next.value!;
        if (job.allParsedRecipes.length > 1) return;
        final isImported =
            job.importedRecipeId != null && job.importedRecipeId!.isNotEmpty;
        final isSuccess =
            job.status == RecipeImportStatus.imported ||
            job.reusedExistingRecipe == true ||
            isImported;

        if (isSuccess && isImported) {
          final recipeId = job.importedRecipeId!;
          final targetContext = rootNavigatorKey.currentContext ?? context;
          if (!targetContext.mounted) return;
          final router = GoRouter.of(targetContext);
          final navigator = Navigator.of(targetContext);

          // 1. Reset the controller state to clear the active job
          await ref.read(recipeParserControllerProvider.notifier).reset();
          if (!targetContext.mounted) return;

          // 2. Close/pop the import sheet if visible
          if (ref.read(isImportSheetVisibleProvider) && navigator.canPop()) {
            navigator.pop();
          }

          // 3. Show SleraToast with openable recipe context
          SleraToast.success(
            targetContext,
            t.recipeImported,
            duration: const Duration(seconds: 5),
            actionLabel: t.openRecipe,
            openRoute: RouteNames.recipeDetailPath(recipeId),
          );

          // 4. Automatically navigate to recipe detail page
          router.push(RouteNames.recipeDetailPath(recipeId));
        }
      }
    });

    // Listen for incoming chat messages across all rooms to play receive sound when outside active room
    ref.listen<AsyncValue<List<ChatRoom>>>(chatRoomsProvider, (previous, next) {
      final prevRooms = previous?.value;
      final nextRooms = next.value;
      if (prevRooms == null || nextRooms == null) return;

      final currentUser = ref.read(authStateProvider).value;
      if (currentUser == null) return;

      final activeRoomId = ref.read(activeChatRoomIdProvider);
      final prevById = {for (final r in prevRooms) r.id: r};

      for (final nextRoom in nextRooms) {
        if (nextRoom.id == activeRoomId) continue;
        if (nextRoom.isMutedFor(currentUser.id)) continue;

        final prevRoom = prevById[nextRoom.id];
        final prevUnread = prevRoom?.unreadCountFor(currentUser.id) ?? 0;
        final nextUnread = nextRoom.unreadCountFor(currentUser.id);

        if (nextUnread > prevUnread) {
          ref
              .read(soundServiceProvider)
              .play(SleraSound.messageReceived, haptic: SleraHaptic.light);
          break;
        }
      }
    });

    return _AppShellNavContainer(
      currentIndex: navigationShell.currentIndex,
      onTap: _onTap,
      body: navigationShell,
    );
  }
}

class _AppShellNavContainer extends ConsumerWidget {
  const _AppShellNavContainer({
    required this.currentIndex,
    required this.onTap,
    required this.body,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final notificationCount = ref.watch(notificationCountProvider);

    return AppShellNavigationFrame(
      currentIndex: currentIndex,
      onTap: onTap,
      items: appShellNavigationItems(
        t: t,
        notificationCount: notificationCount,
      ),
      onSearchTap: () => GoRouter.of(context).push(RouteNames.search),
      searchTooltip: t.searchTitle,
      body: body,
    );
  }
}

List<BottomNavigationBarItem> appShellNavigationItems({
  required AppLocalizations t,
  required int notificationCount,
}) {
  return [
    BottomNavigationBarItem(
      icon: const AppIcon(AppIcons.home),
      activeIcon: const AppIcon(AppIcons.home, selected: true),
      label: t.home,
    ),
    BottomNavigationBarItem(
      icon: const AppIcon(AppIcons.kitchen),
      activeIcon: const AppIcon(AppIcons.kitchen, selected: true),
      label: t.kitchen,
    ),
    BottomNavigationBarItem(
      icon: Badge.count(
        count: notificationCount,
        isLabelVisible: notificationCount > 0,
        child: const AppIcon(AppIcons.activity),
      ),
      activeIcon: Badge.count(
        count: notificationCount,
        isLabelVisible: notificationCount > 0,
        child: const AppIcon(AppIcons.activity, selected: true),
      ),
      label: t.activity,
    ),
    BottomNavigationBarItem(
      icon: const AppIcon(AppIcons.profile),
      activeIcon: const AppIcon(AppIcons.profile, selected: true),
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
    this.onSearchTap,
    this.searchTooltip,
  });

  final Widget body;
  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onSearchTap;
  final String? searchTooltip;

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
          onSearchTap: onSearchTap,
          searchTooltip: searchTooltip,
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
              leading: onSearchTap != null
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SleraIconButton.tonal(
                        appIcon: AppIcons.search,
                        tooltip: searchTooltip ?? 'Search',
                        onPressed: onSearchTap,
                      ),
                    )
                  : null,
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
