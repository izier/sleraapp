import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_posts_tab.dart';
import '../widgets/profile_saved_recipes_tab.dart';
import '../widgets/profile_user_recipes_tab.dart';

export '../widgets/profile_user_recipes_tab.dart' show profileUsesBoundedContentForWidth;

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
                        icon: CupertinoIcons.person_crop_circle_badge_exclam,
                        title: t.notAuthenticated,
                      ),
              ),
            ),
          ],
        ),
      );
    }

    final recipesAsync = ref.watch(userRecipesProvider(user.id));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.profile),
              actions: [
                PopupMenuButton<String>(
                  tooltip: t.create,
                  icon: const Icon(CupertinoIcons.plus_circle),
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
                          const Icon(CupertinoIcons.book, size: 18),
                          const SizedBox(width: 8),
                          Text(t.createRecipe),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'bite',
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons.play_rectangle, size: 18),
                          const SizedBox(width: 8),
                          Text(t.uploadBite),
                        ],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: t.settings,
                  onPressed: () => context.push(RouteNames.profileMenu),
                  icon: const Icon(CupertinoIcons.line_horizontal_3),
                ),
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
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverTabBarDelegate(
                tabController: null,
                tabs: [
                  Tab(text: t.posts),
                  Tab(text: t.saved),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              ProfilePostsTab(userId: user.id),
              const SavedRecipeListTab(),
            ],
          ),
        ),
      ),
    );
  }
}
