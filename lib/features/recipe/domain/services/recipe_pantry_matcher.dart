import '../../../../shared/models/integrated_ingredient.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../entities/recipe.dart';

/// Precomputed in-memory index of in-stock pantry items for high-performance $O(1)$ matching.
class PantryMatchIndex {
  PantryMatchIndex._({
    required this.canonicalIds,
    required this.localAliasIds,
    required this.normalizedNames,
    required this.isEmpty,
  });

  factory PantryMatchIndex.fromPantry(List<PantryLine> pantry) {
    if (pantry.isEmpty) {
      return PantryMatchIndex._(
        canonicalIds: const {},
        localAliasIds: const {},
        normalizedNames: const [],
        isEmpty: true,
      );
    }

    final canonical = <String>{};
    final localAliases = <String>{};
    final normalized = <String>[];

    for (final item in pantry) {
      if (item.effectiveConfidence < 0.5) continue;

      final pId = item.ingredientId.trim().toLowerCase();
      if (pId.isNotEmpty) {
        canonical.add(pId);
      }

      final displayName = item.displayName.trim();
      if (displayName.isNotEmpty) {
        final localId = PantryIngredientIds.localFromDisplayName(displayName);
        if (localId != 'unknown_ingredient') {
          localAliases.add(localId);
        }
        final norm = IntegratedIngredient.normalizeName(displayName);
        if (norm.isNotEmpty) {
          normalized.add(norm);
        }
      }
    }

    return PantryMatchIndex._(
      canonicalIds: canonical,
      localAliasIds: localAliases,
      normalizedNames: normalized,
      isEmpty: canonical.isEmpty && localAliases.isEmpty && normalized.isEmpty,
    );
  }

  final Set<String> canonicalIds;
  final Set<String> localAliasIds;
  final List<String> normalizedNames;
  final bool isEmpty;

  /// Returns true if this ingredient is present in the indexed pantry.
  bool containsIngredient({
    required String name,
    String? ingredientId,
  }) {
    if (isEmpty) return false;

    final ingId = ingredientId?.trim().toLowerCase();
    // 1. Fast O(1) check by Firestore canonical ID
    if (ingId != null && ingId.isNotEmpty && canonicalIds.contains(ingId)) {
      return true;
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    // 2. Fast O(1) check by resolved local alias ID
    final localIngId = PantryIngredientIds.localFromDisplayName(trimmedName);
    if (localIngId != 'unknown_ingredient' && localAliasIds.contains(localIngId)) {
      return true;
    }

    // 3. Fallback substring search over precomputed normalized strings
    final normalizedIng = IntegratedIngredient.normalizeName(trimmedName);
    if (normalizedIng.isNotEmpty) {
      for (final normPantry in normalizedNames) {
        if (normPantry.contains(normalizedIng) || normalizedIng.contains(normPantry)) {
          return true;
        }
      }
    }

    return false;
  }
}

class RecipePantryMatcher {
  const RecipePantryMatcher();

  /// Calculates the percentage (0.0 to 100.0) of recipe ingredients in stock in pantry.
  double calculateMatchPercentage(Recipe recipe, List<PantryLine> pantry) {
    if (recipe.ingredients.isEmpty) return 100.0;
    final missing = countMissing(recipe, pantry);
    final matched = recipe.ingredients.length - missing;
    return ((matched / recipe.ingredients.length) * 100.0).clamp(0.0, 100.0);
  }

  /// Calculates the percentage using a precomputed [PantryMatchIndex].
  double calculateMatchPercentageWithIndex(Recipe recipe, PantryMatchIndex index) {
    if (recipe.ingredients.isEmpty) return 100.0;
    final missing = countMissingWithIndex(recipe, index);
    final matched = recipe.ingredients.length - missing;
    return ((matched / recipe.ingredients.length) * 100.0).clamp(0.0, 100.0);
  }

  /// Returns the count of ingredients missing from the recipe based on the pantry.
  int countMissing(Recipe recipe, List<PantryLine> pantry) {
    if (recipe.ingredients.isEmpty) return 0;
    if (pantry.isEmpty) return recipe.ingredients.length;

    final index = PantryMatchIndex.fromPantry(pantry);
    return countMissingWithIndex(recipe, index);
  }

  /// High-performance missing ingredient counter using precomputed [PantryMatchIndex].
  int countMissingWithIndex(Recipe recipe, PantryMatchIndex index) {
    if (recipe.ingredients.isEmpty) return 0;
    if (index.isEmpty) return recipe.ingredients.length;

    int missing = 0;
    for (final ing in recipe.ingredients) {
      final found = index.containsIngredient(
        name: ing.name,
        ingredientId: ing.ingredientId,
      );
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

  /// Returns true if the recipe is "Ready to Cook" (zero missing ingredients) using precomputed [PantryMatchIndex].
  bool isReadyToCookWithIndex(Recipe recipe, PantryMatchIndex index) {
    return countMissingWithIndex(recipe, index) == 0;
  }
}
