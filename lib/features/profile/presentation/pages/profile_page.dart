import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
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
import '../../../../shared/widgets/menus/slera_menu_item.dart';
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
    final ext = AppThemeExtension.of(context);
    final authState = ref.watch(authStateProvider);
    final user = authState.value;

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = profileUsesBoundedContentForWidth(screenWidth)
        ? null
        : double.infinity;

    return DefaultTabController(
      length: showBites ? 3 : 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar.large(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(t.profile),
              actions: [
                SleraIconButton.tonal(
                  appIcon: AppIcons.bookmark,
                  tooltip: t.saved,
                  onPressed: () => context.push(RouteNames.saved),
                ),
                const SizedBox(width: AppSpacing.sm),
                SleraHeaderPopupButton<String>(
                  tooltip: t.create,
                  appIcon: AppIcons.addCircle,
                  onSelected: (val) {
                    if (val == 'recipe') {
                      context.push(RouteNames.recipeEditor);
                    } else if (val == 'bite') {
                      context.push(RouteNames.bitesUpload);
                    }
                  },
                  itemBuilder: (context) => [
                    SleraPopupMenuItem<String>(
                      value: 'recipe',
                      text: t.createRecipe,
                      appIcon: AppIcons.recipes,
                    ),
                    if (canUploadBite)
                      SleraPopupMenuItem<String>(
                        value: 'bite',
                        text: t.uploadBite,
                        appIcon: AppIcons.video,
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.sm),
                SleraIconButton.tonal(
                  appIcon: AppIcons.list,
                  tooltip: t.settings,
                  onPressed: () => context.push(RouteNames.profileMenu),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth: maxWidth,
                padding: EdgeInsets.symmetric(
                  horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                    screenWidth,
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
              child: AdaptiveContentWidth(
                maxWidth: maxWidth,
                child: ProfileCollectionHighlights(
                  userId: user.id,
                  isSelf: true,
                ),
              ),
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
