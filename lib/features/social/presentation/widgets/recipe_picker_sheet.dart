import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';

class RecipePickerSheet extends ConsumerStatefulWidget {
  const RecipePickerSheet({super.key, this.selectedRecipeId});
  final String? selectedRecipeId;

  static Future<Recipe?> show(
    BuildContext context, {
    String? selectedRecipeId,
  }) {
    return AppBottomSheet.show<Recipe?>(
      context: context,
      title: AppLocalizations.of(context)!.selectRecipeTitle,
      scrollable: false,
      maxHeightFactor: 0.8,
      child: RecipePickerSheet(selectedRecipeId: selectedRecipeId),
    );
  }

  @override
  ConsumerState<RecipePickerSheet> createState() => _RecipePickerSheetState();
}

class _RecipePickerSheetState extends ConsumerState<RecipePickerSheet> {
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
    final theme = Theme.of(context);
    final recipesAsync = ref.watch(allSearchableRecipesProvider);

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (screenHeight * 0.8) - bottomInset - 40;
    final effectiveHeight = availableHeight.clamp(240.0, screenHeight * 0.7);

    return SizedBox(
      height: effectiveHeight,
      child: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppSearchBar(
              controller: _searchController,
              hintText: t.searchForRecipe,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),

          // Recipe List
          Expanded(
            child: recipesAsync.when(
              data: (recipes) {
                final filtered = recipes.where((r) {
                  final q = _query.toLowerCase();
                  return r.title.toLowerCase().contains(q) ||
                      r.description.toLowerCase().contains(q) ||
                      r.tags.any((tag) => tag.toLowerCase().contains(q));
                }).toList();

                if (filtered.isEmpty) {
                  return AppEmptyState.empty(
                    iconPair: AppIcons.docSearch,
                    title: _query.isNotEmpty
                        ? t.noRecipesFound
                        : t.noRecipesAvailable,
                    message: t.createRecipeOrSearchToLink,
                    compact: true,
                  );
                }

                final ext = AppThemeExtension.of(context);
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.sm,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final recipe = filtered[index];
                    final isSelected = widget.selectedRecipeId == recipe.id;

                    return SleraCard(
                      variant: isSelected
                          ? SleraCardVariant.tonal
                          : SleraCardVariant.outlined,
                      borderColor: isSelected
                          ? theme.colorScheme.primary
                          : ext.borderHairline,
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        onTap: () => Navigator.of(context).pop(recipe),
                        leading: ClipRRect(
                          borderRadius: AppRadius.badgeRadius,
                          child: recipe.mainImageUrl != null &&
                                  recipe.mainImageUrl!.isNotEmpty
                              ? Image.network(
                                  recipe.mainImageUrl!,
                                  width: AppSpacing.hitTarget,
                                  height: AppSpacing.hitTarget,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: AppSpacing.hitTarget,
                                    height: AppSpacing.hitTarget,
                                    color: ext.surfaceAltColor,
                                    child: AppIcon(
                                      AppIcons.recipes,
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                )
                              : Container(
                                  width: AppSpacing.hitTarget,
                                  height: AppSpacing.hitTarget,
                                  color: ext.surfaceAltColor,
                                  child: AppIcon(
                                    AppIcons.recipes,
                                    color: ext.textSecondary,
                                  ),
                                ),
                        ),
                        title: Text(
                          recipe.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${recipe.servings} servings • ${recipe.ingredients.length} ingredients',
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        trailing: isSelected
                            ? AppIcon(
                                AppIcons.checkCircle,
                                selected: true,
                                color: theme.colorScheme.primary,
                              )
                            : AppIcon(
                                AppIcons.forward,
                                size: AppIconSize.inline,
                                color: ext.textSecondary,
                              ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (err, _) => Center(
                child: Text(t.errorLoadingRecipes(err.toString())),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
