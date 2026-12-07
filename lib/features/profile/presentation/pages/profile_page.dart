import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/create_content_sheet.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../widgets/profile_collection_highlights.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_plates_tab.dart';
import '../widgets/profile_reposts_tab.dart';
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = SleraBreakpoints.isDesktop(screenWidth);

    if (user == null) {
      if (isDesktop) {
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: authState.isLoading
                ? const Center(child: AppleLoadingIndicator())
                : Center(
                    child: AdaptiveContentWidth(
                      maxWidth: SleraBreakpoints.profileMaxWidth,
                      padding: EdgeInsets.symmetric(
                        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                          screenWidth,
                          compactPadding: AppSpacing.screenPadding,
                        ),
                      ),
                      child: AppEmptyState.empty(
                        isFullPage: true,
                        iconPair: AppIcons.profile,
                        title: t.guestProfileTitle,
                        message: t.guestProfileDescription,
                        action: SleraButton.filled(
                          label: t.guestSignInAction,
                          onPressed: () => context.push(RouteNames.auth),
                        ),
                      ),
                    ),
                  ),
          ),
        );
      }

      return Scaffold(
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverAppBar.large(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(t.profile),
            ),
            if (authState.isLoading)
              const AppleLoadingView(useSliver: true)
            else
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: FloatingNavBar.totalHeight(context),
                ),
                sliver: AppEmptyState.empty(
                  useSliver: true,
                  isFullPage: true,
                  iconPair: AppIcons.profile,
                  title: t.guestProfileTitle,
                  message: t.guestProfileDescription,
                  action: SleraButton.filled(
                    label: t.guestSignInAction,
                    onPressed: () => context.push(RouteNames.auth),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final recipesAsync = ref.watch(userRecipesProvider(user.id));
    final isMini = SleraBreakpoints.classifyWidth(screenWidth).isMini;
    final maxWidth = isDesktop
        ? SleraBreakpoints.profileMaxWidth
        : (profileUsesBoundedContentForWidth(screenWidth)
              ? null
              : double.infinity);
    final navClearance = FloatingNavBar.totalHeight(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : screenWidth;
            final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
              availableWidth,
              compactPadding: AppSpacing.screenPadding,
            );
            final boundedMaxWidth =
                profileUsesBoundedContentForWidth(screenWidth)
                ? SleraBreakpoints.contentMaxWidthForWidth(availableWidth)
                : double.infinity;
            final tabHorizontalPadding =
                boundedMaxWidth.isFinite && availableWidth > boundedMaxWidth
                ? math.max(sidePadding, (availableWidth - boundedMaxWidth) / 2)
                : sidePadding;

            final nestedScrollView = NestedScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                if (isDesktop)
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.lg),
                  )
                else
                  SliverAppBar.large(
                    backgroundColor: ext.bgColor,
                    surfaceTintColor: AppColors.transparent,
                    scrolledUnderElevation: 0,
                    title: Text(t.profile),
                    actionsPadding: EdgeInsetsDirectional.only(
                      end: isMini ? AppSpacing.sm : AppSpacing.screenPadding,
                    ),
                    actions: [
                      SleraIconButton.tonal(
                        appIcon: AppIcons.bookmark,
                        tooltip: t.saved,
                        onPressed: () => context.push(RouteNames.saved),
                      ),
                      SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
                      SleraIconButton.tonal(
                        appIcon: AppIcons.add,
                        tooltip: t.create,
                        onPressed: () => showCreateContentSheet(context, ref),
                      ),
                      SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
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
                      horizontal: isDesktop
                          ? sidePadding
                          : SleraBreakpoints.contentSidePaddingForWidth(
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
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: isDesktop ? AppSpacing.lg : AppSpacing.md,
                  ),
                ),

                // Instagram-style Collection Highlights shelf
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth: maxWidth,
                    child: ProfileCollectionHighlights(
                      userId: user.id,
                      isSelf: true,
                      padding: isDesktop
                          ? EdgeInsets.symmetric(horizontal: sidePadding)
                          : null,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),

                if (isDesktop)
                  SliverToBoxAdapter(
                    child: AdaptiveContentWidth(
                      maxWidth: SleraBreakpoints.profileMaxWidth,
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.borderHairline,
                      ),
                    ),
                  ),

                // Canonical pinned tab bar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: SliverSleraTabBarDelegate(
                    tabController: null,
                    isScrollable: false,
                    maxWidth: isDesktop
                        ? SleraBreakpoints.profileMaxWidth
                        : null,
                    desktopAlignment: Alignment.center,
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? sidePadding : tabHorizontalPadding,
                    ),
                    items: [
                      SleraTabItem(
                        value: 0,
                        label: t.recipes,
                        iconPair: AppIcons.recipes,
                      ),
                      SleraTabItem(
                        value: 1,
                        label: t.plates,
                        iconPair: AppIcons.cook,
                      ),
                      SleraTabItem(
                        value: 2,
                        label: t.reposts,
                        iconPair: AppIcons.repost,
                      ),
                    ],
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  UserRecipeListTab(
                    userId: user.id,
                    bottomPadding: navClearance,
                  ),
                  ProfilePlatesTab(userId: user.id, isSelf: true),
                  ProfileRepostsTab(
                    userId: user.id,
                    userDisplayName: user.displayName,
                  ),
                ],
              ),
            );

            return isDesktop
                ? SafeArea(bottom: false, child: nestedScrollView)
                : nestedScrollView;
          },
        ),
      ),
    );
  }
}
