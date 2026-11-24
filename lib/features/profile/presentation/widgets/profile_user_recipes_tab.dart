import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';

bool profileUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class UserRecipeListTab extends ConsumerStatefulWidget {
  const UserRecipeListTab({
    super.key,
    required this.userId,
    this.isSelf = true,
  });
  final String userId;
  final bool isSelf;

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

    return recipesAsync.when(
      data: (recipes) {
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async =>
              ref.refresh(userRecipesProvider(widget.userId)),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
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
                      AppSpacing.sm,
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.sm,
                    ),
                    child: AppSearchBar(
                      controller: _searchController,
                      hintText: t.searchForRecipe,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                ),

              if (filtered.isEmpty && _query.isNotEmpty)
                AppEmptyState.searchEmpty(
                  useSliver: true,
                  query: _query,
                  title: t.noRecipesFound,
                  message: t.tryAnotherSearchOrAddRecipe,
                  onClear: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                )
              else if (recipes.isEmpty)
                AppEmptyState.empty(
                  useSliver: true,
                  iconPair: AppIcons.docText,
                  title: widget.isSelf
                      ? t.profileNoRecipesYetTitle
                      : t.profileUserNoRecipesTitle,
                  message: widget.isSelf
                      ? t.profileNoRecipesYetBody
                      : t.profileUserNoRecipesBody,
                  action: widget.isSelf
                      ? SleraButton.outlined(
                          onPressed: () => context.push(RouteNames.recipeEditor),
                          icon: const AppIcon(
                            AppIcons.add,
                            size: AppIconSize.inline,
                          ),
                          label: t.createRecipe,
                        )
                      : null,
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
                          trailing: widget.isSelf
                              ? _UserRecipeMenuButton(recipe: recipe)
                              : null,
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

class _UserRecipeMenuButton extends ConsumerWidget {
  const _UserRecipeMenuButton({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      iconColor: ext.textSecondary,
      tooltip: t.menu,
      onPressed: () => AppBottomSheet.showActionMenu(
        context: context,
        items: [
          SleraActionSheetItem(
            title: t.editRecipe.split(' ').first,
            svgAsset: SleraIcons.pencil,
            onTap: () => context.push(RouteNames.recipeEditor, extra: recipe),
          ),
          SleraActionSheetItem(
            title: t.delete,
            svgAsset: SleraIcons.trash,
            destructive: true,
            onTap: () => _confirmDelete(context, ref, recipe),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Recipe recipe,
  ) async {
    final t = AppLocalizations.of(context)!;

    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.deleteRecipe,
      message: t.deleteRecipeConfirmation,
      confirmText: t.delete,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
    }
  }
}
