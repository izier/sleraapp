import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../recipe/domain/entities/recipe.dart';

class PantryRecommendationProfile {
  const PantryRecommendationProfile({
    this.allergies = const [],
    this.foodProhibitions = const [],
    this.dietaryPreferences = const [],
    this.budgetTarget,
    this.currency = 'IDR',
  });

  final List<String> allergies;
  final List<String> foodProhibitions;
  final List<String> dietaryPreferences;
  final double? budgetTarget;
  final String currency;
}

class PantryRecommendationCopy {
  const PantryRecommendationCopy({
    this.pantryMatch = 'Pantry match',
    this.readyFromPantry = 'Ready from pantry.',
    this.confirmPantryMatches = 'Some pantry matches need confirmation.',
    this.hiddenForVegan = 'Hidden for vegan preference',
    this.hiddenForVegetarian = 'Hidden for vegetarian preference',
    this.andWord = 'and',
    this.moreWord = 'more',
    this.confidenceWarning = _defaultConfidenceWarning,
    this.budgetWarning = _defaultBudgetWarning,
    this.usesSoon = _defaultUsesSoon,
    this.needsIngredients = _defaultNeedsIngredients,
    this.missingCost = _defaultMissingCost,
    this.matchesIngredients = _defaultMatchesIngredients,
    this.containsAllergy = _defaultContainsAllergy,
    this.conflictsWithFoodRule = _defaultConflictsWithFoodRule,
  });

  final String pantryMatch;
  final String readyFromPantry;
  final String confirmPantryMatches;
  final String hiddenForVegan;
  final String hiddenForVegetarian;
  final String andWord;
  final String moreWord;
  final String Function(String name, int confidencePercent) confidenceWarning;
  final String Function(String currency) budgetWarning;
  final String Function(String ingredients) usesSoon;
  final String Function(int count) needsIngredients;
  final String Function(String currency, int amount) missingCost;
  final String Function(int count) matchesIngredients;
  final String Function(String allergy) containsAllergy;
  final String Function(String prohibition) conflictsWithFoodRule;

  String joinShort(List<String> values) {
    if (values.length <= 2) return values.join(' $andWord ');
    return '${values.take(2).join(', ')} $andWord ${values.length - 2} $moreWord';
  }

  static String _defaultConfidenceWarning(String name, int confidencePercent) {
    return 'Check $name; pantry confidence is $confidencePercent%.';
  }

  static String _defaultBudgetWarning(String currency) {
    return 'Missing ingredients may exceed the $currency budget target.';
  }

  static String _defaultUsesSoon(String ingredients) {
    return 'Uses $ingredients, which should be cooked soon.';
  }

  static String _defaultNeedsIngredients(int count) {
    return 'Needs $count ingredient(s) before cooking.';
  }

  static String _defaultMissingCost(String currency, int amount) {
    return 'Missing ingredients are estimated at $currency $amount.';
  }

  static String _defaultMatchesIngredients(int count) {
    return 'Matches $count pantry ingredient(s).';
  }

  static String _defaultContainsAllergy(String allergy) {
    return 'Contains allergy: $allergy';
  }

  static String _defaultConflictsWithFoodRule(String prohibition) {
    return 'Conflicts with food rule: $prohibition';
  }
}

class PantryRecipeRecommendationResult {
  const PantryRecipeRecommendationResult({
    required this.suggestions,
    required this.hidden,
  });

  final List<PantryRecipeRecommendation> suggestions;
  final List<HiddenPantryRecipe> hidden;
}

class PantryRecipeRecommendation {
  const PantryRecipeRecommendation({
    required this.recipe,
    required this.score,
    required this.matchedIngredientCount,
    required this.missingIngredients,
    required this.uncertainIngredients,
    required this.expiringIngredients,
    required this.estimatedMissingCost,
    required this.trustExplanations,
    required this.warnings,
  });

  final Recipe recipe;
  final double score;
  final int matchedIngredientCount;
  final List<String> missingIngredients;
  final List<String> uncertainIngredients;
  final List<String> expiringIngredients;
  final double estimatedMissingCost;
  final List<String> trustExplanations;
  final List<String> warnings;

  bool get isReadyFromPantry =>
      missingIngredients.isEmpty && uncertainIngredients.isEmpty;

  String get primaryExplanation {
    if (trustExplanations.isEmpty) return 'Pantry match';
    return trustExplanations.first;
  }
}

class HiddenPantryRecipe {
  const HiddenPantryRecipe({required this.recipe, required this.reasons});

  final Recipe recipe;
  final List<String> reasons;
}

class PantryRecipeRecommender {
  const PantryRecipeRecommender();

  PantryRecipeRecommendationResult recommend({
    required List<Recipe> recipes,
    required List<PantryLine> pantryLines,
    PantryRecommendationProfile profile = const PantryRecommendationProfile(),
    PantryRecommendationCopy copy = const PantryRecommendationCopy(),
    Map<String, double> missingIngredientCosts = const {},
    DateTime? now,
    int limit = 10,
  }) {
    final clock = now ?? DateTime.now();
    final pantryIndex = _buildPantryIndex(pantryLines);
    final suggestions = <PantryRecipeRecommendation>[];
    final hidden = <HiddenPantryRecipe>[];

    for (final recipe in recipes) {
      final hiddenReasons = _hiddenReasons(recipe, profile, copy);
      if (hiddenReasons.isNotEmpty) {
        hidden.add(HiddenPantryRecipe(recipe: recipe, reasons: hiddenReasons));
        continue;
      }

      final recommendation = _scoreRecipe(
        recipe: recipe,
        pantryIndex: pantryIndex,
        profile: profile,
        copy: copy,
        missingIngredientCosts: missingIngredientCosts,
        now: clock,
      );
      if (recommendation != null) suggestions.add(recommendation);
    }

    suggestions.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.missingIngredients.length.compareTo(b.missingIngredients.length);
    });

    return PantryRecipeRecommendationResult(
      suggestions: suggestions.take(limit).toList(growable: false),
      hidden: hidden,
    );
  }

  PantryRecipeRecommendation? _scoreRecipe({
    required Recipe recipe,
    required Map<String, List<PantryLine>> pantryIndex,
    required PantryRecommendationProfile profile,
    required PantryRecommendationCopy copy,
    required Map<String, double> missingIngredientCosts,
    required DateTime now,
  }) {
    if (recipe.ingredients.isEmpty) return null;

    final missing = <String>[];
    final uncertain = <String>[];
    final expiring = <String>[];
    final explanations = <String>[];
    final warnings = <String>[];
    var score = 16.0;
    var matched = 0;
    var missingCost = 0.0;

    for (final ingredient in recipe.ingredients) {
      final integrated = IntegratedIngredient.fromRecipeIngredient(ingredient);
      final normalized = integrated.normalizedName;
      if (normalized.isEmpty) continue;

      final line = _bestPantryLine(normalized, pantryIndex);
      if (line == null || line.quantityValue <= 0) {
        missing.add(integrated.name);
        missingCost += _costFor(normalized, missingIngredientCosts);
        continue;
      }

      matched++;
      final confidence = (line.effectiveConfidence * line.identityConfidence)
          .clamp(0.0, 1.0);
      score += 10 * confidence;

      if (confidence < 0.5) {
        uncertain.add(line.displayName);
        warnings.add(
          copy.confidenceWarning(line.displayName, (confidence * 100).round()),
        );
        score -= 4;
      }

      final daysUntilExpiration = _daysUntilExpiration(line, now);
      if (daysUntilExpiration != null) {
        final boost = _expirationBoost(daysUntilExpiration);
        score += boost;
        if (daysUntilExpiration >= 0 && daysUntilExpiration <= 7) {
          expiring.add(line.displayName);
        }
      }
    }

    score -= missing.length * 7;
    if (missingCost > 0) {
      score -= (missingCost / 10000).clamp(0.0, 24.0);
    }

    final budgetTarget = profile.budgetTarget;
    if (budgetTarget != null && missingCost > budgetTarget) {
      warnings.add(copy.budgetWarning(profile.currency));
      score -= 12;
    }

    if (expiring.isNotEmpty) {
      explanations.add(copy.usesSoon(copy.joinShort(expiring)));
    }
    if (missing.isEmpty && uncertain.isEmpty) {
      explanations.add(copy.readyFromPantry);
    } else if (missing.isNotEmpty) {
      explanations.add(copy.needsIngredients(missing.length));
    }
    if (uncertain.isNotEmpty) {
      explanations.add(copy.confirmPantryMatches);
    }
    if (missingCost > 0) {
      explanations.add(copy.missingCost(profile.currency, missingCost.round()));
    }
    if (explanations.isEmpty) {
      explanations.add(copy.matchesIngredients(matched));
    }

    return PantryRecipeRecommendation(
      recipe: recipe,
      score: score,
      matchedIngredientCount: matched,
      missingIngredients: missing,
      uncertainIngredients: uncertain,
      expiringIngredients: expiring,
      estimatedMissingCost: missingCost,
      trustExplanations: explanations,
      warnings: warnings,
    );
  }

  Map<String, List<PantryLine>> _buildPantryIndex(
    List<PantryLine> pantryLines,
  ) {
    final index = <String, List<PantryLine>>{};
    for (final line in pantryLines) {
      final normalized = IntegratedIngredient.normalizeName(line.displayName);
      if (normalized.isEmpty) continue;
      index.putIfAbsent(normalized, () => []).add(line);
    }
    return index;
  }

  PantryLine? _bestPantryLine(
    String normalizedIngredient,
    Map<String, List<PantryLine>> pantryIndex,
  ) {
    PantryLine? best;
    var bestScore = -1.0;

    for (final entry in pantryIndex.entries) {
      final pantryName = entry.key;
      if (pantryName != normalizedIngredient &&
          !pantryName.contains(normalizedIngredient) &&
          !normalizedIngredient.contains(pantryName)) {
        continue;
      }

      for (final line in entry.value) {
        final score = line.effectiveConfidence * line.identityConfidence;
        if (score > bestScore) {
          best = line;
          bestScore = score;
        }
      }
    }

    return best;
  }

  List<String> _hiddenReasons(
    Recipe recipe,
    PantryRecommendationProfile profile,
    PantryRecommendationCopy copy,
  ) {
    final haystack = [
      recipe.title,
      recipe.description,
      ...recipe.ingredients.map((ingredient) => ingredient.name),
      ...recipe.tags,
    ].join(' ').toLowerCase();

    final reasons = <String>[];
    for (final allergy in profile.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, haystack)) {
        reasons.add(copy.containsAllergy(allergy));
      }
    }
    for (final prohibition in profile.foodProhibitions) {
      if (AllergenDictionary.matchesProhibition(prohibition, haystack)) {
        reasons.add(copy.conflictsWithFoodRule(prohibition));
      }
    }

    final diets = profile.dietaryPreferences
        .map((preference) => preference.toLowerCase())
        .toSet();
    if (diets.contains('vegan') &&
        (AllergenDictionary.matchesProhibition('meat', haystack) ||
            AllergenDictionary.matchesProhibition('poultry', haystack) ||
            AllergenDictionary.matchesProhibition('seafood', haystack) ||
            AllergenDictionary.matchesProhibition('dairy', haystack) ||
            AllergenDictionary.matchesAllergy('egg', haystack))) {
      reasons.add(copy.hiddenForVegan);
    }
    if (diets.contains('vegetarian') &&
        (AllergenDictionary.matchesProhibition('meat', haystack) ||
            AllergenDictionary.matchesProhibition('poultry', haystack) ||
            AllergenDictionary.matchesProhibition('seafood', haystack))) {
      reasons.add(copy.hiddenForVegetarian);
    }

    return reasons;
  }

  int? _daysUntilExpiration(PantryLine line, DateTime now) {
    final expected = line.expirationExpected;
    if (expected != null) {
      return expected.difference(now).inHours ~/ 24;
    }
    if (line.shelfLifeDays <= 0) return null;
    return line.lastUpdatedAt
            .add(Duration(days: line.shelfLifeDays))
            .difference(now)
            .inHours ~/
        24;
  }

  double _expirationBoost(int daysUntilExpiration) {
    if (daysUntilExpiration < 0) return 0;
    if (daysUntilExpiration == 0) return 42;
    if (daysUntilExpiration <= 2) return 34;
    if (daysUntilExpiration <= 5) return 22;
    if (daysUntilExpiration <= 7) return 12;
    return 0;
  }

  double _costFor(
    String normalizedIngredient,
    Map<String, double> missingIngredientCosts,
  ) {
    final exact = missingIngredientCosts[normalizedIngredient];
    if (exact != null) return exact;
    MapEntry<String, double>? best;
    for (final entry in missingIngredientCosts.entries) {
      if (entry.key.contains(normalizedIngredient) ||
          normalizedIngredient.contains(entry.key)) {
        if (best == null || entry.key.length > best.key.length) {
          best = entry;
        }
      }
    }
    return best?.value ?? 0;
  }
}

final pantryRecipeRecommenderProvider = Provider<PantryRecipeRecommender>((ref) {
  return const PantryRecipeRecommender();
});
