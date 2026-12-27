import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/app_settings_provider.dart';
import '../../../shared/widgets/ds/slera_ds.dart';
import '../../theme/app_theme_extension.dart';
import '../../theme/tokens/app_colors.dart';
import '../../theme/tokens/app_icons.dart';
import '../../theme/tokens/app_radius.dart';
import '../../theme/tokens/app_spacing.dart';
import '../../theme/tokens/app_typography.dart';
import '../../../shared/utils/auth_action_guard.dart';
import '../../../shared/widgets/layout/slera_grouped_section.dart';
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
        final isImported =
            job.importedRecipeId != null && job.importedRecipeId!.isNotEmpty;
        final isSuccess =
            job.status == RecipeImportStatus.imported ||
            job.reusedExistingRecipe == true ||
            isImported;

        if (job.allParsedRecipes.length > 1) {
          if (isSuccess &&
              isImported &&
              !ref.read(isImportSheetVisibleProvider)) {
            final recipeId = job.importedRecipeId!;
            final importedCount = job.allImportedRecipeIds.isNotEmpty
                ? job.allImportedRecipeIds.length
                : job.allParsedRecipes.length;
            final targetContext = rootNavigatorKey.currentContext ?? context;
            if (!targetContext.mounted) return;
            await ref.read(recipeParserControllerProvider.notifier).reset();
            if (!targetContext.mounted) return;
            SleraToast.success(
              targetContext,
              t.importedRecipesCount(importedCount),
              duration: const Duration(seconds: 5),
              actionLabel: t.openRecipe,
              openRoute: RouteNames.recipeDetailPath(recipeId),
            );
          }
          return;
        }

        if (isSuccess && isImported) {
          final recipeId = job.importedRecipeId!;
          final targetContext = rootNavigatorKey.currentContext ?? context;
          if (!targetContext.mounted) return;
          final navigator = Navigator.of(targetContext);

          // 1. Reset the controller state to clear the active job
          await ref.read(recipeParserControllerProvider.notifier).reset();
          if (!targetContext.mounted) return;

          // 2. Close/pop the import sheet if visible
          if (ref.read(isImportSheetVisibleProvider) && navigator.canPop()) {
            navigator.pop();
          }

          // 3. Show SleraToast with openable recipe context (no forced redirect)
          SleraToast.success(
            targetContext,
            t.recipeImported,
            duration: const Duration(seconds: 6),
            actionLabel: t.openRecipe,
            openRoute: RouteNames.recipeDetailPath(recipeId),
          );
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
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final notificationCount = ref.watch(notificationCountProvider);
    final unreadNotificationsCount = ref.watch(
      unreadNotificationsCountProvider,
    );
    final unreadChatsCount = ref.watch(unreadChatsCountProvider);
    final isGuest = ref.watch(
      authStateProvider.select((s) => s.asData?.value?.isGuest ?? false),
    );
    final ext = AppThemeExtension.of(context);
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    final wrappedBody = isGuest
        ? Column(
            children: [
              SafeArea(
                bottom: false,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ext.surfaceElevatedColor,
                    border: Border(
                      bottom: BorderSide(
                        color: ext.borderHairline,
                        width: 0.75,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isCompact ? t.guestBannerShort : t.guestBannerFull,
                            style: AppTypography.footnote.copyWith(
                              color: ext.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SleraButton.filled(
                          label: t.guestSaveProgressCta,
                          size: SleraButtonSize.small,
                          onPressed: () => context.push(
                            '${RouteNames.auth}?mode=register&reason=banner',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: body),
            ],
          )
        : body;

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
      isDark: Theme.of(context).brightness == Brightness.dark,
      onToggleTheme: () {
        final isCurrentlyDark =
            Theme.of(context).brightness == Brightness.dark;
        settingsNotifier.setThemeMode(
          isCurrentlyDark ? ThemeMode.light : ThemeMode.dark,
        );
      },
      languageCode: settings.locale.languageCode,
      onChangeLanguage: (code) => settingsNotifier.setLocale(Locale(code)),
      body: wrappedBody,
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

String _shellBranchLocationForIndex(int index) {
  return switch (index) {
    0 => RouteNames.home,
    1 => RouteNames.kitchen,
    2 => RouteNames.activity,
    3 => RouteNames.profile,
    _ => RouteNames.home,
  };
}

/// Persistent sidebar shell for deep-linked public/detail routes (`/recipe/:id`,
/// `/:slug`, `/profile/:userId`, `/list/:id`, `/collection/:id`) on tablet and
/// desktop so cold-loaded URLs always expose full app navigation.
class SleraDeepLinkShell extends ConsumerWidget {
  const SleraDeepLinkShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationMode = SleraBreakpoints.navigationModeForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final isGuest = ref.watch(
      authStateProvider.select((s) => s.asData?.value?.isGuest ?? false),
    );
    final isSignedIn = ref.watch(
      authStateProvider.select((s) => s.asData?.value != null),
    );
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final isCompact = MediaQuery.sizeOf(context).width < 600;

    final bodyWithGuestBanner = isGuest
        ? Column(
            children: [
              SafeArea(
                bottom: false,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ext.surfaceElevatedColor,
                    border: Border(
                      bottom: BorderSide(
                        color: ext.borderHairline,
                        width: 0.75,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isCompact ? t.guestBannerShort : t.guestBannerFull,
                            style: AppTypography.footnote.copyWith(
                              color: ext.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SleraButton.filled(
                          label: t.guestSaveProgressCta,
                          size: SleraButtonSize.small,
                          onPressed: () => context.push(
                            '${RouteNames.auth}?mode=register&reason=banner',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: child),
            ],
          )
        : child;

    if (navigationMode == SleraNavigationMode.bottom) {
      return bodyWithGuestBanner;
    }

    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final notificationCount = ref.watch(notificationCountProvider);
    final unreadNotificationsCount = ref.watch(
      unreadNotificationsCountProvider,
    );
    final unreadChatsCount = ref.watch(unreadChatsCountProvider);
    final isExtended = navigationMode == SleraNavigationMode.extendedRail;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: isDark ? ext.bgColor : ext.bgGrouped,
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
              child: RepaintBoundary(
                child: SleraSidebarNav(
                  isExtended: isExtended,
                  ext: ext,
                  items: appShellNavigationItems(
                    t: t,
                    notificationCount: isSignedIn ? notificationCount : 0,
                  ),
                  currentIndex: -1,
                  onSelectNav: (idx) {
                    if (!isSignedIn) {
                      if (idx == 0) {
                        context.go(RouteNames.landing);
                      } else {
                        context.push(RouteNames.auth);
                      }
                      return;
                    }
                    context.go(_shellBranchLocationForIndex(idx));
                  },
                  brandTitle: t.appName,
                  onSearchTap: () => GoRouter.of(context).push(RouteNames.search),
                  searchTooltip: t.searchTitle,
                  onNotificationsTap: isSignedIn
                      ? () => GoRouter.of(context).pushNamed('notifications')
                      : null,
                  notificationsTooltip: t.notifications,
                  unreadNotificationsCount:
                      isSignedIn ? unreadNotificationsCount : 0,
                  onChatTap: isSignedIn
                      ? () => GoRouter.of(context).push(RouteNames.chat)
                      : null,
                  chatTooltip: t.chat,
                  unreadChatsCount: isSignedIn ? unreadChatsCount : 0,
                  onCreateTap: isSignedIn
                      ? () {
                          if (!requireSignedInUser(context, ref)) return;
                          showCreateContentSheet(context, ref);
                        }
                      : null,
                  createLabel: t.create,
                  isDark: isDark,
                  onToggleTheme: () => settingsNotifier.setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  ),
                  languageCode: settings.locale.languageCode,
                  onChangeLanguage: (code) =>
                      settingsNotifier.setLocale(Locale(code)),
                ),
              ),
            ),
          ),
          Expanded(child: RepaintBoundary(child: bodyWithGuestBanner)),
        ],
      ),
    );
  }
}

/// Compact mobile navigation menu button placed on deep-linked recipe/profile
/// pages when rendered outside the bottom-tab shell.
class SleraNavigationMenuButton extends ConsumerWidget {
  const SleraNavigationMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    return SleraIconButton.tonal(
      appIcon: AppIcons.list,
      tooltip: t.navigationMenu,
      onPressed: () => _showNavigationMenu(context, ref, t),
    );
  }

  Future<void> _showNavigationMenu(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    final user = ref.read(authStateProvider).asData?.value;
    final isSignedIn = user != null;
    final isGuest = user?.isGuest == true;

    return AppBottomSheet.show<void>(
      context: context,
      title: t.navigationMenu,
      scrollable: false,
      child: Builder(
        builder: (sheetContext) => SleraGroupedSection(
          children: isSignedIn
              ? [
                  SleraListTile(
                    leadingIcon: AppIcons.home,
                    title: t.home,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(RouteNames.home);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.kitchen,
                    title: t.kitchen,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(RouteNames.kitchen);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.activity,
                    title: t.activity,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(RouteNames.activity);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.profile,
                    title: t.profile,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(RouteNames.profile);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.search,
                    title: t.searchTitle,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(RouteNames.search);
                    },
                  ),
                  if (isGuest)
                    SleraListTile(
                      leadingIcon: AppIcons.verifiedSeal,
                      title: t.guestSaveProgressCta,
                      subtitle: t.guestBannerShort,
                      showChevron: true,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        context.push(
                          '${RouteNames.auth}?mode=register&reason=banner',
                        );
                      },
                    ),
                ]
              : [
                  SleraListTile(
                    leadingIcon: AppIcons.home,
                    title: t.backToHome,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.go(RouteNames.landing);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.profile,
                    title: t.login,
                    showChevron: true,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(RouteNames.auth);
                    },
                  ),
                  SleraListTile(
                    leadingIcon: AppIcons.cook,
                    title: t.continueAsGuest,
                    showChevron: true,
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      final ok = await ref
                          .read(authStateProvider.notifier)
                          .continueAsGuest();
                      if (ok && context.mounted) {
                        context.go(RouteNames.home);
                      }
                    },
                  ),
                ],
        ),
      ),
    );
  }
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
    this.isDark = false,
    this.onToggleTheme,
    this.languageCode = 'id',
    this.onChangeLanguage,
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
  final bool isDark;
  final VoidCallback? onToggleTheme;
  final String languageCode;
  final ValueChanged<String>? onChangeLanguage;

  @override
  Widget build(BuildContext context) {
    final navigationMode = SleraBreakpoints.navigationModeForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final safeIndex = items.isEmpty
        ? 0
        : (currentIndex < 0
              ? -1
              : currentIndex.clamp(0, items.length - 1).toInt());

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

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: isDark ? ext.bgColor : ext.bgGrouped,
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
              child: RepaintBoundary(
                child: SleraSidebarNav(
                  isExtended: isExtended,
                  ext: ext,
                  items: items,
                  currentIndex: safeIndex,
                  onSelectNav: onTap,
                  brandTitle: brandTitle,
                  onSearchTap: onSearchTap,
                  searchTooltip: searchTooltip,
                  onNotificationsTap: onNotificationsTap,
                  notificationsTooltip: notificationsTooltip,
                  unreadNotificationsCount: unreadNotificationsCount,
                  onChatTap: onChatTap,
                  chatTooltip: chatTooltip,
                  unreadChatsCount: unreadChatsCount,
                  onCreateTap: onCreateTap,
                  createLabel: createLabel,
                  isDark: isDark,
                  onToggleTheme: onToggleTheme,
                  languageCode: languageCode,
                  onChangeLanguage: onChangeLanguage,
                ),
              ),
            ),
          ),
          Expanded(child: RepaintBoundary(child: body)),
        ],
      ),
    );
  }
}

/// Unified desktop (252px) & tablet (76px) sidebar so all nav & utility rows
/// share 44px height, 20px Slera icons, 14.5px typography, and pill indicators.
class SleraSidebarNav extends StatelessWidget {
  const SleraSidebarNav({
    super.key,
    required this.isExtended,
    required this.ext,
    required this.items,
    required this.currentIndex,
    required this.onSelectNav,
    this.brandTitle,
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
    this.isDark = false,
    this.onToggleTheme,
    this.languageCode = 'id',
    this.onChangeLanguage,
  });

  final bool isExtended;
  final AppThemeExtension ext;
  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelectNav;
  final String? brandTitle;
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
  final bool isDark;
  final VoidCallback? onToggleTheme;
  final String languageCode;
  final ValueChanged<String>? onChangeLanguage;

  @override
  Widget build(BuildContext context) {
    final resolvedSearchLabel = searchTooltip ?? 'Search';
    final resolvedNotificationsLabel = notificationsTooltip ?? 'Notifications';
    final resolvedChatLabel = chatTooltip ?? 'Chat';
    final resolvedCreateLabel = createLabel ?? 'Create';
    final sidebarWidth = isExtended ? 252.0 : 76.0;
    final horizontalInset = isExtended ? AppSpacing.md : AppSpacing.sm;
    final hasFooterControls = onToggleTheme != null || onChangeLanguage != null;

    return SleraLiquidGlass(
      width: sidebarWidth,
      borderRadius: BorderRadius.circular(24),
      padding: EdgeInsets.fromLTRB(
        horizontalInset,
        AppSpacing.md,
        horizontalInset,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: isExtended
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isExtended ? AppSpacing.xs6 : 0,
            ),
            child: SleraBrandMark(
              size: SleraBrandSize.sm,
              showWordmark: isExtended,
            ),
          ),
          if (onSearchTap != null) ...[
            const SizedBox(height: AppSpacing.md),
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
                      height: 44,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.base,
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.search,
                              size: AppIconSize.control,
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
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: SingleChildScrollView(
              physics: kIsWeb
                  ? const ClampingScrollPhysics()
                  : const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: isExtended
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.center,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.xs),
                    _SidebarMenuRow(
                      iconWidget: i == currentIndex
                          ? items[i].activeIcon
                          : items[i].icon,
                      label: items[i].label ?? '',
                      selected: i == currentIndex,
                      isExtended: isExtended,
                      ext: ext,
                      onTap: () => onSelectNav(i),
                    ),
                  ],
                  if (onNotificationsTap != null ||
                      onChatTap != null ||
                      onCreateTap != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Divider(height: 1, thickness: 0.5, color: ext.dividerColor),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (onNotificationsTap != null) ...[
                    _SidebarMenuRow(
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
                    _SidebarMenuRow(
                      appIcon: AppIcons.chat,
                      label: resolvedChatLabel,
                      badgeCount: unreadChatsCount,
                      isExtended: isExtended,
                      ext: ext,
                      onTap: onChatTap!,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  if (onCreateTap != null) ...[
                    if (isExtended)
                      SleraButton.filled(
                        width: sidebarWidth - (horizontalInset * 2),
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
                ],
              ),
            ),
          ),
          if (hasFooterControls) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, thickness: 0.5, color: ext.dividerColor),
            const SizedBox(height: AppSpacing.sm),
            if (isExtended)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (onToggleTheme != null)
                    SleraIconButton.tonal(
                      appIcon: isDark ? AppIcons.sun : AppIcons.moon,
                      size: SleraIconButtonSize.medium,
                      onPressed: onToggleTheme,
                    ),
                  if (onChangeLanguage != null)
                    SleraSegmentedControl<String>(
                      compact: true,
                      value: languageCode == 'id' ? 'id' : 'en',
                      onChanged: onChangeLanguage!,
                      options: const [
                        SleraSegmentedOption(value: 'id', label: 'ID'),
                        SleraSegmentedOption(value: 'en', label: 'EN'),
                      ],
                    ),
                ],
              )
            else if (onToggleTheme != null)
              SleraIconButton.tonal(
                appIcon: isDark ? AppIcons.sun : AppIcons.moon,
                size: SleraIconButtonSize.medium,
                onPressed: onToggleTheme,
              ),
          ],
        ],
      ),
    );
  }
}

class _SidebarMenuRow extends StatelessWidget {
  const _SidebarMenuRow({
    this.appIcon,
    this.iconWidget,
    required this.label,
    this.selected = false,
    this.badgeCount = 0,
    required this.isExtended,
    required this.ext,
    required this.onTap,
  });

  final AppIconPair? appIcon;
  final Widget? iconWidget;
  final String label;
  final bool selected;
  final int badgeCount;
  final bool isExtended;
  final AppThemeExtension ext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? ext.primaryText : ext.textSecondary;
    final resolvedIcon =
        iconWidget ??
        AppIcon(
          appIcon!,
          selected: selected,
          size: AppIconSize.control,
          color: fgColor,
        );

    final Widget themedIcon = IconTheme(
      data: IconThemeData(size: AppIconSize.control, color: fgColor),
      child: badgeCount > 0
          ? Badge.count(count: badgeCount, child: resolvedIcon)
          : resolvedIcon,
    );

    if (!isExtended) {
      return Tooltip(
        message: label,
        child: Material(
          color: selected ? ext.tonalBg : AppColors.transparent,
          shape: CircleBorder(
            side: selected
                ? BorderSide(color: ext.tonalBorder, width: 1)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox.square(
              dimension: 44,
              child: Center(child: themedIcon),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? ext.tonalBg : AppColors.transparent,
        shape: SleraShapes.pill(
          side: selected
              ? BorderSide(color: ext.tonalBorder, width: 1)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  themedIcon,
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        fontSize: 14.5,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: fgColor,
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
