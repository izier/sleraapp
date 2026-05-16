import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../providers/social_provider.dart';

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
                    : AppStatePanel(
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
                IconButton(
                  tooltip: t.settings,
                  onPressed: () => context.push(RouteNames.profileMenu),
                  icon: const Icon(CupertinoIcons.line_horizontal_3),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              sliver: SliverToBoxAdapter(
                child: _ProfileHeader(
                  user: user,
                  recipeCount: recipesAsync.value?.length ?? 0,
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverTabBarDelegate(
                tabController: null, // DefaultTabController handles it
                tabs: [
                  Tab(text: t.statRecipes),
                  Tab(text: t.savedRecipes),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _UserRecipeList(userId: user.id),
              _SavedRecipeList(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserRecipeList extends ConsumerWidget {
  const _UserRecipeList({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(userRecipesProvider(userId));
    final t = AppLocalizations.of(context)!;

    return recipesAsync.when(
      data: (recipes) => RefreshIndicator.adaptive(
        onRefresh: () async => ref.refresh(userRecipesProvider(userId)),
        child: recipes.isEmpty
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.huge),
                  child: AppStatePanel(
                    icon: CupertinoIcons.doc_text,
                    title: t.profileNoRecipesYetTitle,
                    message: t.profileNoRecipesYetBody,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: recipes.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return FilledButton.icon(
                      onPressed: () => context.push(RouteNames.recipeEditor),
                      icon: const Icon(CupertinoIcons.pencil),
                      label: Text(t.createRecipe),
                    );
                  }
                  final recipe = recipes[index - 1];
                  return RecipeCard(
                    recipe: recipe,
                    onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                  );
                },
              ),
      ),
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _SavedRecipeList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(savedRecipesProvider);
    final t = AppLocalizations.of(context)!;

    return savedAsync.when(
      data: (recipes) => RefreshIndicator.adaptive(
        onRefresh: () async => ref.refresh(savedRecipesProvider),
        child: recipes.isEmpty
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.huge),
                  child: AppStatePanel(
                    icon: CupertinoIcons.bookmark,
                    title: t.savedRecipes,
                    message: t.yourRecipesWillAppearHere, // or something similar
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                itemCount: recipes.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final recipe = recipes[index];
                  return RecipeCard(
                    recipe: recipe,
                    onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                  );
                },
              ),
      ),
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader({required this.user, required this.recipeCount});
  final AppUser user;
  final int recipeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final statsAsync = ref.watch(userStatsProvider(user.id));

    return GlassContainer(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Row(
        children: [
          UserAvatar(url: user.avatarUrl, radius: 36),
          const SizedBox(width: AppSpacing.base),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName.isEmpty ? user.email : user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                if (user.username.isNotEmpty) ...[
                  Text(
                    '@${user.username}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                statsAsync.when(
                  data: (stats) => Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _StatItem(label: t.statRecipes, value: recipeCount),
                      _StatItem(
                        label: t.statFollowers,
                        value: stats.followers,
                        onTap: () => context.push(
                          '/profile/followers/${user.id}?title=${t.statFollowers}',
                        ),
                      ),
                      _StatItem(
                        label: t.statFollowing,
                        value: stats.following,
                        onTap: () => context.push(
                          '/profile/following/${user.id}?title=${t.statFollowing}',
                        ),
                      ),
                    ],
                  ),
                  loading: () => const AppleLinearProgressIndicator(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value, this.onTap});
  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('$value', style: theme.textTheme.titleMedium),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
