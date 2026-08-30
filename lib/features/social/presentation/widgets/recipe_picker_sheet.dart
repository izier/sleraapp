import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';

class RecipePickerSheet extends ConsumerStatefulWidget {
  const RecipePickerSheet({super.key, this.selectedRecipeId});
  final String? selectedRecipeId;

  static Future<Recipe?> show(
    BuildContext context, {
    String? selectedRecipeId,
  }) {
    return showModalBottomSheet<Recipe?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          RecipePickerSheet(selectedRecipeId: selectedRecipeId),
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
    final isDark = theme.brightness == Brightness.dark;
    final recipesAsync = ref.watch(allSearchableRecipesProvider);

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: AppRadius.sheetRadius,
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select Recipe',
                  style: AppTypography.title3Emphasized.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.xmark_circle_fill),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.sm,
            ),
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
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.doc_text_search,
                            size: 48,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            _query.isNotEmpty
                                ? t.noRecipesFound
                                : 'No recipes available',
                            style: AppTypography.headline,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Create a recipe first or search existing ones to link to your Bite.',
                            textAlign: TextAlign.center,
                            style: AppTypography.caption1.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                    vertical: AppSpacing.sm,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final recipe = filtered[index];
                    final isSelected = widget.selectedRecipeId == recipe.id;

                    return Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.primary.withValues(alpha: 0.1)
                            : (isDark
                                  ? theme.colorScheme.surfaceContainerHighest
                                  : Colors.white),
                        borderRadius: AppRadius.cardRadius,
                        border: Border.all(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant.withValues(
                                  alpha: 0.3,
                                ),
                          width: isSelected ? 1.5 : 0.8,
                        ),
                      ),
                      child: ListTile(
                        onTap: () => Navigator.of(context).pop(recipe),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: recipe.mainImageUrl != null &&
                                  recipe.mainImageUrl!.isNotEmpty
                              ? Image.network(
                                  recipe.mainImageUrl!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 48,
                                    height: 48,
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    child: const Icon(CupertinoIcons.book),
                                  ),
                                )
                              : Container(
                                  width: 48,
                                  height: 48,
                                  color: theme
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  child: const Icon(CupertinoIcons.book),
                                ),
                        ),
                        title: Text(
                          recipe.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subheadline.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${recipe.servings} servings • ${recipe.ingredients.length} ingredients',
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                CupertinoIcons.checkmark_circle_fill,
                                color: theme.colorScheme.primary,
                              )
                            : const Icon(
                                CupertinoIcons.chevron_right,
                                size: 16,
                              ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (err, _) => Center(
                child: Text('Error loading recipes: $err'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
