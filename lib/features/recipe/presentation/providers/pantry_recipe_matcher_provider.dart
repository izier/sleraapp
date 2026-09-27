import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/services/recipe_pantry_matcher.dart';
import 'recipe_provider.dart';

class PantryRecipeMatch {
  const PantryRecipeMatch({
    required this.recipe,
    required this.matchPercentage,
    required this.missingIngredients,
    required this.rescuedIngredients,
  });

  final Recipe recipe;
  final double matchPercentage;
  final List<Ingredient> missingIngredients;
  final List<PantryLine> rescuedIngredients;

  bool get isPerfectMatch => missingIngredients.isEmpty;
  bool get isRescuingPerishables => rescuedIngredients.isNotEmpty;
  int get missingCount => missingIngredients.length;
}

final pantryRecipeMatcherProvider = Provider((ref) {
  return const RecipePantryMatcher();
});

/// Automatically scores and ranks recipes against the household's current pantry stock.
/// Prioritizes 100% matches and recipes that rescue decaying or perishable items (Zero-Waste).
final pantryMatchedRecipesProvider = Provider<List<PantryRecipeMatch>>((ref) {
  final pantryLinesAsync = ref.watch(pantryLinesProvider);
  final recipesAsync = ref.watch(allSearchableRecipesProvider);

  final pantryLines = pantryLinesAsync.asData?.value;
  final recipes = recipesAsync.asData?.value;

  if (pantryLines == null || pantryLines.isEmpty || recipes == null || recipes.isEmpty) {
    return const [];
  }

  final matcher = ref.watch(pantryRecipeMatcherProvider);
  final index = PantryMatchIndex.fromPantry(
    pantryLines,
    assumeImplicitStaples: true,
  );

  final matches = <PantryRecipeMatch>[];

  for (final recipe in recipes) {
    // Skip empty ingredient recipes
    if (recipe.ingredients.isEmpty) continue;

    final missing = matcher.getMissingIngredientsWithIndex(recipe, index);

    // Only include recipes where missing count is at most 2
    if (missing.length > 2) continue;

    final matchPct = matcher.calculateMatchPercentageWithIndex(recipe, index);
    final rescued = matcher.getRescuedPantryLines(recipe, pantryLines);

    matches.add(
      PantryRecipeMatch(
        recipe: recipe,
        matchPercentage: matchPct,
        missingIngredients: missing,
        rescuedIngredients: rescued,
      ),
    );
  }

  // Multi-tier sort:
  // 1. 100% matches first
  // 2. Rescued perishable ingredients count (descending)
  // 3. Match percentage (descending)
  // 4. Missing count (ascending)
  matches.sort((a, b) {
    if (a.isPerfectMatch != b.isPerfectMatch) {
      return a.isPerfectMatch ? -1 : 1;
    }
    if (a.rescuedIngredients.length != b.rescuedIngredients.length) {
      return b.rescuedIngredients.length.compareTo(a.rescuedIngredients.length);
    }
    if (a.matchPercentage != b.matchPercentage) {
      return b.matchPercentage.compareTo(a.matchPercentage);
    }
    return a.missingCount.compareTo(b.missingCount);
  });

  return matches.take(15).toList();
});
