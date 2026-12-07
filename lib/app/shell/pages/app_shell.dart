import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../theme/app_theme_extension.dart';
import '../../theme/tokens/app_colors.dart';
import '../../theme/tokens/app_icons.dart';
import '../../theme/tokens/app_radius.dart';
import '../../theme/tokens/app_spacing.dart';
import '../../theme/tokens/app_typography.dart';
import '../../../shared/utils/auth_action_guard.dart';
import '../../../shared/widgets/buttons/slera_button.dart';
import '../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../shared/widgets/modals/create_content_sheet.dart';
import '../../../features/activity/presentation/providers/notification_provider.dart';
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
    final unreadNotificationsCount = ref.watch(
      unreadNotificationsCountProvider,
    );
    final unreadChatsCount = ref.watch(unreadChatsCountProvider);

    return AppShellNavigationFrame(
      currentIndex: currentIndex,
      onTap: onTap,
      items: appShellNavigationItems(
        t: t,
        notificationCount: notificationCount,
      ),
      onSearchTap: () => GoRouter.of(context).push(RouteNames.search),
      searchTooltip: t.searchTitle,
      onNotificationsTap: () {
        if (!requireSignedInUser(context, ref)) return;
        GoRouter.of(context).pushNamed('notifications');
      },
      notificationsTooltip: t.notifications,
      unreadNotificationsCount: unreadNotificationsCount,
      onChatTap: () => GoRouter.of(context).push(RouteNames.chat),
      chatTooltip: t.chat,
      unreadChatsCount: unreadChatsCount,
      onCreateTap: () {
        if (!requireSignedInUser(context, ref)) return;
        showCreateContentSheet(context, ref);
      },
      createLabel: t.create,
      brandTitle: t.appName,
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
    this.onNotificationsTap,
    this.notificationsTooltip,
    this.unreadNotificationsCount = 0,
    this.onChatTap,
    this.chatTooltip,
    this.unreadChatsCount = 0,
    this.onCreateTap,
    this.createLabel,
    this.brandTitle,
  });

  final Widget body;
  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onSearchTap;
  final String? searchTooltip;
  final VoidCallback? onNotificationsTap;
  final String? notificationsTooltip;
  final int unreadNotificationsCount;
  final VoidCallback? onChatTap;
  final String? chatTooltip;
  final int unreadChatsCount;
  final VoidCallback? onCreateTap;
  final String? createLabel;
  final String? brandTitle;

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

    final ext = AppThemeExtension.of(context);
    final isExtended = navigationMode == SleraNavigationMode.extendedRail;
    final slotWidth = isExtended ? 212.0 : 56.0;
    final hasTrailing =
        onNotificationsTap != null || onChatTap != null || onCreateTap != null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: NavigationRail(
              selectedIndex: safeIndex,
              extended: isExtended,
              minWidth: 80.0,
              minExtendedWidth: 244.0,
              backgroundColor: ext.cardColor,
              useIndicator: true,
              indicatorColor: ext.tonalBg,
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.selected,
              leading: _buildRailLeading(
                ext: ext,
                isExtended: isExtended,
                slotWidth: slotWidth,
              ),
              trailing: hasTrailing
                  ? _buildRailTrailing(
                      ext: ext,
                      isExtended: isExtended,
                      slotWidth: slotWidth,
                    )
                  : null,
              onDestinationSelected: onTap,
              destinations: items.map(_railDestinationForItem).toList(),
            ),
          ),
          VerticalDivider(width: 1, thickness: 0.5, color: ext.borderHairline),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildRailLeading({
    required AppThemeExtension ext,
    required bool isExtended,
    required double slotWidth,
  }) {
    final resolvedBrandTitle = brandTitle ?? AppConstants.appName;
    final resolvedSearchLabel = searchTooltip ?? 'Search';
    final logo = ClipRRect(
      borderRadius: AppRadius.xsRadius,
      child: Image.asset(
        AppConstants.logo,
        width: 28,
        height: 28,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const AppIcon(
          AppIcons.cook,
          size: AppIconSize.nav,
          color: AppColors.primary,
        ),
      ),
    );

    return SizedBox(
      width: slotWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isExtended
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.xs),
          if (isExtended)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  logo,
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      resolvedBrandTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title3Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Center(child: logo),
          if (onSearchTap != null) ...[
            const SizedBox(height: AppSpacing.sm),
            if (isExtended)
              Tooltip(
                message: resolvedSearchLabel,
                child: Material(
                  color: ext.surfaceAltColor,
                  shape: SleraShapes.pill(
                    side: BorderSide(color: ext.borderHairline, width: 0.6),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onSearchTap,
                    customBorder: const StadiumBorder(),
                    child: SizedBox(
                      height: 40,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.base,
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.search,
                              size: AppIconSize.inline,
                              color: ext.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                resolvedSearchLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadline.copyWith(
                                  color: ext.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              SleraIconButton.tonal(
                appIcon: AppIcons.search,
                size: SleraIconButtonSize.medium,
                tooltip: resolvedSearchLabel,
                onPressed: onSearchTap,
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _buildRailTrailing({
    required AppThemeExtension ext,
    required bool isExtended,
    required double slotWidth,
  }) {
    final resolvedNotificationsLabel = notificationsTooltip ?? 'Notifications';
    final resolvedChatLabel = chatTooltip ?? 'Chat';
    final resolvedCreateLabel = createLabel ?? 'Create';

    return SizedBox(
      width: slotWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: isExtended
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, thickness: 0.5, color: ext.dividerColor),
          const SizedBox(height: AppSpacing.sm),
          if (onNotificationsTap != null) ...[
            _RailShortcutButton(
              appIcon: AppIcons.bell,
              label: resolvedNotificationsLabel,
              badgeCount: unreadNotificationsCount,
              isExtended: isExtended,
              ext: ext,
              onTap: onNotificationsTap!,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (onChatTap != null) ...[
            _RailShortcutButton(
              appIcon: AppIcons.chat,
              label: resolvedChatLabel,
              badgeCount: unreadChatsCount,
              isExtended: isExtended,
              ext: ext,
              onTap: onChatTap!,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (onCreateTap != null) ...[
            const SizedBox(height: AppSpacing.xs),
            if (isExtended)
              SleraButton.filled(
                width: slotWidth,
                size: SleraButtonSize.regular,
                icon: const AppIcon(AppIcons.add),
                label: resolvedCreateLabel,
                onPressed: onCreateTap,
              )
            else
              SleraIconButton.filled(
                appIcon: AppIcons.add,
                size: SleraIconButtonSize.medium,
                tooltip: resolvedCreateLabel,
                onPressed: onCreateTap,
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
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

class _RailShortcutButton extends StatelessWidget {
  const _RailShortcutButton({
    required this.appIcon,
    required this.label,
    required this.badgeCount,
    required this.isExtended,
    required this.ext,
    required this.onTap,
  });

  final AppIconPair appIcon;
  final String label;
  final int badgeCount;
  final bool isExtended;
  final AppThemeExtension ext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!isExtended) {
      return Badge.count(
        count: badgeCount,
        isLabelVisible: badgeCount > 0,
        offset: const Offset(-2, 2),
        child: SleraIconButton.ghost(
          appIcon: appIcon,
          size: SleraIconButtonSize.small,
          tooltip: label,
          onPressed: onTap,
        ),
      );
    }

    return Tooltip(
      message: label,
      child: Material(
        color: AppColors.transparent,
        borderRadius: AppRadius.smRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.smRadius,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
              child: Row(
                children: [
                  Badge.count(
                    count: badgeCount,
                    isLabelVisible: badgeCount > 0,
                    child: AppIcon(
                      appIcon,
                      size: AppIconSize.control,
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
