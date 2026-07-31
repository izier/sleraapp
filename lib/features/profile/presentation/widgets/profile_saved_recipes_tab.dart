import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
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
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(savedRecipesProvider),
          child: Column(
            children: [
              if (recipes.isNotEmpty)
                AdaptiveContentWidth(
                  maxWidth:
                      profileUsesBoundedContentForWidth(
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
                    0,
                  ),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: t.searchForRecipe,
                    leading: const Icon(CupertinoIcons.search, size: 18),
                    onChanged: (v) => setState(() => _query = v),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: filtered.isEmpty && _query.isNotEmpty
                    ? AppEmptyState(
                        icon: CupertinoIcons.search,
                        title: t.noRecipesFound,
                        message: t.tryAnotherSearchOrAddRecipe,
                      )
                    : recipes.isEmpty
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.screenPadding,
                                ),
                                child: AppEmptyState(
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
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.screenPadding,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final recipe = filtered[index];
                          return AdaptiveContentWidth(
                            maxWidth:
                                profileUsesBoundedContentForWidth(
                                  MediaQuery.sizeOf(context).width,
                                )
                                ? null
                                : double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal:
                                  SleraBreakpoints.contentSidePaddingForWidth(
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
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'remove',
          child: Text(t.remove, style: const TextStyle(color: AppColors.error)),
        ),
      ],
    );
  }
}
