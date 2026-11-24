import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/buttons/slera_filter_chip.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/layout/slera_grouped_section.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/services/variation_goal_catalog.dart';

typedef VariationGenerationCallback =
    void Function(String goal, {String? goalKey, String? visibility});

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
  late String _variationVisibility;

  @override
  void initState() {
    super.initState();
    _variationVisibility = widget.originalRecipe.visibility == 'public'
        ? 'public'
        : 'private';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customGoalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final suggestions = widget.suggestions.isEmpty
        ? _defaultSuggestions()
        : widget.suggestions;

    final filtered = widget.variations.where((v) {
      return v.title.toLowerCase().contains(_query.toLowerCase()) ||
          v.description.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchBar(
          controller: _searchController,
          hintText: t.searchForRecipe,
          onChanged: (v) => setState(() => _query = v),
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
        Divider(height: AppSpacing.xl, thickness: 0.5, color: ext.dividerColor),

        // AI Generation Section
        Text(
          t.generateNewWithAi,
          style: AppTypography.headline.copyWith(color: ext.primaryText),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Text(
              '${t.visibilityLabel}:',
              style: AppTypography.footnoteEmphasized.copyWith(
                color: ext.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SleraFilterChip(
              label: t.visibilityPublic,
              appIcon: AppIcons.globe,
              selected: _variationVisibility == 'public',
              onSelected: () => setState(() => _variationVisibility = 'public'),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraFilterChip(
              label: t.visibilityPrivate,
              appIcon: AppIcons.lock,
              selected: _variationVisibility == 'private',
              onSelected: () =>
                  setState(() => _variationVisibility = 'private'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: suggestions.map((suggestion) {
            return SleraFilterChip(
              label: _suggestionLabel(t, suggestion),
              appIcon: _suggestionIcon(suggestion),
              selected: false,
              onSelected: () => widget.onGenerate?.call(
                _suggestionPrompt(t, suggestion),
                goalKey: suggestion.key,
                visibility: _variationVisibility,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _customGoalController,
          hintText: t.enterCustomGoal,
          suffixWidget: SleraIconButton.ghost(
            size: SleraIconButtonSize.small,
            onPressed: () {
              if (_customGoalController.text.isNotEmpty) {
                widget.onGenerate?.call(
                  _customGoalController.text,
                  visibility: _variationVisibility,
                );
              }
            },
            appIcon: AppIcons.arrowRight,
          ),
          onSubmitted: (val) {
            if (val.isNotEmpty) {
              widget.onGenerate?.call(val, visibility: _variationVisibility);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Divider(height: 0.5, thickness: 0.5, color: ext.dividerColor),
        const SizedBox(height: AppSpacing.md),

        if (filtered.isEmpty && _query.isNotEmpty)
          AppEmptyState.empty(
            iconPair: AppIcons.search,
            title: t.noRecipesFound,
            compact: true,
          )
        else if (filtered.isNotEmpty) ...[
          Text(
            t.cachedVariations,
            style: AppTypography.headline.copyWith(color: ext.aiText),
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
        const SizedBox(height: AppSpacing.md),
      ],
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

AppIconPair _suggestionIcon(VariationGoalSuggestion suggestion) {
  return switch (suggestion.category) {
    VariationGoalCategory.dietary => AppIcons.tasteRescue,
    VariationGoalCategory.restriction => AppIcons.shieldCheck,
    VariationGoalCategory.allergy => AppIcons.warning,
    VariationGoalCategory.goal => AppIcons.aiSparkles,
    VariationGoalCategory.equipment => AppIcons.cook,
    VariationGoalCategory.household => AppIcons.people,
    VariationGoalCategory.cuisine => AppIcons.globe,
    VariationGoalCategory.regional => AppIcons.location,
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
    final ext = AppThemeExtension.of(context);
    final tile = SleraListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      leadingIcon: isOriginal ? AppIcons.back : AppIcons.aiSparkles,
      leadingTone: isOriginal ? ext.primaryText : ext.aiText,
      title: title,
      subtitle: description,
      showChevron: true,
      onTap: onTap,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: isOriginal
          ? SleraCard.tonal(
              borderRadius: AppRadius.md,
              padding: EdgeInsets.zero,
              child: tile,
            )
          : SleraCard.outlined(
              borderRadius: AppRadius.md,
              padding: EdgeInsets.zero,
              child: tile,
            ),
    );
  }
}
