import '../../../../shared/models/integrated_ingredient.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../entities/ingredient.dart';
import '../entities/recipe.dart';

class RecipePantryEvaluation {
  const RecipePantryEvaluation({
    required this.missingIngredients,
    required this.matchPercentage,
    required this.rescuedIngredients,
  });

  final List<Ingredient> missingIngredients;
  final double matchPercentage;
  final List<PantryLine> rescuedIngredients;
}

/// Precomputed in-memory index of in-stock pantry items for high-performance $O(1)$ matching.
class PantryMatchIndex {
  PantryMatchIndex._({
    required this.canonicalIds,
    required this.localAliasIds,
    required this.explicitEmptyStaples,
    required this.normalizedNames,
    required this.perishableByCanonicalId,
    required this.perishableByLocalAliasId,
    required this.perishableEntries,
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
        perishableByCanonicalId: const {},
        perishableByLocalAliasId: const {},
        perishableEntries: const [],
        isEmpty: !assumeImplicitStaples,
        assumeImplicitStaples: assumeImplicitStaples,
      );
    }

    final canonical = <String>{};
    final localAliases = <String>{};
    final explicitEmpty = <String>{};
    final normalized = <String>[];
    final perishableCanonical = <String, List<PantryLine>>{};
    final perishableLocalAlias = <String, List<PantryLine>>{};
    final perishableList = <({PantryLine line, String lowerName})>[];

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

      final isDecaying =
          item.effectiveConfidence < 0.75 || item.quantityConfidence < 0.75;
      if (isDecaying ||
          RecipePantryMatcher._isPerishableCategory(
            item.ingredientId,
            item.displayName,
          )) {
        if (pId.isNotEmpty) {
          perishableCanonical.putIfAbsent(pId, () => <PantryLine>[]).add(item);
        }
        if (localId != 'unknown_ingredient') {
          perishableLocalAlias
              .putIfAbsent(localId, () => <PantryLine>[])
              .add(item);
        }
        perishableList.add((
          line: item,
          lowerName: displayName.toLowerCase(),
        ));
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
      perishableByCanonicalId: perishableCanonical,
      perishableByLocalAliasId: perishableLocalAlias,
      perishableEntries: perishableList,
      isEmpty:
          canonical.isEmpty &&
          localAliases.isEmpty &&
          normalized.isEmpty &&
          !assumeImplicitStaples,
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
  final Map<String, List<PantryLine>> perishableByCanonicalId;
  final Map<String, List<PantryLine>> perishableByLocalAliasId;
  final List<({PantryLine line, String lowerName})> perishableEntries;
  final bool isEmpty;
  final bool assumeImplicitStaples;

  /// Returns true if this ingredient is present in the indexed pantry.
  bool containsIngredient({
    required String name,
    String? ingredientId,
    String? precomputedLocalId,
  }) {
    final ingId = ingredientId?.trim().toLowerCase();
    final trimmedName = name.trim();
    final localId = precomputedLocalId ??
        (trimmedName.isNotEmpty
            ? PantryIngredientIds.localFromDisplayName(trimmedName)
            : 'unknown_ingredient');

    // 0. Check implicit staples if enabled
    if (assumeImplicitStaples) {
      final isImplicit =
          (ingId != null && implicitPantryStaples.contains(ingId)) ||
          implicitPantryStaples.contains(localId) ||
          implicitPantryStaples.contains(trimmedName.toLowerCase());

      if (isImplicit) {
        final isMarkedEmpty =
            (ingId != null && explicitEmptyStaples.contains(ingId)) ||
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
    if (localId != 'unknown_ingredient' && localAliasIds.contains(localId)) {
      return true;
    }

    // 3. Fallback substring search over precomputed normalized strings
    final normalizedIng = IntegratedIngredient.normalizeName(trimmedName);
    if (normalizedIng.isNotEmpty) {
      for (final normPantry in normalizedNames) {
        if (normPantry.contains(normalizedIng) ||
            normalizedIng.contains(normPantry)) {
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

  /// Single-pass evaluation returning missing ingredients, match percentage,
  /// and rescued perishable pantry items using a precomputed [PantryMatchIndex].
  RecipePantryEvaluation evaluateRecipeWithIndex(
    Recipe recipe,
    PantryMatchIndex index, {
    int? maxMissingForRescue,
  }) {
    if (recipe.ingredients.isEmpty) {
      return const RecipePantryEvaluation(
        missingIngredients: [],
        matchPercentage: 100.0,
        rescuedIngredients: [],
      );
    }

    final missing = <Ingredient>[];
    final rescuedSet = <PantryLine>{};
    final checkMissingOnly = index.isEmpty && !index.assumeImplicitStaples;
    final hasPerishables = index.perishableEntries.isNotEmpty;

    for (final ing in recipe.ingredients) {
      final trimmedName = ing.name.trim();
      final ingLocalId = trimmedName.isNotEmpty
          ? PantryIngredientIds.localFromDisplayName(trimmedName)
          : 'unknown_ingredient';

      final found = checkMissingOnly
          ? false
          : index.containsIngredient(
              name: ing.name,
              ingredientId: ing.ingredientId,
              precomputedLocalId: ingLocalId,
            );
      if (!found) {
        missing.add(ing);
      }

      if (hasPerishables &&
          (maxMissingForRescue == null ||
              missing.length <= maxMissingForRescue)) {
        _collectRescuedForIngredient(
          ing: ing,
          ingLocalId: ingLocalId,
          ingLowerName: trimmedName.toLowerCase(),
          index: index,
          rescuedOut: rescuedSet,
        );
      }
    }

    final matched = recipe.ingredients.length - missing.length;
    final matchPct = ((matched / recipe.ingredients.length) * 100.0).clamp(
      0.0,
      100.0,
    );
    final rescued =
        (maxMissingForRescue != null && missing.length > maxMissingForRescue)
        ? const <PantryLine>[]
        : rescuedSet.toList(growable: false);

    return RecipePantryEvaluation(
      missingIngredients: missing,
      matchPercentage: matchPct,
      rescuedIngredients: rescued,
    );
  }

  /// Identifies pantry items consumed by this recipe that are perishable or decaying
  /// using a precomputed [PantryMatchIndex].
  List<PantryLine> getRescuedPantryLinesWithIndex(
    Recipe recipe,
    PantryMatchIndex index,
  ) {
    if (recipe.ingredients.isEmpty || index.perishableEntries.isEmpty) {
      return const [];
    }
    final rescued = <PantryLine>{};
    for (final ing in recipe.ingredients) {
      final trimmedName = ing.name.trim();
      final ingLocalId = trimmedName.isNotEmpty
          ? PantryIngredientIds.localFromDisplayName(trimmedName)
          : 'unknown_ingredient';
      _collectRescuedForIngredient(
        ing: ing,
        ingLocalId: ingLocalId,
        ingLowerName: trimmedName.toLowerCase(),
        index: index,
        rescuedOut: rescued,
      );
    }
    return rescued.toList(growable: false);
  }

  void _collectRescuedForIngredient({
    required Ingredient ing,
    required String ingLocalId,
    required String ingLowerName,
    required PantryMatchIndex index,
    required Set<PantryLine> rescuedOut,
  }) {
    final ingId = ing.ingredientId?.trim().toLowerCase();
    if (ingId != null && ingId.isNotEmpty) {
      final canonicalHits = index.perishableByCanonicalId[ingId];
      if (canonicalHits != null) rescuedOut.addAll(canonicalHits);
      final aliasHits = index.perishableByLocalAliasId[ingId];
      if (aliasHits != null) rescuedOut.addAll(aliasHits);
    }
    if (ingLocalId != 'unknown_ingredient') {
      final canonicalHits = index.perishableByCanonicalId[ingLocalId];
      if (canonicalHits != null) rescuedOut.addAll(canonicalHits);
      final aliasHits = index.perishableByLocalAliasId[ingLocalId];
      if (aliasHits != null) rescuedOut.addAll(aliasHits);
    }
    for (final entry in index.perishableEntries) {
      if (rescuedOut.contains(entry.line)) continue;
      if (ingLowerName.contains(entry.lowerName) ||
          entry.lowerName.contains(ingLowerName)) {
        rescuedOut.add(entry.line);
      }
    }
  }

  /// Identifies pantry items consumed by this recipe that are perishable or decaying.
  List<PantryLine> getRescuedPantryLines(
    Recipe recipe,
    List<PantryLine> pantry,
  ) {
    if (recipe.ingredients.isEmpty || pantry.isEmpty) return const [];
    final index = PantryMatchIndex.fromPantry(pantry);
    return getRescuedPantryLinesWithIndex(recipe, index);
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
