import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../widgets/profile_collection_highlights.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_reposts_tab.dart';
import '../widgets/profile_user_bites_tab.dart';
import '../widgets/profile_user_recipes_tab.dart';

export '../widgets/profile_user_recipes_tab.dart'
    show profileUsesBoundedContentForWidth;

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.profile),
            ),
            SliverFillRemaining(
              child: Center(
                child: authState.isLoading
                    ? const AppleLoadingIndicator()
                    : AppEmptyState(
                        isFullPage: true,
                        iconPair: AppIcons.profile,
                        title: t.browseAsGuest,
                        message: t.guestProfileDescription,
                        action: SleraButton.filled(
                          label: t.guestSignInAction,
                          onPressed: () => context.push(RouteNames.auth),
                        ),
                      ),
              ),
            ),
          ],
        ),
      );
    }

    final recipesAsync = ref.watch(userRecipesProvider(user.id));
    final showBites = ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.bitesVideoFeed),
    );
    final canUploadBite = ref.watch(
      isFeatureGloballyEnabledProvider(AppFeature.bitesUpload),
    );

    return DefaultTabController(
      length: showBites ? 3 : 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.profile),
              actions: [
                SleraIconButton.ghost(
                  appIcon: AppIcons.bookmark,
                  tooltip: t.saved,
                  onPressed: () => context.push(RouteNames.saved),
                ),
                const SizedBox(width: AppSpacing.xs),
                PopupMenuButton<String>(
                  tooltip: t.create,
                  icon: const AppIcon(
                    AppIcons.addCircle,
                    size: AppIconSize.nav,
                  ),
                  onSelected: (val) {
                    if (val == 'recipe') {
                      context.push(RouteNames.recipeEditor);
                    } else if (val == 'bite') {
                      context.push(RouteNames.bitesUpload);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'recipe',
                      child: Row(
                        children: [
                          const AppIcon(
                            AppIcons.recipes,
                            size: AppIconSize.control,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(t.createRecipe),
                        ],
                      ),
                    ),
                    if (canUploadBite)
                      PopupMenuItem(
                        value: 'bite',
                        child: Row(
                          children: [
                            const AppIcon(
                              AppIcons.video,
                              size: AppIconSize.control,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(t.uploadBite),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.xs),
                SleraIconButton.ghost(
                  appIcon: AppIcons.list,
                  tooltip: t.settings,
                  onPressed: () => context.push(RouteNames.profileMenu),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth:
                    profileUsesBoundedContentForWidth(
                      MediaQuery.sizeOf(context).width,
                    )
                    ? null
                    : double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                ),
                child: ProfileHeader(
                  user: user,
                  recipeCount: recipesAsync.value?.length ?? 0,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),

            // Instagram-style Collection Highlights shelf
            SliverToBoxAdapter(
              child: ProfileCollectionHighlights(userId: user.id, isSelf: true),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),

            // Canonical pinned tab bar
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverSleraTabBarDelegate(
                tabController: null,
                isScrollable: false,
                items: [
                  SleraTabItem(
                    value: 0,
                    label: t.recipes,
                    iconPair: AppIcons.recipes,
                  ),
                  if (showBites)
                    SleraTabItem(
                      value: 1,
                      label: t.bites,
                      iconPair: AppIcons.video,
                    ),
                  SleraTabItem(
                    value: showBites ? 2 : 1,
                    label: t.reposts,
                    iconPair: AppIcons.repost,
                  ),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              UserRecipeListTab(userId: user.id),
              if (showBites) UserBitesListTab(userId: user.id),
              ProfileRepostsTab(
                userId: user.id,
                userDisplayName: user.displayName,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
