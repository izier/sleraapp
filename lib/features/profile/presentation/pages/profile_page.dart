import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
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

class _UserRecipeList extends ConsumerStatefulWidget {
  const _UserRecipeList({required this.userId});
  final String userId;

  @override
  ConsumerState<_UserRecipeList> createState() => _UserRecipeListState();
}

class _UserRecipeListState extends ConsumerState<_UserRecipeList> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(userRecipesProvider(widget.userId));
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return recipesAsync.when(
      data: (recipes) {
        final filtered = recipes.where((r) => r.title.toLowerCase().contains(_query.toLowerCase())).toList();
        
        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(userRecipesProvider(widget.userId)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, 0),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: t.searchForRecipe, // Task 11: Simpler hint
                    leading: const Icon(CupertinoIcons.search, size: 18),
                    onChanged: (v) => setState(() => _query = v),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, 0),
                  child: FilledButton.icon(
                    onPressed: () => context.push(RouteNames.recipeEditor),
                    icon: const Icon(CupertinoIcons.pencil),
                    label: Text(t.createRecipe),
                  ),
                ),
              ),
              if (filtered.isEmpty && _query.isNotEmpty)
                const SliverFillRemaining(
                  child: Center(child: Text('No recipes found')),
                )
              else if (recipes.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding), // Task 11: Added horizontal margin
                      child: AppStatePanel(
                        icon: CupertinoIcons.doc_text,
                        title: t.profileNoRecipesYetTitle,
                        message: t.profileNoRecipesYetBody,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final recipe = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: RecipeCard(
                            recipe: recipe,
                            onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                            trailing: _UserRecipeMenuButton(recipe: recipe),
                          ),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _UserRecipeMenuButton extends ConsumerWidget {
  const _UserRecipeMenuButton({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return PopupMenuButton<String>(
      icon: Icon(CupertinoIcons.ellipsis_vertical, color: theme.colorScheme.onSurfaceVariant, size: 20),
      onSelected: (value) {
        if (value == 'edit') {
          context.push(RouteNames.recipeEditor, extra: recipe);
        } else if (value == 'delete') {
          _confirmDelete(context, ref, recipe);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              const Icon(CupertinoIcons.pencil, size: 18),
              const SizedBox(width: 8),
              Text(t.editRecipe.split(' ').first),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              const Icon(CupertinoIcons.trash, size: 18, color: AppColors.error),
              const SizedBox(width: 8),
              Text(t.delete, style: const TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Recipe recipe) async {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.deleteRecipe),
        content: Text(t.deleteRecipeConfirmation),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            child: Text(t.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
    }
  }
}

class _SavedRecipeList extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SavedRecipeList> createState() => _SavedRecipeListState();
}

class _SavedRecipeListState extends ConsumerState<_SavedRecipeList> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedAsync = ref.watch(savedRecipesProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return savedAsync.when(
      data: (recipes) {
        final filtered = recipes.where((r) => r.title.toLowerCase().contains(_query.toLowerCase())).toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(savedRecipesProvider),
          child: Column(
            children: [
              if (recipes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, 0),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: t.searchForRecipe, // Task 11: Simpler hint
                    leading: const Icon(CupertinoIcons.search, size: 18),
                    onChanged: (v) => setState(() => _query = v),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)),
                  ),
                ),
              Expanded(
                child: filtered.isEmpty && _query.isNotEmpty
                    ? Center(child: Text(t.noRecipesFound))
                    : recipes.isEmpty
                        ? CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding), // Task 11: Added horizontal margin
                                    child: AppStatePanel(
                                      icon: CupertinoIcons.bookmark,
                                      title: t.noSavedRecipes,
                                      message: t.yourRecipesWillAppearHere,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.screenPadding),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              final recipe = filtered[index];
                              return RecipeCard(
                                recipe: recipe,
                                onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
                                trailing: _SavedRecipeMenuButton(recipe: recipe),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _SavedRecipeMenuButton extends ConsumerWidget {
  const _SavedRecipeMenuButton({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: Icon(CupertinoIcons.ellipsis_vertical, color: theme.colorScheme.onSurfaceVariant, size: 20),
      onSelected: (value) {
        if (value == 'remove') {
          social.toggleSave(recipe.id, true);
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'remove', child: Text(t.remove, style: const TextStyle(color: AppColors.error))),
      ],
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
