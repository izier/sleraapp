import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/services/variation_goal_catalog.dart';

typedef VariationGenerationCallback =
    void Function(String goal, {String? goalKey});

class VariationSelectionSheet extends ConsumerStatefulWidget {
  const VariationSelectionSheet({
    super.key,
    required this.originalRecipe,
    required this.variations,
    required this.onSelected,
    this.suggestions = const [],
    this.onGenerate,
  });

  final Recipe originalRecipe;
  final List<Recipe> variations;
  final ValueChanged<Recipe?> onSelected;
  final List<VariationGoalSuggestion> suggestions;
  final VariationGenerationCallback? onGenerate;

  static Future<void> show({
    required BuildContext context,
    required Recipe originalRecipe,
    required List<Recipe> variations,
    required ValueChanged<Recipe?> onSelected,
    List<VariationGoalSuggestion> suggestions = const [],
    VariationGenerationCallback? onGenerate,
  }) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.variations,
      useNavbarPadding: true,
      child: VariationSelectionSheet(
        originalRecipe: originalRecipe,
        variations: variations,
        onSelected: onSelected,
        suggestions: suggestions,
        onGenerate: onGenerate,
      ),
    );
  }

  @override
  ConsumerState<VariationSelectionSheet> createState() =>
      _VariationSelectionSheetState();
}

class _VariationSelectionSheetState
    extends ConsumerState<VariationSelectionSheet> {
  final _searchController = TextEditingController();
  final _customGoalController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _customGoalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final suggestions = widget.suggestions.isEmpty
        ? _defaultSuggestions()
        : widget.suggestions;

    final filtered = widget.variations.where((v) {
      return v.title.toLowerCase().contains(_query.toLowerCase()) ||
          v.description.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SearchBar(
          controller: _searchController,
          hintText: t.searchForRecipe,
          leading: const Icon(CupertinoIcons.search, size: 18),
          onChanged: (v) => setState(() => _query = v),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _VariationTile(
          title: '${t.original}: ${widget.originalRecipe.title}',
          description: t.backToOriginalRecipeContent,
          isOriginal: true,
          onTap: () {
            widget.onSelected(null);
            Navigator.pop(context);
          },
        ),
        const Divider(height: 32),

        // AI Generation Section
        Text(
          t.generateNewWithAi,
          style: AppTypography.headline.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: suggestions.map((suggestion) {
            return _AiQuickAction(
              label: _suggestionLabel(t, suggestion),
              icon: _suggestionIcon(suggestion),
              color: _suggestionColor(theme, suggestion),
              onTap: () => widget.onGenerate?.call(
                _suggestionPrompt(t, suggestion),
                goalKey: suggestion.key,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _customGoalController,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.enterCustomGoal,
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            suffixIcon: IconButton(
              onPressed: () {
                if (_customGoalController.text.isNotEmpty) {
                  widget.onGenerate?.call(_customGoalController.text);
                }
              },
              icon: const Icon(CupertinoIcons.arrow_right),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Divider(height: 1),
        const SizedBox(height: AppSpacing.md),

        if (filtered.isEmpty && _query.isNotEmpty)
          Center(
            child: Text(t.noRecipesFound, style: AppTypography.subheadline),
          )
        else if (filtered.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            t.cachedVariations,
            style: AppTypography.headline.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...filtered.map(
            (v) => _VariationTile(
              title: v.title,
              description: v.description,
              onTap: () {
                widget.onSelected(v);
                Navigator.pop(context);
              },
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.huge),
      ],
    );
  }
}

class _AiQuickAction extends StatelessWidget {
  const _AiQuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 14, color: color),
      label: Text(label, style: AppTypography.caption1Emphasized),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.only(right: AppSpacing.sm),
    );
  }
}

List<VariationGoalSuggestion> _defaultSuggestions() {
  return const [
    VariationGoalSuggestion(
      key: 'halal',
      category: VariationGoalCategory.dietary,
    ),
    VariationGoalSuggestion(
      key: 'vegan',
      category: VariationGoalCategory.dietary,
    ),
    VariationGoalSuggestion(
      key: 'low_cal',
      category: VariationGoalCategory.goal,
    ),
    VariationGoalSuggestion(
      key: 'budget',
      category: VariationGoalCategory.goal,
    ),
  ];
}

String _suggestionLabel(
  AppLocalizations t,
  VariationGoalSuggestion suggestion,
) {
  return switch (suggestion.key) {
    'halal' => t.halalVersion,
    'vegan' => t.veganVersion,
    'vegetarian' => t.dietaryVegetarian,
    'gluten_free' => t.dietaryGlutenFree,
    'dairy_free' => t.dietaryDairyFree,
    'low_sodium' => t.dietaryLowSodium,
    'high_protein' => t.dietaryHighProtein,
    'low_carb' => t.dietaryLowCarb,
    'keto' => t.dietaryKeto,
    'kosher' => t.dietaryKosher,
    'jain' => t.dietaryJain,
    'pescatarian' => t.dietaryPescatarian,
    'low_cal' => t.lowerCalorie,
    'budget' => t.budgetFriendly,
    'peanut_free' => t.variationPeanutFree,
    'seafood_free' => t.variationSeafoodFree,
    'egg_free' => t.variationEggFree,
    'pork_free' => t.variationPorkFree,
    'alcohol_free' => t.variationAlcoholFree,
    'faster' => t.variationFaster,
    'beginner_friendly' => t.variationBeginnerFriendly,
    'meal_prep' => t.goalMealPrep,
    'kid_friendly' => t.variationKidFriendly,
    'reduce_sugar' => t.goalReduceSugar,
    'use_leftovers' => t.variationUseLeftovers,
    'pantry_friendly' => t.variationPantryFriendly,
    'air_fryer' => t.variationAirFryer,
    'rice_cooker' => t.variationRiceCooker,
    'oven_free' => t.variationOvenFree,
    'no_blender' => t.variationNoBlender,
    'for_one' => t.variationForOne,
    'family_size' => t.variationFamilySize,
    'local_pantry_swap' => t.variationLocalPantrySwap,
    _ when suggestion.key.endsWith('_style') => t.variationCuisineStyle(
      _suggestionSourceLabel(t, suggestion),
    ),
    _ => suggestion.sourceValue ?? suggestion.key,
  };
}

String _suggestionPrompt(
  AppLocalizations t,
  VariationGoalSuggestion suggestion,
) {
  final label = _suggestionLabel(t, suggestion);
  return switch (suggestion.category) {
    VariationGoalCategory.dietary => t.variationGoalDietary(label),
    VariationGoalCategory.restriction => t.variationGoalFreeFrom(label),
    VariationGoalCategory.allergy => t.variationGoalFreeFrom(label),
    VariationGoalCategory.equipment => t.variationGoalEquipment(label),
    VariationGoalCategory.household => t.variationGoalHousehold(label),
    VariationGoalCategory.cuisine => t.variationGoalCuisine(label),
    VariationGoalCategory.regional => t.variationGoalLocalPantry(
      suggestion.sourceValue ?? label,
    ),
    VariationGoalCategory.goal => t.variationGoalGeneral(label),
  };
}

String _suggestionSourceLabel(
  AppLocalizations t,
  VariationGoalSuggestion suggestion,
) {
  return switch (suggestion.sourceValue) {
    'Indonesian' => t.cuisineIndonesian,
    'Japanese' => t.cuisineJapanese,
    'Italian' => t.cuisineItalian,
    'Mexican' => t.cuisineMexican,
    'Indian' => t.cuisineIndian,
    'Chinese' => t.cuisineChinese,
    'French' => t.cuisineFrench,
    'Thai' => t.cuisineThai,
    'Mediterranean' => t.cuisineMediterranean,
    'African' => t.cuisineAfrican,
    'Vietnamese' => t.cuisineVietnamese,
    'Middle Eastern' => t.cuisineMiddleEastern,
    'Korean' => t.cuisineKorean,
    'Spanish' => t.cuisineSpanish,
    'Greek' => t.cuisineGreek,
    'Turkish' => t.cuisineTurkish,
    'Brazilian' => t.cuisineBrazilian,
    _ => suggestion.sourceValue ?? suggestion.key,
  };
}

IconData _suggestionIcon(VariationGoalSuggestion suggestion) {
  return switch (suggestion.category) {
    VariationGoalCategory.dietary => CupertinoIcons.leaf_arrow_circlepath,
    VariationGoalCategory.restriction => CupertinoIcons.xmark_shield,
    VariationGoalCategory.allergy => CupertinoIcons.exclamationmark_shield,
    VariationGoalCategory.goal => CupertinoIcons.sparkles,
    VariationGoalCategory.equipment => CupertinoIcons.wrench,
    VariationGoalCategory.household => CupertinoIcons.person_2,
    VariationGoalCategory.cuisine => CupertinoIcons.globe,
    VariationGoalCategory.regional => CupertinoIcons.map,
  };
}

Color _suggestionColor(ThemeData theme, VariationGoalSuggestion suggestion) {
  return switch (suggestion.category) {
    VariationGoalCategory.dietary => theme.colorScheme.primary,
    VariationGoalCategory.restriction => theme.colorScheme.error,
    VariationGoalCategory.allergy => theme.colorScheme.error,
    VariationGoalCategory.goal => theme.colorScheme.tertiary,
    VariationGoalCategory.equipment => theme.colorScheme.secondary,
    VariationGoalCategory.household => theme.colorScheme.primary,
    VariationGoalCategory.cuisine => theme.colorScheme.secondary,
    VariationGoalCategory.regional => theme.colorScheme.tertiary,
  };
}

class _VariationTile extends StatelessWidget {
  const _VariationTile({
    required this.title,
    required this.description,
    required this.onTap,
    this.isOriginal = false,
  });

  final String title;
  final String description;
  final VoidCallback onTap;
  final bool isOriginal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: isOriginal
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.1)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: isOriginal
              ? theme.colorScheme.primary.withValues(alpha: 0.2)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          leading: Icon(
            isOriginal
                ? CupertinoIcons.arrow_left_circle
                : CupertinoIcons.sparkles,
            color: isOriginal
                ? theme.colorScheme.primary
                : theme.colorScheme.secondary,
          ),
          title: Text(title, style: AppTypography.subheadlineEmphasized),
          subtitle: Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
