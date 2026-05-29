import '../../../../shared/models/integrated_ingredient.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../entities/recipe.dart';

class RecipePantryMatcher {
  const RecipePantryMatcher();

  /// Returns the count of ingredients missing from the recipe based on the pantry.
  ///
  /// Uses normalized name matching and considers [PantryLine.effectiveConfidence] >= 0.5 as "in stock".
  int countMissing(Recipe recipe, List<PantryLine> pantry) {
    if (recipe.ingredients.isEmpty) return 0;
    if (pantry.isEmpty) return recipe.ingredients.length;

    int missing = 0;

    // Normalize pantry display names for matching
    final inStockPantry = pantry
        .where((e) => e.effectiveConfidence >= 0.5)
        .map((e) => IntegratedIngredient.normalizeName(e.displayName))
        .toSet();

    for (final ing in recipe.ingredients) {
      final normalizedIng = IntegratedIngredient.normalizeName(ing.name);
      if (normalizedIng.isEmpty) continue;

      bool found = false;
      for (final pantryName in inStockPantry) {
        if (pantryName.contains(normalizedIng) ||
            normalizedIng.contains(pantryName)) {
          found = true;
          break;
        }
      }

      if (!found) {
        missing++;
      }
    }

    return missing;
  }

  /// Returns true if the recipe is "Ready to Cook" (zero missing ingredients).
  bool isReadyToCook(Recipe recipe, List<PantryLine> pantry) {
    return countMissing(recipe, pantry) == 0;
  }
}
