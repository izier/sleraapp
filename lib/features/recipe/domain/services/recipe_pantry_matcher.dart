import '../../../../shared/models/integrated_ingredient.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../entities/ingredient.dart';
import '../entities/recipe.dart';

/// Precomputed in-memory index of in-stock pantry items for high-performance $O(1)$ matching.
class PantryMatchIndex {
  PantryMatchIndex._({
    required this.canonicalIds,
    required this.localAliasIds,
    required this.explicitEmptyStaples,
    required this.normalizedNames,
    required this.isEmpty,
    this.assumeImplicitStaples = false,
  });

  factory PantryMatchIndex.fromPantry(
    List<PantryLine> pantry, {
    bool assumeImplicitStaples = false,
  }) {
    if (pantry.isEmpty) {
      return PantryMatchIndex._(
        canonicalIds: const {},
        localAliasIds: const {},
        explicitEmptyStaples: const {},
        normalizedNames: const [],
        isEmpty: !assumeImplicitStaples,
        assumeImplicitStaples: assumeImplicitStaples,
      );
    }

    final canonical = <String>{};
    final localAliases = <String>{};
    final explicitEmpty = <String>{};
    final normalized = <String>[];

    for (final item in pantry) {
      final pId = item.ingredientId.trim().toLowerCase();
      final displayName = item.displayName.trim();
      final localId = displayName.isNotEmpty
          ? PantryIngredientIds.localFromDisplayName(displayName)
          : 'unknown_ingredient';

      if (item.status == 'empty' || item.effectiveConfidence <= 0.2) {
        if (pId.isNotEmpty) explicitEmpty.add(pId);
        if (localId != 'unknown_ingredient') explicitEmpty.add(localId);
        continue;
      }

      if (item.effectiveConfidence < 0.5) continue;

      if (pId.isNotEmpty) {
        canonical.add(pId);
      }

      if (displayName.isNotEmpty) {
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
      explicitEmptyStaples: explicitEmpty,
      normalizedNames: normalized,
      isEmpty: canonical.isEmpty && localAliases.isEmpty && normalized.isEmpty && !assumeImplicitStaples,
      assumeImplicitStaples: assumeImplicitStaples,
    );
  }

  static const Set<String> implicitPantryStaples = {
    'water',
    'air',
    'salt',
    'garam',
    'table_salt',
    'cooking_oil',
    'minyak_goreng',
  };

  final Set<String> canonicalIds;
  final Set<String> localAliasIds;
  final Set<String> explicitEmptyStaples;
  final List<String> normalizedNames;
  final bool isEmpty;
  final bool assumeImplicitStaples;

  /// Returns true if this ingredient is present in the indexed pantry.
  bool containsIngredient({
    required String name,
    String? ingredientId,
  }) {
    final ingId = ingredientId?.trim().toLowerCase();
    final trimmedName = name.trim();

    // 0. Check implicit staples if enabled
    if (assumeImplicitStaples) {
      final localId = trimmedName.isNotEmpty
          ? PantryIngredientIds.localFromDisplayName(trimmedName)
          : 'unknown_ingredient';
      final isImplicit = (ingId != null && implicitPantryStaples.contains(ingId)) ||
          implicitPantryStaples.contains(localId) ||
          implicitPantryStaples.contains(trimmedName.toLowerCase());

      if (isImplicit) {
        final isMarkedEmpty = (ingId != null && explicitEmptyStaples.contains(ingId)) ||
            explicitEmptyStaples.contains(localId);
        if (!isMarkedEmpty) return true;
      }
    }

    if (isEmpty) return false;

    // 1. Fast O(1) check by Firestore canonical ID
    if (ingId != null && ingId.isNotEmpty && canonicalIds.contains(ingId)) {
      return true;
    }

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
  double calculateMatchPercentage(
    Recipe recipe,
    List<PantryLine> pantry, {
    bool assumeImplicitStaples = false,
  }) {
    if (recipe.ingredients.isEmpty) return 100.0;
    final missing = countMissing(
      recipe,
      pantry,
      assumeImplicitStaples: assumeImplicitStaples,
    );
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
  int countMissing(
    Recipe recipe,
    List<PantryLine> pantry, {
    bool assumeImplicitStaples = false,
  }) {
    if (recipe.ingredients.isEmpty) return 0;
    final index = PantryMatchIndex.fromPantry(
      pantry,
      assumeImplicitStaples: assumeImplicitStaples,
    );
    return countMissingWithIndex(recipe, index);
  }

  /// High-performance missing ingredient counter using precomputed [PantryMatchIndex].
  int countMissingWithIndex(Recipe recipe, PantryMatchIndex index) {
    if (recipe.ingredients.isEmpty) return 0;
    if (index.isEmpty && !index.assumeImplicitStaples) return recipe.ingredients.length;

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
  bool isReadyToCook(
    Recipe recipe,
    List<PantryLine> pantry, {
    bool assumeImplicitStaples = false,
  }) {
    return countMissing(
          recipe,
          pantry,
          assumeImplicitStaples: assumeImplicitStaples,
        ) ==
        0;
  }

  /// Returns true if the recipe is "Ready to Cook" (zero missing ingredients) using precomputed [PantryMatchIndex].
  bool isReadyToCookWithIndex(Recipe recipe, PantryMatchIndex index) {
    return countMissingWithIndex(recipe, index) == 0;
  }

  /// Returns the exact list of [Ingredient] items missing from the recipe.
  List<Ingredient> getMissingIngredientsWithIndex(
    Recipe recipe,
    PantryMatchIndex index,
  ) {
    if (recipe.ingredients.isEmpty) return const [];
    if (index.isEmpty && !index.assumeImplicitStaples) {
      return List<Ingredient>.from(recipe.ingredients);
    }

    final missing = <Ingredient>[];
    for (final ing in recipe.ingredients) {
      final found = index.containsIngredient(
        name: ing.name,
        ingredientId: ing.ingredientId,
      );
      if (!found) {
        missing.add(ing);
      }
    }
    return missing;
  }

  /// Convenience method to get missing ingredients given a pantry list.
  List<Ingredient> getMissingIngredients(
    Recipe recipe,
    List<PantryLine> pantry, {
    bool assumeImplicitStaples = true,
  }) {
    final index = PantryMatchIndex.fromPantry(
      pantry,
      assumeImplicitStaples: assumeImplicitStaples,
    );
    return getMissingIngredientsWithIndex(recipe, index);
  }

  /// Identifies pantry items consumed by this recipe that are perishable or decaying.
  List<PantryLine> getRescuedPantryLines(
    Recipe recipe,
    List<PantryLine> pantry,
  ) {
    if (recipe.ingredients.isEmpty || pantry.isEmpty) return const [];
    final rescued = <PantryLine>[];

    for (final line in pantry) {
      final isDecaying = line.effectiveConfidence < 0.75 || line.quantityConfidence < 0.75;
      final isPerishable = _isPerishableCategory(line.ingredientId, line.displayName);
      if (!isDecaying && !isPerishable) continue;

      final pId = line.ingredientId.trim().toLowerCase();
      final dName = line.displayName.trim().toLowerCase();
      final localId = PantryIngredientIds.localFromDisplayName(line.displayName);

      final isUsed = recipe.ingredients.any((ing) {
        final ingId = ing.ingredientId?.trim().toLowerCase();
        final ingName = ing.name.trim().toLowerCase();
        if (ingId != null && ingId.isNotEmpty && (ingId == pId || ingId == localId)) {
          return true;
        }
        final ingLocalId = PantryIngredientIds.localFromDisplayName(ing.name);
        if (ingLocalId != 'unknown_ingredient' && (ingLocalId == pId || ingLocalId == localId)) {
          return true;
        }
        return ingName.contains(dName) || dName.contains(ingName);
      });

      if (isUsed && !rescued.contains(line)) {
        rescued.add(line);
      }
    }
    return rescued;
  }

  static const Set<String> _perishableSlugs = {
    'chicken',
    'chicken_breast',
    'chicken_thigh',
    'beef',
    'fish',
    'shrimp',
    'egg',
    'chicken_egg',
    'milk',
    'spinach',
    'kangkung',
    'bayam',
    'tofu',
    'tahu',
    'tempeh',
    'tempe',
    'tomato',
    'tomat',
    'cabbage',
    'kol',
    'kubis',
    'lettuce',
    'selada',
    'mushroom',
    'jamur',
  };

  static bool _isPerishableCategory(String ingredientId, String displayName) {
    final lowerId = ingredientId.toLowerCase();
    final lowerName = displayName.toLowerCase();
    return _perishableSlugs.any((s) => lowerId.contains(s) || lowerName.contains(s));
  }
}
