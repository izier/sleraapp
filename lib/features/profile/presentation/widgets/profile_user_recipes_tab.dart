import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';

bool profileUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class UserRecipeListTab extends ConsumerStatefulWidget {
  const UserRecipeListTab({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<UserRecipeListTab> createState() => _UserRecipeListTabState();
}

class _UserRecipeListTabState extends ConsumerState<UserRecipeListTab> {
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
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async =>
              ref.refresh(userRecipesProvider(widget.userId)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (recipes.isNotEmpty)
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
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
                ),

              if (filtered.isEmpty && _query.isNotEmpty)
                SliverFillRemaining(
                  child: AppEmptyState(
                    icon: CupertinoIcons.search,
                    title: t.noRecipesFound,
                    message: t.tryAnotherSearchOrAddRecipe,
                  ),
                )
              else if (recipes.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      child: AppEmptyState(
                        icon: CupertinoIcons.doc_text,
                        title: t.profileNoRecipesYetTitle,
                        message: t.profileNoRecipesYetBody,
                        action: OutlinedButton.icon(
                          onPressed: () =>
                              context.push(RouteNames.recipeEditor),
                          icon: const Icon(CupertinoIcons.add),
                          label: Text(t.createRecipe),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.screenPadding,
                    bottom: AppSpacing.screenPadding,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final recipe = filtered[index];
                      return AdaptiveContentWidth(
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
                          0,
                          SleraBreakpoints.contentSidePaddingForWidth(
                            MediaQuery.sizeOf(context).width,
                            compactPadding: AppSpacing.screenPadding,
                          ),
                          AppSpacing.md,
                        ),
                        child: RecipeCard(
                          recipe: recipe,
                          onTap: () => context.push(
                            RouteNames.recipeDetailPath(recipe.id),
                          ),
                          trailing: _UserRecipeMenuButton(recipe: recipe),
                        ),
                      );
                    }, childCount: filtered.length),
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
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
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
              const Icon(
                CupertinoIcons.trash,
                size: 18,
                color: AppColors.error,
              ),
              const SizedBox(width: 8),
              Text(t.delete, style: const TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Recipe recipe,
  ) async {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.deleteRecipe, style: AppTypography.title3Emphasized),
        backgroundColor: theme.colorScheme.surface,
        content: Text(
          t.deleteRecipeConfirmation,
          style: AppTypography.subheadline,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              t.cancel,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              t.delete,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
    }
  }
}
