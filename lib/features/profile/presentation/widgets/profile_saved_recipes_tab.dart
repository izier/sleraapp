import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../lists/domain/entities/slera_list.dart';
import '../../../lists/presentation/providers/lists_provider.dart';
import '../../../lists/presentation/widgets/create_list_dialog.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/plate_feed_card.dart';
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
  int _selectedSubTab = 0; // 0 = Recipes, 1 = Posts, 2 = Collections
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
    final activeSubTab = _selectedSubTab.clamp(0, 2);

    return Column(
      children: [
        // Sub-navigation segment control
        Builder(
          builder: (context) {
            final screenWidth = MediaQuery.sizeOf(context).width;
            final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
              screenWidth,
              compactPadding: AppSpacing.screenPadding,
            );
            return AdaptiveContentWidth(
              maxWidth: profileUsesBoundedContentForWidth(screenWidth)
                  ? 760.0
                  : double.infinity,
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.md,
                sidePadding,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  SleraTabBar<int>(
                    selectedValue: activeSubTab,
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
                        iconPair: AppIcons.recipes,
                      ),
                      SleraTabItem(
                        value: 1,
                        label: t.plates,
                        iconPair: AppIcons.chat,
                      ),
                      SleraTabItem(
                        value: 2,
                        label: t.collections,
                        iconPair: AppIcons.list,
                      ),
                    ],
                  ),

                  // Search bar for saved recipes, posts, and collections
                  const SizedBox(height: AppSpacing.sm),
                  AppSearchBar(
                    controller: _searchController,
                    hintText: activeSubTab == 2
                        ? t.searchCollections
                        : t.searchForRecipe,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ],
              ),
            );
          },
        ),

        // Sub-tab view body
        Expanded(
          child: IndexedStack(
            index: activeSubTab,
            children: [
              _SavedRecipesList(query: _query),
              _SavedPostsList(query: _query),
              _SavedCollectionsGrid(query: _query),
            ],
          ),
        ),
      ],
    );
  }
}

class _SavedPostsList extends ConsumerWidget {
  const _SavedPostsList({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(savedPostsProvider);
    final t = AppLocalizations.of(context)!;

    return savedAsync.when(
      data: (posts) {
        final q = query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? posts
            : posts.where((p) {
                return p.caption.toLowerCase().contains(q) ||
                    (p.recipeTitle?.toLowerCase().contains(q) ?? false) ||
                    p.authorName.toLowerCase().contains(q);
              }).toList();

        if (filtered.isEmpty && q.isNotEmpty) {
          return AppEmptyState.searchEmpty(
            query: query,
            title: t.plateEmptySelfTitle,
            message: t.tryAnotherSearchOrAddRecipe,
            isFullPage: true,
          );
        }

        if (posts.isEmpty) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              AppEmptyState.initial(
                useSliver: true,
                iconPair: AppIcons.bookmark,
                title: t.savedPostsEmptyTitle,
                message: t.savedPostsEmptySubtitle,
              ),
            ],
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = MediaQuery.sizeOf(context).width;
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : screenWidth;
            final isTwoCol =
                SleraBreakpoints.classifyWidth(availableWidth).isExpandedUp;
            final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
              screenWidth,
              compactPadding: AppSpacing.screenPadding,
            );
            final singleColMaxWidth =
                profileUsesBoundedContentForWidth(screenWidth)
                ? SleraBreakpoints.contentMaxWidthForWidth(screenWidth)
                : double.infinity;

            return RefreshIndicator(
          color: AppColors.primary,
          displacement: 28,
              onRefresh: () async => ref.refresh(savedPostsProvider),
              child: ListView.separated(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.screenPadding,
                ),
                itemCount: isTwoCol
                    ? (filtered.length / 2).ceil()
                    : filtered.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (!isTwoCol) {
                    return AdaptiveContentWidth(
                      maxWidth: singleColMaxWidth,
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: PlateFeedCard(plate: filtered[index]),
                    );
                  }

                  final leftIndex = index * 2;
                  final rightIndex = leftIndex + 1;
                  final leftPost = filtered[leftIndex];
                  final rightPost = rightIndex < filtered.length
                      ? filtered[rightIndex]
                      : null;

                  return AdaptiveContentWidth(
                    maxWidth: 1080,
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: PlateFeedCard(plate: leftPost)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: rightPost != null
                              ? PlateFeedCard(plate: rightPost)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
          ),
        ),
      ),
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
                iconPair: AppIcons.bookmark,
                title: t.noSavedRecipes,
                message: t.yourRecipesWillAppearHere,
              ),
            ],
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = MediaQuery.sizeOf(context).width;
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : screenWidth;
            final isTwoCol =
                SleraBreakpoints.classifyWidth(availableWidth).isExpandedUp;
            final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
              screenWidth,
              compactPadding: AppSpacing.screenPadding,
            );
            final singleColMaxWidth =
                profileUsesBoundedContentForWidth(screenWidth)
                ? SleraBreakpoints.contentMaxWidthForWidth(screenWidth)
                : double.infinity;

            return RefreshIndicator(
          color: AppColors.primary,
          displacement: 28,
              onRefresh: () async => ref.refresh(savedRecipesProvider),
              child: ListView.separated(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.screenPadding,
                ),
                itemCount: isTwoCol
                    ? (filtered.length / 2).ceil()
                    : filtered.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (!isTwoCol) {
                    final recipe = filtered[index];
                    return AdaptiveContentWidth(
                      maxWidth: singleColMaxWidth,
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: RecipeCard(
                        recipe: recipe,
                        onTap: () => context.push(
                          RouteNames.recipeDetailPath(recipe.id),
                        ),
                        trailing: _SavedRecipeMenuButton(recipe: recipe),
                      ),
                    );
                  }

                  final leftIndex = index * 2;
                  final rightIndex = leftIndex + 1;
                  final leftRecipe = filtered[leftIndex];
                  final rightRecipe = rightIndex < filtered.length
                      ? filtered[rightIndex]
                      : null;

                  return AdaptiveContentWidth(
                    maxWidth: 1080,
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: RecipeCard(
                            recipe: leftRecipe,
                            onTap: () => context.push(
                              RouteNames.recipeDetailPath(leftRecipe.id),
                            ),
                            trailing: _SavedRecipeMenuButton(
                              recipe: leftRecipe,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: rightRecipe != null
                              ? RecipeCard(
                                  recipe: rightRecipe,
                                  onTap: () => context.push(
                                    RouteNames.recipeDetailPath(rightRecipe.id),
                                  ),
                                  trailing: _SavedRecipeMenuButton(
                                    recipe: rightRecipe,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: e.toString(),
          ),
        ),
      ),
    );
  }
}

class _SavedRecipeMenuButton extends ConsumerWidget {
  const _SavedRecipeMenuButton({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      iconColor: ext.textSecondary,
      tooltip: t.menu,
      onPressed: () => AppBottomSheet.showActionMenu(
        context: context,
        items: [
          SleraActionSheetItem(
            title: t.activeCooking,
            svgAsset: SleraIcons.flame,
            iconColor: ext.errorText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'cooking'),
          ),
          SleraActionSheetItem(
            title: t.cookAsap,
            svgAsset: SleraIcons.timer,
            iconColor: ext.warningText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'asap'),
          ),
          SleraActionSheetItem(
            title: t.planned,
            svgAsset: SleraIcons.calendar_schedule,
            iconColor: ext.primaryText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'planned'),
          ),
          SleraActionSheetItem(
            title: t.remove,
            svgAsset: SleraIcons.trash,
            destructive: true,
            showDividerBefore: true,
            onTap: () => social.toggleSave(recipe.id, true),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. INDIVIDUAL SAVED BITES (VIDEO POSTS)
// ─────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────
// 2. COLLECTIONS GRID (NAMED & COLLABORATIVE)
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
        final screenWidth = MediaQuery.sizeOf(context).width;
        final isMini = SleraBreakpoints.classifyWidth(screenWidth).isMini;

        return RefreshIndicator(
          color: AppColors.primary,
          displacement: 28,
          onRefresh: () async => ref.refresh(userListsProvider),
          child: AdaptiveContentWidth(
            maxWidth: profileUsesBoundedContentForWidth(screenWidth)
                ? math.min(
                    1080.0,
                    SleraBreakpoints.contentMaxWidthForWidth(screenWidth),
                  )
                : double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                screenWidth,
                compactPadding: AppSpacing.screenPadding,
              ),
            ),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.md,
                    bottom: AppSpacing.xl,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260,
                      mainAxisSpacing: AppSpacing.md,
                      crossAxisSpacing: AppSpacing.md,
                      childAspectRatio: isMini ? 0.72 : 0.85,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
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
                    }, childCount: filtered.length + 1),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorTitle,
            message: e.toString(),
          ),
        ),
      ),
    );
  }
}

class _CreateCollectionCard extends StatelessWidget {
  const _CreateCollectionCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.filled(
      borderRadius: AppRadius.card,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactTile =
              constraints.maxWidth < 155 || constraints.maxHeight < 180;
          final outerPadding = isCompactTile ? AppSpacing.sm : AppSpacing.md;
          final iconPadding = isCompactTile ? AppSpacing.sm : AppSpacing.md;
          final iconSize =
              isCompactTile ? AppIconSize.nav : AppIconSize.feature;
          final gap = isCompactTile ? AppSpacing.xs : AppSpacing.sm;

          return Padding(
            padding: EdgeInsets.all(outerPadding),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(iconPadding),
                  decoration: BoxDecoration(
                    color: ext.tonalBg,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(
                    AppIcons.add,
                    size: iconSize,
                    color: ext.primaryText,
                  ),
                ),
                SizedBox(height: gap),
                Flexible(
                  child: Text(
                    t.newCollection,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    t.curateRecipesBites,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption2.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CollectionFolderCard extends StatelessWidget {
  const _CollectionFolderCard({required this.collection, required this.onTap});

  final SleraList collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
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
                if (collection.coverImageUrl != null &&
                    collection.coverImageUrl!.isNotEmpty)
                  RecipeImage(
                    url: collection.coverImageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    borderRadius: BorderRadius.zero,
                  )
                else
                  _FallbackFolderCover(
                    isCollaborative: collection.isCollaborative,
                  ),

                // Shared / Collaborative badge
                if (collection.isCollaborative)
                  Positioned(
                    top: AppSpacing.sm,
                    left: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xxs,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.overlayMid,
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIcon(
                              AppIcons.people,
                              selected: true,
                              size: AppIconSize.micro,
                              color: AppColors.textOnDark,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                t.chatMembersCount(
                                  collection.collaboratorIds.length,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption2Emphasized
                                    .copyWith(color: AppColors.textOnDark),
                              ),
                            ),
                          ],
                        ),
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
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (!collection.isCollaborative) {
                      return Text(
                        t.chatItemsCount(collection.itemCount),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
                        ),
                      );
                    }
                    return Row(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * 0.48,
                          ),
                          child: Text(
                            t.chatItemsCount(collection.itemCount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            t.byAuthor(collection.ownerName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: AppTypography.caption2.copyWith(
                              color: ext.primaryText,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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
    final ext = AppThemeExtension.of(context);
    return Container(
      color: ext.surfaceAltColor,
      child: Center(
        child: AppIcon(
          isCollaborative ? AppIcons.people : AppIcons.list,
          selected: isCollaborative,
          size: AppIconSize.feature,
          color: ext.primaryText.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
