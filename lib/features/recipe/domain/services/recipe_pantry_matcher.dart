import '../../../../shared/models/integrated_ingredient.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../entities/recipe.dart';

class RecipePantryMatcher {
  const RecipePantryMatcher();

  /// Calculates the percentage (0.0 to 100.0) of recipe ingredients in stock in pantry.
  double calculateMatchPercentage(Recipe recipe, List<PantryLine> pantry) {
    if (recipe.ingredients.isEmpty) return 100.0;
    final missing = countMissing(recipe, pantry);
    final matched = recipe.ingredients.length - missing;
    return ((matched / recipe.ingredients.length) * 100.0).clamp(0.0, 100.0);
  }

  /// Returns the count of ingredients missing from the recipe based on the pantry.
  ///
  /// Matches using canonical ingredient IDs, local resolved alias IDs, and normalized display names.
  /// Considers [PantryLine.effectiveConfidence] >= 0.5 as "in stock".
  int countMissing(Recipe recipe, List<PantryLine> pantry) {
    if (recipe.ingredients.isEmpty) return 0;
    if (pantry.isEmpty) return recipe.ingredients.length;

    int missing = 0;

    final inStockPantry = pantry
        .where((e) => e.effectiveConfidence >= 0.5)
        .toList();

    for (final ing in recipe.ingredients) {
      final ingName = ing.name.trim();
      if (ingName.isEmpty) continue;

      final normalizedIng = IntegratedIngredient.normalizeName(ingName);
      final ingId = ing.ingredientId?.trim().toLowerCase();
      final localIngId = PantryIngredientIds.localFromDisplayName(ingName);

      bool found = false;
      for (final pantryItem in inStockPantry) {
        final pantryItemName = pantryItem.displayName.trim();
        final normalizedPantry = IntegratedIngredient.normalizeName(
          pantryItemName,
        );
        final pantryId = pantryItem.ingredientId.trim().toLowerCase();
        final localPantryId = PantryIngredientIds.localFromDisplayName(
          pantryItemName,
        );

        // 1. Match by Firestore canonical ingredientId
        if (ingId != null &&
            ingId.isNotEmpty &&
            pantryId.isNotEmpty &&
            ingId == pantryId) {
          found = true;
          break;
        }

        // 2. Match by local canonical resolved ID (logical multilingual alias translation)
        if (localIngId != 'unknown_ingredient' && localIngId == localPantryId) {
          found = true;
          break;
        }

        // 3. Fallback to substring matching
        if (normalizedIng.isNotEmpty && normalizedPantry.isNotEmpty) {
          if (normalizedPantry.contains(normalizedIng) ||
              normalizedIng.contains(normalizedPantry)) {
            found = true;
            break;
          }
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
