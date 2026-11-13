import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/slera_icons.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../lists/domain/entities/slera_list.dart';
import '../../../lists/presentation/providers/lists_provider.dart';
import '../../../lists/presentation/widgets/create_list_dialog.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import 'profile_user_recipes_tab.dart';

class SavedRecipeListTab extends ConsumerStatefulWidget {
  const SavedRecipeListTab({super.key});

  @override
  ConsumerState<SavedRecipeListTab> createState() => _SavedRecipeListTabState();
}

class _SavedRecipeListTabState extends ConsumerState<SavedRecipeListTab> {
  int _selectedSubTab = 0; // 0 = Recipes, 1 = Bites, 2 = Collections
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Column(
      children: [
        // Sub-navigation segment control
        AdaptiveContentWidth(
          maxWidth: profileUsesBoundedContentForWidth(
            MediaQuery.sizeOf(context).width,
          )
              ? null
              : double.infinity,
          padding: EdgeInsets.fromLTRB(
            SleraBreakpoints.contentSidePaddingForWidth(
              MediaQuery.sizeOf(context).width,
              compactPadding: AppSpacing.screenPadding,
            ),
            AppSpacing.md,
            SleraBreakpoints.contentSidePaddingForWidth(
              MediaQuery.sizeOf(context).width,
              compactPadding: AppSpacing.screenPadding,
            ),
            AppSpacing.sm,
          ),
          child: Column(
            children: [
              SleraTabBar<int>(
                selectedValue: _selectedSubTab,
                onChanged: (val) {
                  setState(() {
                    _selectedSubTab = val;
                    _query = '';
                    _searchController.clear();
                  });
                },
                items: [
                  SleraTabItem(
                    value: 0,
                    label: t.recipes,
                    icon: CupertinoIcons.book,
                  ),
                  SleraTabItem(
                    value: 1,
                    label: t.bites,
                    icon: CupertinoIcons.play_rectangle,
                  ),
                  SleraTabItem(
                    value: 2,
                    label: t.collections,
                    icon: CupertinoIcons.list_bullet,
                  ),
                ],
              ),

              // Search bar for all subtabs (recipes, bites, collections)
              const SizedBox(height: AppSpacing.sm),
              AppSearchBar(
                controller: _searchController,
                hintText: _selectedSubTab == 0
                    ? t.searchForRecipe
                    : (_selectedSubTab == 1
                        ? t.searchSavedBites
                        : t.searchCollections),
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),

        // Sub-tab view body
        Expanded(
          child: IndexedStack(
            index: _selectedSubTab,
            children: [
              _SavedRecipesList(query: _query),
              _SavedBitesList(query: _query),
              _SavedCollectionsGrid(query: _query),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 1. INDIVIDUAL SAVED RECIPES
// ─────────────────────────────────────────────────────────────

class _SavedRecipesList extends ConsumerWidget {
  const _SavedRecipesList({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(savedRecipesProvider);
    final t = AppLocalizations.of(context)!;

    return savedAsync.when(
      data: (recipes) {
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(query.toLowerCase()))
            .toList();

        if (filtered.isEmpty && query.isNotEmpty) {
          return AppEmptyState.searchEmpty(
            query: query,
            title: t.noRecipesFound,
            message: t.tryAnotherSearchOrAddRecipe,
            isFullPage: true,
          );
        }

        if (recipes.isEmpty) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              AppEmptyState.initial(
                useSliver: true,
                icon: CupertinoIcons.bookmark,
                title: t.noSavedRecipes,
                message: t.yourRecipesWillAppearHere,
              ),
            ],
          );
        }

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(savedRecipesProvider),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.screenPadding,
            ),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final recipe = filtered[index];
              return AdaptiveContentWidth(
                maxWidth: profileUsesBoundedContentForWidth(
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
                child: RecipeCard(
                  recipe: recipe,
                  onTap: () => context.push(
                    RouteNames.recipeDetailPath(recipe.id),
                  ),
                  trailing: _SavedRecipeMenuButton(recipe: recipe),
                ),
              );
            },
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
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'remove') {
          social.toggleSave(recipe.id, true);
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        SleraPopupMenuItem(
          value: 'cooking',
          text: t.activeCooking,
          svgAsset: SleraIcons.flame,
          color: AppColors.error,
        ),
        SleraPopupMenuItem(
          value: 'asap',
          text: t.cookAsap,
          svgAsset: SleraIcons.timer,
          color: AppColors.warning,
        ),
        SleraPopupMenuItem(
          value: 'planned',
          text: t.planned,
          svgAsset: SleraIcons.calendar_schedule,
          color: theme.colorScheme.primary,
        ),
        const PopupMenuDivider(),
        SleraPopupMenuItem(
          value: 'remove',
          text: t.remove,
          svgAsset: SleraIcons.trash,
          isDestructive: true,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. INDIVIDUAL SAVED BITES (VIDEO POSTS)
// ─────────────────────────────────────────────────────────────

class _SavedBitesList extends ConsumerWidget {
  const _SavedBitesList({this.query = ''});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedBitesAsync = ref.watch(savedBitesProvider);
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return savedBitesAsync.when(
      data: (bites) {
        final filtered = bites.where((b) {
          final q = query.toLowerCase();
          return b.title.toLowerCase().contains(q) ||
              b.caption.toLowerCase().contains(q) ||
              b.creatorName.toLowerCase().contains(q) ||
              b.category.toLowerCase().contains(q) ||
              (b.recipeTitle?.toLowerCase().contains(q) ?? false);
        }).toList();

        if (filtered.isEmpty && query.isNotEmpty) {
          return AppEmptyState.searchEmpty(
            query: query,
            title: t.noSavedBitesFound,
            message: t.noSavedBitesFoundQuery(query),
            isFullPage: true,
          );
        }

        if (bites.isEmpty) {
          return Center(
            child: AppEmptyState.initial(
              icon: CupertinoIcons.play_rectangle,
              title: t.noSavedBites,
              message: t.noSavedBitesDesc,
            ),
          );
        }

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(savedBitesProvider),
          child: GridView.builder(
            padding: EdgeInsets.fromLTRB(
              SleraBreakpoints.contentSidePaddingForWidth(
                MediaQuery.sizeOf(context).width,
                compactPadding: AppSpacing.screenPadding,
              ),
              AppSpacing.md,
              SleraBreakpoints.contentSidePaddingForWidth(
                MediaQuery.sizeOf(context).width,
                compactPadding: AppSpacing.screenPadding,
              ),
              AppSpacing.xl,
            ),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.65,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final bite = filtered[index];
              return SleraCard.elevated(
                borderRadius: AppRadius.card,
                padding: EdgeInsets.zero,
                onTap: () => context.push(
                  RouteNames.videoFeed,
                  extra: {'biteId': bite.id},
                ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Video Thumbnail
                      ClipRRect(
                        borderRadius: AppRadius.cardRadius,
                        child: bite.thumbnail.isNotEmpty
                            ? Image.network(
                                bite.thumbnail,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  color: theme
                                      .colorScheme.surfaceContainerHighest,
                                  child: const Icon(
                                    CupertinoIcons.play_rectangle,
                                    size: 32,
                                  ),
                                ),
                              )
                            : Container(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                child: const Icon(
                                  CupertinoIcons.play_rectangle,
                                  size: 32,
                                ),
                              ),
                      ),

                      // Gradient overlay
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.cardRadius,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.transparent,
                                AppColors.overlayDark,
                              ],
                              stops: [0.5, 1.0],
                            ),
                          ),
                        ),
                      ),

                      // Play icon badge
                      const Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          CupertinoIcons.play_fill,
                          color: AppColors.textOnDark,
                          size: 16,
                        ),
                      ),

                      // Caption & Creator
                      Positioned(
                        bottom: 8,
                        left: 8,
                        right: 8,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              bite.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textOnDark,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@${bite.creatorName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondaryDark,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              );
            },
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text('${t.errorTitle}: $e')),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 3. COLLECTIONS GRID (NAMED & COLLABORATIVE)
// ─────────────────────────────────────────────────────────────

class _SavedCollectionsGrid extends ConsumerWidget {
  const _SavedCollectionsGrid({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final collectionsAsync = ref.watch(userListsProvider);

    return collectionsAsync.when(
      data: (collections) {
        final filtered = collections
            .where((c) => c.title.toLowerCase().contains(query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(userListsProvider),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  AppSpacing.md,
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  AppSpacing.xl,
                ),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      // First tile: Create New Collection Action
                      if (index == 0) {
                        return _CreateCollectionCard(
                          onTap: () => CreateListDialog.show(context),
                        );
                      }

                      final collection = filtered[index - 1];
                      return _CollectionFolderCard(
                        collection: collection,
                        onTap: () => context.push(
                          RouteNames.listDetailPath(collection.id),
                        ),
                      );
                    },
                    childCount: filtered.length + 1,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text('${t.errorTitle}: $e')),
    );
  }
}

class _CreateCollectionCard extends StatelessWidget {
  const _CreateCollectionCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.filled(
      borderRadius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.plus,
                size: 28,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.newCollection,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              t.curateRecipesBites,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
    );
  }
}

class _CollectionFolderCard extends StatelessWidget {
  const _CollectionFolderCard({
    required this.collection,
    required this.onTap,
  });

  final SleraList collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.elevated(
      borderRadius: AppRadius.card,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image / collage
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: collection.coverImageUrl != null &&
                            collection.coverImageUrl!.isNotEmpty
                        ? Image.network(
                            collection.coverImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _FallbackFolderCover(
                              isCollaborative: collection.isCollaborative,
                            ),
                          )
                        : _FallbackFolderCover(
                            isCollaborative: collection.isCollaborative,
                          ),
                  ),

                  // Shared / Collaborative badge
                  if (collection.isCollaborative)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.overlayMid,
                          borderRadius: BorderRadius.all(Radius.circular(4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.person_2_fill,
                              size: 10,
                              color: AppColors.textOnDark,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              t.chatMembersCount(collection.collaboratorIds.length),
                              style: const TextStyle(
                                color: AppColors.textOnDark,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Collection info
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    collection.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        t.chatItemsCount(collection.itemCount),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (collection.isCollaborative)
                        Text(
                          t.byAuthor(collection.ownerName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }
}

class _FallbackFolderCover extends StatelessWidget {
  const _FallbackFolderCover({required this.isCollaborative});
  final bool isCollaborative;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          isCollaborative
              ? CupertinoIcons.person_2_fill
              : CupertinoIcons.list_bullet,
          size: 36,
          color: theme.colorScheme.primary.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
