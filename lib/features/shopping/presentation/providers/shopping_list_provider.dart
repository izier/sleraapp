import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_quick_parser.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import 'package:slera/shared/utils/ingredient_analyzer.dart';
import 'package:slera/shared/utils/unit_converter.dart';
import 'package:slera/shared/utils/allergen_dictionary.dart';
import 'package:slera/shared/utils/culinary_quantity_terms.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/features/pantry/domain/services/pantry_ingredient_service.dart';
import 'package:slera/features/pantry/domain/services/pantry_ingredient.dart';
import 'package:slera/features/nutrition/domain/entities/sku_match_result.dart';
import 'package:slera/features/nutrition/domain/services/sku_intelligence_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/gemini_receipt_parser.dart';
import '../../../../services/ai/on_device_ocr_service.dart';
import '../../../../services/media/image_optimization_service.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../domain/entities/regional_price_index.dart';
import 'shopping_price_estimate_provider.dart';

import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../domain/entities/shopping_item.dart';
import '../../domain/services/purchase_unit_resolver.dart';

final onDeviceOcrServiceProvider = Provider<OnDeviceOcrService>(
  (ref) => const OnDeviceOcrService(),
);

Map<String, dynamic> _shoppingHistoryCostSnapshot(
  List<ShoppingListItem> items,
) {
  var total = 0.0;
  var pricedCount = 0;
  var currency = 'IDR';

  for (final item in items) {
    final price = item.price ?? 0;
    if (price <= 0) continue;
    total += price;
    pricedCount++;
    if (item.currency.isNotEmpty) currency = item.currency;
  }

  return {
    'costSnapshotVersion': 1,
    'costTotal': total,
    'costCurrency': currency,
    'costItemCount': items.length,
    'costPricedItemCount': pricedCount,
  };
}

String _shoppingIdentityKey({String? ingredientId, required String name}) {
  final id = ingredientId?.trim();
  if (id != null && id.isNotEmpty && id != 'unknown_ingredient') {
    return id;
  }
  return IntegratedIngredient.normalizeName(name);
}

String _shoppingItemIdentityKey(ShoppingListItem item) {
  return _shoppingIdentityKey(ingredientId: item.ingredientId, name: item.name);
}

@visibleForTesting
String shoppingListItemDocumentId(ShoppingListItem item) {
  final identityKey = _shoppingItemIdentityKey(item);
  final stateKey = item.isChecked ? 'checked' : 'open';
  final digest = sha256.convert(utf8.encode('$stateKey:$identityKey'));
  return 'item_${digest.toString().substring(0, 32)}';
}

ShoppingListItem _canonicalShoppingItem(ShoppingListItem item) {
  return item.copyWith(id: shoppingListItemDocumentId(item));
}

String _quantityIntentFor(double quantity, String unit) =>
    quantityIntentFor(quantity, unit);

String _shoppingQuantityLabel(double quantity, String unit) {
  if (CulinaryQuantityTerms.isAsNeededUnit(unit)) {
    return CulinaryQuantityTerms.asNeededUnit;
  }
  return Ingredient.formatQuantity(quantity, unit);
}

({double quantity, String unit}) _shoppingOperationalQuantity(
  ShoppingListItem item,
) {
  if (item.quantityValue > 0 ||
      item.quantityUnit.isNotEmpty ||
      item.quantityIntent == 'as_needed') {
    return (quantity: item.quantityValue, unit: item.quantityUnit);
  }
  return IntegratedIngredient.parseQuantity(item.quantity);
}

({double quantity, String unit}) _shoppingRecipeCoverageQuantity(
  ShoppingListItem item,
) {
  if (item.recipeNeededQuantityValue > 0 ||
      item.recipeNeededQuantityUnit.isNotEmpty) {
    return (
      quantity: item.recipeNeededQuantityValue,
      unit: item.recipeNeededQuantityUnit,
    );
  }
  return _shoppingOperationalQuantity(item);
}

String? _recipeIngredientIdFor(Ingredient ingredient) {
  final id = ingredient.ingredientId?.trim();
  if (id != null && id.isNotEmpty && id != 'unknown_ingredient') {
    return id;
  }

  final fallback = PantryIngredientIds.localFromDisplayName(
    ingredient.name.isNotEmpty ? ingredient.name : ingredient.displayName,
  );
  return fallback == 'unknown_ingredient' ? null : fallback;
}

class ShoppingListConflictException implements Exception {
  const ShoppingListConflictException();
}

class ShoppingPutAwayResult {
  const ShoppingPutAwayResult({
    required this.addedToPantry,
    required this.keptForRetry,
  });

  final int addedToPantry;
  final int keptForRetry;
}

@visibleForTesting
void mergeShoppingItemIntoList(
  List<ShoppingListItem> items,
  ShoppingListItem nextItem,
) {
  final existingIndex = items.indexWhere((item) {
    final sameIdentity =
        _shoppingIdentityKey(
          ingredientId: item.ingredientId,
          name: item.name,
        ) ==
        _shoppingIdentityKey(
          ingredientId: nextItem.ingredientId,
          name: nextItem.name,
        );
    return sameIdentity && item.isChecked == nextItem.isChecked;
  });

  if (existingIndex == -1) {
    items.add(nextItem);
    return;
  }

  final existing = items[existingIndex];
  final existingParsed = _shoppingOperationalQuantity(existing);
  final nextParsed = _shoppingOperationalQuantity(nextItem);
  final existingCoverage = _shoppingRecipeCoverageQuantity(existing);
  final nextCoverage = _shoppingRecipeCoverageQuantity(nextItem);
  final hasRecipeCoverage =
      existing.recipeNeededQuantityValue > 0 ||
      existing.recipeNeededQuantityUnit.isNotEmpty ||
      nextItem.recipeNeededQuantityValue > 0 ||
      nextItem.recipeNeededQuantityUnit.isNotEmpty;
  final merged = UnitConverter.add(
    existingParsed.quantity,
    existingParsed.unit,
    nextParsed.quantity,
    nextParsed.unit,
  );
  final mergedCoverage = UnitConverter.add(
    existingCoverage.quantity,
    existingCoverage.unit,
    nextCoverage.quantity,
    nextCoverage.unit,
  );

  final mergedPrice = (existing.price == null && nextItem.price == null)
      ? null
      : (existing.price ?? 0) + (nextItem.price ?? 0);

  items[existingIndex] = existing.copyWith(
    quantity: _shoppingQuantityLabel(merged.quantity, merged.unit),
    quantityValue: merged.quantity,
    quantityUnit: merged.unit,
    quantityIntent: _quantityIntentFor(merged.quantity, merged.unit),
    recipeNeededQuantityValue: hasRecipeCoverage
        ? mergedCoverage.quantity
        : existing.recipeNeededQuantityValue,
    recipeNeededQuantityUnit: hasRecipeCoverage
        ? mergedCoverage.unit
        : existing.recipeNeededQuantityUnit,
    recipeNeededQuantityLabel: hasRecipeCoverage
        ? _shoppingQuantityLabel(mergedCoverage.quantity, mergedCoverage.unit)
        : existing.recipeNeededQuantityLabel,
    price: mergedPrice,
    warning: existing.warning ?? nextItem.warning,
    ingredientId: existing.ingredientId ?? nextItem.ingredientId,
    needsMapping: existing.needsMapping && nextItem.needsMapping,
  );
}

@visibleForTesting
Map<String, int> shoppingListItemCounts(Iterable<ShoppingListItem> items) {
  var itemCount = 0;
  var checkedCount = 0;
  for (final item in items) {
    itemCount++;
    if (item.isChecked) checkedCount++;
  }
  return {'itemCount': itemCount, 'checkedCount': checkedCount};
}

@visibleForTesting
({int itemCountDelta, int checkedCountDelta})
shoppingDeleteSummaryDeltaForItems(Iterable<ShoppingListItem> items) {
  var itemCount = 0;
  var checkedCount = 0;
  for (final item in items) {
    itemCount++;
    if (item.isChecked) checkedCount++;
  }
  return (itemCountDelta: -itemCount, checkedCountDelta: -checkedCount);
}

List<String> _uniqueNonEmptyIds(Iterable<String> ids) {
  return ids
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList(growable: false);
}

Iterable<List<T>> _chunks<T>(List<T> values, int size) sync* {
  for (var i = 0; i < values.length; i += size) {
    final end = i + size > values.length ? values.length : i + size;
    yield values.sublist(i, end);
  }
}

@visibleForTesting
bool shoppingItemMapsEqual(
  Map<String, dynamic> first,
  Map<String, dynamic> second,
) {
  if (first.length != second.length) return false;
  for (final entry in first.entries) {
    if (!second.containsKey(entry.key) || second[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

class PersonalizedShoppingRecommendation {
  const PersonalizedShoppingRecommendation({
    required this.ingredientId,
    required this.name,
    required this.quantity,
    required this.category,
    required this.storageType,
    required this.reason,
  });

  final String ingredientId;
  final String name;
  final String quantity;
  final String category;
  final String storageType;
  final String reason;
}

@visibleForTesting
List<PersonalizedShoppingRecommendation>
buildPersonalizedShoppingRecommendations({
  required UserPersonalization personalization,
  required Iterable<PantryLine> pantryLines,
  required Iterable<ShoppingListItem> currentShoppingItems,
  required String languageCode,
  int limit = 8,
}) {
  final candidates = <_ShoppingRecommendationCandidate>[];
  final pantryIds = _availablePantryIngredientIds(pantryLines);
  final shoppingIds = currentShoppingItems
      .where((item) => !item.isChecked)
      .map(
        (item) =>
            item.ingredientId ??
            PantryIngredientIds.localFromDisplayName(item.name),
      )
      .toSet();

  void addCandidate(String key, String reason, int score) {
    final catalog = _shoppingRecommendationCatalog[key];
    if (catalog == null) return;
    final id = PantryIngredientIds.localFromDisplayName(catalog.englishName);
    if (pantryIds.contains(id) || shoppingIds.contains(id)) return;
    if (_blockedByPersonalization(catalog.englishName, personalization)) {
      return;
    }
    candidates.add(
      _ShoppingRecommendationCandidate(
        catalog: catalog,
        reason: reason,
        score: score,
      ),
    );
  }

  // 1. Pantry Restock: Check lines that are out of stock, empty, or decaying
  for (final line in pantryLines) {
    final status = line.status?.toLowerCase().trim() ?? '';
    final isDecayedOrLowConfidence =
        line.quantityConfidence < 0.3 || line.shelfLifeDays <= 0;
    final isOutOfStock =
        status.contains('out') ||
        status.contains('empty') ||
        (line.quantityValue <= 0 && line.quantityConfidence > 0.3) ||
        (status != 'in_stock' && line.effectiveConfidence < 0.4);

    if (isOutOfStock || isDecayedOrLowConfidence) {
      final key =
          _recommendationKeyFor(line.displayName) ??
          _recommendationKeyFor(line.ingredientId);
      if (key != null) {
        addCandidate(
          key,
          _localizedRecommendationReason('pantry_restock', languageCode),
          100,
        );
      }
    }
  }

  // 2. Regional & Cuisine Gaps
  for (final staple in personalization.computedStaples) {
    final key = _recommendationKeyFor(staple);
    if (key != null) {
      addCandidate(
        key,
        _localizedRecommendationReason('pantry_gap', languageCode),
        90,
      );
    }
  }

  // 3. User Primary Goals (Health, Budget, Protein, Fast)
  for (final goal in personalization.primaryGoals) {
    final lowerGoal = goal.toLowerCase();
    if (lowerGoal.contains('protein') ||
        lowerGoal.contains('muscle') ||
        lowerGoal.contains('fit')) {
      addCandidate(
        'eggs',
        _localizedRecommendationReason('goal_protein', languageCode),
        85,
      );
      addCandidate(
        'chicken',
        _localizedRecommendationReason('goal_protein', languageCode),
        84,
      );
      addCandidate(
        'tofu',
        _localizedRecommendationReason('goal_protein', languageCode),
        80,
      );
      addCandidate(
        'tempeh',
        _localizedRecommendationReason('goal_protein', languageCode),
        78,
      );
    } else if (lowerGoal.contains('quick') ||
        lowerGoal.contains('cepat') ||
        lowerGoal.contains('easy')) {
      addCandidate(
        'pasta',
        _localizedRecommendationReason('goal_quick', languageCode),
        82,
      );
      addCandidate(
        'eggs',
        _localizedRecommendationReason('goal_quick', languageCode),
        80,
      );
      addCandidate(
        'bread',
        _localizedRecommendationReason('goal_quick', languageCode),
        75,
      );
    } else if (lowerGoal.contains('budget') ||
        lowerGoal.contains('hemat') ||
        lowerGoal.contains('cheap')) {
      addCandidate(
        'tofu',
        _localizedRecommendationReason('goal_budget', languageCode),
        85,
      );
      addCandidate(
        'tempeh',
        _localizedRecommendationReason('goal_budget', languageCode),
        85,
      );
      addCandidate(
        'rice',
        _localizedRecommendationReason('goal_budget', languageCode),
        80,
      );
      addCandidate(
        'eggs',
        _localizedRecommendationReason('goal_budget', languageCode),
        78,
      );
    } else if (lowerGoal.contains('health') ||
        lowerGoal.contains('sehat') ||
        lowerGoal.contains('diet')) {
      addCandidate(
        'avocado',
        _localizedRecommendationReason('goal_healthy', languageCode),
        82,
      );
      addCandidate(
        'olive_oil',
        _localizedRecommendationReason('goal_healthy', languageCode),
        80,
      );
      addCandidate(
        'tomatoes',
        _localizedRecommendationReason('goal_healthy', languageCode),
        78,
      );
    }
  }

  // 4. Shopping Habits & Household Size
  final joinedHabits = personalization.shoppingHabits.join(' ').toLowerCase();
  if (joinedHabits.contains('bulk') || joinedHabits.contains('monthly')) {
    addCandidate(
      'rice',
      _localizedRecommendationReason('shopping_habit', languageCode),
      80,
    );
    addCandidate(
      'cooking_oil',
      _localizedRecommendationReason('shopping_habit', languageCode),
      72,
    );
  }

  if (personalization.householdSize >= 3) {
    addCandidate(
      'eggs',
      _localizedRecommendationReason('household_size', languageCode),
      68,
    );
  }

  // 5. Cold-Start Fallback (Collective Regional Basket)
  if (candidates.isEmpty) {
    for (final key in _fallbackRecommendationKeys(personalization.region)) {
      final catalog = _shoppingRecommendationCatalog[key];
      if (catalog == null) continue;
      final id = PantryIngredientIds.localFromDisplayName(catalog.englishName);
      if (shoppingIds.contains(id) || pantryIds.contains(id)) continue;
      if (_blockedByPersonalization(catalog.englishName, personalization)) {
        continue;
      }
      candidates.add(
        _ShoppingRecommendationCandidate(
          catalog: catalog,
          reason: _localizedRecommendationReason('cold_start', languageCode),
          score: 30,
        ),
      );
    }
  }

  candidates.sort((a, b) => b.score.compareTo(a.score));

  final deduped = <String, PersonalizedShoppingRecommendation>{};
  for (final candidate in candidates) {
    final catalog = candidate.catalog;
    final id = PantryIngredientIds.localFromDisplayName(catalog.englishName);
    deduped.putIfAbsent(
      id,
      () => PersonalizedShoppingRecommendation(
        ingredientId: id,
        name: catalog.localizedName(languageCode),
        quantity: catalog.quantityFor(personalization),
        category: catalog.category,
        storageType: catalog.storageType,
        reason: candidate.reason,
      ),
    );
    if (deduped.length >= limit) break;
  }

  return deduped.values.toList(growable: false);
}

class _ShoppingRecommendationCandidate {
  const _ShoppingRecommendationCandidate({
    required this.catalog,
    required this.reason,
    required this.score,
  });

  final _ShoppingRecommendationCatalogItem catalog;
  final String reason;
  final int score;
}

class _ShoppingRecommendationCatalogItem {
  const _ShoppingRecommendationCatalogItem({
    required this.englishName,
    required this.indonesianName,
    required this.defaultQuantity,
    required this.category,
    required this.storageType,
    this.usQuantity,
    this.bulkQuantity,
  });

  final String englishName;
  final String indonesianName;
  final String defaultQuantity;
  final String? usQuantity;
  final String? bulkQuantity;
  final String category;
  final String storageType;

  String localizedName(String languageCode) {
    return languageCode == 'id' ? indonesianName : englishName;
  }

  String quantityFor(UserPersonalization personalization) {
    final habits = personalization.shoppingHabits.join(' ').toLowerCase();
    if (bulkQuantity != null &&
        (habits.contains('bulk') || habits.contains('monthly'))) {
      return bulkQuantity!;
    }
    final region = personalization.region.toLowerCase();
    if (usQuantity != null &&
        (region == 'usa' || region.contains('united states'))) {
      return usQuantity!;
    }
    return defaultQuantity;
  }
}

const _shoppingRecommendationCatalog = {
  'rice': _ShoppingRecommendationCatalogItem(
    englishName: 'Rice',
    indonesianName: 'Beras',
    defaultQuantity: '1 kg',
    bulkQuantity: '5 kg',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'shallots': _ShoppingRecommendationCatalogItem(
    englishName: 'Shallots',
    indonesianName: 'Bawang merah',
    defaultQuantity: '250 g',
    category: 'Produce',
    storageType: 'Dry',
  ),
  'chili': _ShoppingRecommendationCatalogItem(
    englishName: 'Chili',
    indonesianName: 'Cabai',
    defaultQuantity: '100 g',
    category: 'Produce',
    storageType: 'Fridge',
  ),
  'cooking_oil': _ShoppingRecommendationCatalogItem(
    englishName: 'Cooking Oil',
    indonesianName: 'Minyak goreng',
    defaultQuantity: '1 l',
    bulkQuantity: '2 l',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'salt': _ShoppingRecommendationCatalogItem(
    englishName: 'Salt',
    indonesianName: 'Garam',
    defaultQuantity: '1 pack',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'sugar': _ShoppingRecommendationCatalogItem(
    englishName: 'Sugar',
    indonesianName: 'Gula',
    defaultQuantity: '1 kg',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'bread': _ShoppingRecommendationCatalogItem(
    englishName: 'Bread',
    indonesianName: 'Roti',
    defaultQuantity: '1 loaf',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'milk': _ShoppingRecommendationCatalogItem(
    englishName: 'Milk',
    indonesianName: 'Susu',
    defaultQuantity: '1 l',
    usQuantity: '1 gal',
    category: 'Dairy',
    storageType: 'Fridge',
  ),
  'eggs': _ShoppingRecommendationCatalogItem(
    englishName: 'Eggs',
    indonesianName: 'Telur',
    defaultQuantity: '6 pcs',
    usQuantity: '1 dozen',
    bulkQuantity: '1 dozen',
    category: 'Protein',
    storageType: 'Fridge',
  ),
  'butter': _ShoppingRecommendationCatalogItem(
    englishName: 'Butter',
    indonesianName: 'Mentega',
    defaultQuantity: '1 pack',
    usQuantity: '1 stick',
    category: 'Dairy',
    storageType: 'Fridge',
  ),
  'potatoes': _ShoppingRecommendationCatalogItem(
    englishName: 'Potatoes',
    indonesianName: 'Kentang',
    defaultQuantity: '1 kg',
    usQuantity: '5 lbs',
    category: 'Produce',
    storageType: 'Dry',
  ),
  'flour': _ShoppingRecommendationCatalogItem(
    englishName: 'Flour',
    indonesianName: 'Tepung',
    defaultQuantity: '1 kg',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'pasta': _ShoppingRecommendationCatalogItem(
    englishName: 'Pasta',
    indonesianName: 'Pasta',
    defaultQuantity: '500 g',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'olive_oil': _ShoppingRecommendationCatalogItem(
    englishName: 'Olive Oil',
    indonesianName: 'Minyak zaitun',
    defaultQuantity: '1 bottle',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'garlic': _ShoppingRecommendationCatalogItem(
    englishName: 'Garlic',
    indonesianName: 'Bawang putih',
    defaultQuantity: '1 bulb',
    category: 'Produce',
    storageType: 'Dry',
  ),
  'onions': _ShoppingRecommendationCatalogItem(
    englishName: 'Onions',
    indonesianName: 'Bawang bombai',
    defaultQuantity: '2 pcs',
    category: 'Produce',
    storageType: 'Dry',
  ),
  'soy_sauce': _ShoppingRecommendationCatalogItem(
    englishName: 'Soy Sauce',
    indonesianName: 'Kecap asin',
    defaultQuantity: '1 bottle',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'miso': _ShoppingRecommendationCatalogItem(
    englishName: 'Miso',
    indonesianName: 'Miso',
    defaultQuantity: '1 pack',
    category: 'Pantry',
    storageType: 'Fridge',
  ),
  'beans': _ShoppingRecommendationCatalogItem(
    englishName: 'Beans',
    indonesianName: 'Kacang',
    defaultQuantity: '1 can',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'tortillas': _ShoppingRecommendationCatalogItem(
    englishName: 'Tortillas',
    indonesianName: 'Tortilla',
    defaultQuantity: '1 pack',
    category: 'Pantry',
    storageType: 'Dry',
  ),
  'avocado': _ShoppingRecommendationCatalogItem(
    englishName: 'Avocado',
    indonesianName: 'Alpukat',
    defaultQuantity: '2 pcs',
    category: 'Produce',
    storageType: 'Dry',
  ),
  'chicken': _ShoppingRecommendationCatalogItem(
    englishName: 'Chicken',
    indonesianName: 'Daging ayam',
    defaultQuantity: '1 kg',
    bulkQuantity: '2 kg',
    category: 'Protein',
    storageType: 'Fridge',
  ),
  'beef': _ShoppingRecommendationCatalogItem(
    englishName: 'Beef',
    indonesianName: 'Daging sapi',
    defaultQuantity: '500 g',
    category: 'Protein',
    storageType: 'Fridge',
  ),
  'tofu': _ShoppingRecommendationCatalogItem(
    englishName: 'Tofu',
    indonesianName: 'Tahu',
    defaultQuantity: '1 pack',
    category: 'Protein',
    storageType: 'Fridge',
  ),
  'tempeh': _ShoppingRecommendationCatalogItem(
    englishName: 'Tempeh',
    indonesianName: 'Tempe',
    defaultQuantity: '1 pack',
    category: 'Protein',
    storageType: 'Fridge',
  ),
  'tomatoes': _ShoppingRecommendationCatalogItem(
    englishName: 'Tomatoes',
    indonesianName: 'Tomat',
    defaultQuantity: '500 g',
    category: 'Produce',
    storageType: 'Fridge',
  ),
  'oats': _ShoppingRecommendationCatalogItem(
    englishName: 'Oats',
    indonesianName: 'Havermut',
    defaultQuantity: '500 g',
    category: 'Pantry',
    storageType: 'Dry',
  ),
};

String? _recommendationKeyFor(String value) {
  final normalized = PantryIngredientIds.localFromDisplayName(value);
  const aliases = {
    'beras': 'rice',
    'white_rice': 'rice',
    'rice': 'rice',
    'shallot': 'shallots',
    'shallots': 'shallots',
    'shallot_onion': 'shallots',
    'chili': 'chili',
    'chilli': 'chili',
    'bird_eye_chili': 'chili',
    'curly_red_chili': 'chili',
    'large_red_chili': 'chili',
    'cooking_oil': 'cooking_oil',
    'oil': 'cooking_oil',
    'salt': 'salt',
    'sugar': 'sugar',
    'white_sugar': 'sugar',
    'bread': 'bread',
    'milk': 'milk',
    'fresh_milk': 'milk',
    'eggs': 'eggs',
    'egg': 'eggs',
    'chicken_egg': 'eggs',
    'duck_egg': 'eggs',
    'butter': 'butter',
    'potatoes': 'potatoes',
    'potato': 'potatoes',
    'flour': 'flour',
    'wheat_flour': 'flour',
    'pasta': 'pasta',
    'olive_oil': 'olive_oil',
    'garlic': 'garlic',
    'onion': 'onions',
    'onions': 'onions',
    'red_onion': 'onions',
    'soy_sauce': 'soy_sauce',
    'sweet_soy_sauce': 'soy_sauce',
    'miso': 'miso',
    'beans': 'beans',
    'tortillas': 'tortillas',
    'avocado': 'avocado',
    'chicken': 'chicken',
    'whole_chicken': 'chicken',
    'ayam': 'chicken',
    'beef': 'beef',
    'sapi': 'beef',
    'tofu': 'tofu',
    'white_tofu': 'tofu',
    'yellow_tofu': 'tofu',
    'tahu': 'tofu',
    'tempeh': 'tempeh',
    'tempe': 'tempeh',
    'tomato': 'tomatoes',
    'tomatoes': 'tomatoes',
    'tomat': 'tomatoes',
    'oat': 'oats',
    'oats': 'oats',
    'oatmeal': 'oats',
    'havermut': 'oats',
  };
  return aliases[normalized] ??
      (_shoppingRecommendationCatalog.containsKey(normalized)
          ? normalized
          : null);
}

Set<String> _availablePantryIngredientIds(Iterable<PantryLine> pantryLines) {
  final ids = <String>{};
  for (final line in pantryLines) {
    final status = line.status?.toLowerCase().trim() ?? '';
    if (status.contains('out') || status.contains('empty')) continue;
    if (line.quantityValue <= 0 && line.quantityConfidence > 0.3) continue;
    if (status != 'in_stock' && line.effectiveConfidence < 0.4) continue;
    if (line.shelfLifeDays <= 0) continue;
    final id = line.ingredientId.trim().isNotEmpty
        ? line.ingredientId
        : PantryIngredientIds.localFromDisplayName(line.displayName);
    if (id.trim().isNotEmpty) {
      ids.add(PantryIngredientIds.localFromDisplayName(id));
      ids.add(id.toLowerCase().trim());
      ids.add(line.displayName.toLowerCase().trim());
    }
  }
  return ids;
}

bool _blockedByPersonalization(
  String itemName,
  UserPersonalization personalization,
) {
  final lowerName = itemName.toLowerCase();
  final joinedDiet = personalization.dietaryPreferences.join(' ').toLowerCase();
  if (joinedDiet.contains('vegan') &&
      const [
        'eggs',
        'egg',
        'milk',
        'butter',
        'cheese',
        'ghee',
        'chicken',
        'beef',
        'meat',
        'fish',
      ].any(lowerName.contains)) {
    return true;
  }
  if (joinedDiet.contains('vegetarian') &&
      const [
        'chicken',
        'beef',
        'meat',
        'fish',
        'pork',
      ].any(lowerName.contains)) {
    return true;
  }
  for (final prohibition in personalization.foodProhibitions) {
    if (prohibition.trim().isNotEmpty &&
        lowerName.contains(prohibition.toLowerCase().trim())) {
      return true;
    }
  }
  for (final allergy in personalization.allergies) {
    if (AllergenDictionary.matchesAllergy(allergy, itemName)) return true;
  }
  return false;
}

List<String> _fallbackRecommendationKeys(String region) {
  final lower = region.toLowerCase();
  if (lower.contains('indonesia')) {
    return const [
      'rice',
      'cooking_oil',
      'shallots',
      'garlic',
      'chili',
      'salt',
      'sugar',
      'eggs',
    ];
  }
  if (lower == 'usa' || lower.contains('united states')) {
    return const [
      'bread',
      'eggs',
      'milk',
      'potatoes',
      'flour',
      'butter',
      'chicken',
    ];
  }
  if (lower.contains('uk') || lower.contains('europe')) {
    return const ['pasta', 'olive_oil', 'garlic', 'onions', 'bread', 'eggs'];
  }
  return const ['rice', 'garlic', 'salt', 'cooking_oil', 'eggs', 'flour'];
}

String _localizedRecommendationReason(String key, String languageCode) {
  final isId = languageCode == 'id';
  return switch (key) {
    'pantry_restock' =>
      isId
          ? 'Disarankan: perlu restock dari dapur'
          : 'Suggested: pantry restock needed',
    'pantry_gap' =>
      isId ? 'Disarankan: belum ada di dapur' : 'Suggested: pantry gap',
    'shopping_habit' =>
      isId
          ? 'Disarankan: cocok dengan kebiasaan belanja'
          : 'Suggested: fits your shopping habit',
    'household_size' =>
      isId
          ? 'Disarankan: cocok untuk ukuran rumah'
          : 'Suggested: fits your household size',
    'goal_protein' =>
      isId
          ? 'Disarankan: mendukung target tinggi protein'
          : 'Suggested: supports high-protein goal',
    'goal_budget' =>
      isId
          ? 'Disarankan: hemat & bergizi tinggi'
          : 'Suggested: budget-friendly essential',
    'goal_quick' =>
      isId
          ? 'Disarankan: bahan masak cepat & praktis'
          : 'Suggested: quick & easy cooking staple',
    'goal_healthy' =>
      isId
          ? 'Disarankan: mendukung pola makan sehat'
          : 'Suggested: supports healthy eating',
    _ =>
      isId
          ? 'Disarankan: bahan pokok wilayah'
          : 'Suggested: regional starter staple',
  };
}

final shoppingListProvider = StreamProvider<List<ShoppingListItem>>((ref) {
  final isLoading = ref.watch(authIsLoadingProvider);
  if (isLoading) {
    return const Stream.empty();
  }
  final uid = verifiedAuthenticatedUid(ref);
  final householdKey = ref.watch(currentUserHouseholdKeyProvider);
  if (uid == null || householdKey == null) {
    return Stream.value(const <ShoppingListItem>[]);
  }
  return resilientFirestoreStream(
    ref
        .watch(pantryHouseholdIdProvider(householdKey).future)
        .asStream()
        .asyncExpand((householdId) {
      return FirebaseFirestore.instance
          .collection('shopping_lists')
          .doc(householdId)
          .collection('items')
          .snapshots()
          .map((snapshot) {
            final items = snapshot.docs
                .map((doc) => ShoppingListItem.fromMap(doc.data()))
                .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
                .toList();
            items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
            return items;
          });
    }),
    fallback: const <ShoppingListItem>[],
    contextLabel: 'shopping_lists($uid)',
  );
});

final shoppingListControllerProvider = Provider<ShoppingListController>((ref) {
  return ShoppingListController(ref);
});

enum ReceiptProcessingStage { optimizing, charging, reading, reviewing, adding }

typedef ReceiptProcessingStageCallback =
    void Function(ReceiptProcessingStage stage);

class PendingReceiptShoppingBatch {
  const PendingReceiptShoppingBatch({
    required this.drafts,
    required this.spend,
    this.receiptData,
  });

  final List<ReceiptShoppingDraft> drafts;
  final AiCreditSpend? spend;
  final ReceiptData? receiptData;

  String? get storeName => receiptData?.storeName;

  List<UnifiedItemData> toReviewItems() {
    return [
      for (final draft in drafts)
        UnifiedItemData(
          sourceId: draft.reviewId,
          name: draft.item.name,
          quantity: draft.item.quantityValue,
          unit: draft.item.quantityUnit,
          note: draft.item.warning,
          status: draft.reviewStatus,
          category: draft.item.category,
          storageType: draft.item.storageType,
          price: draft.item.price,
          currency: draft.item.currency,
          city: draft.item.city,
          district: draft.item.district,
          subdistrict: draft.item.subdistrict,
          storeName: draft.item.storeName ?? receiptData?.storeName,
          storeType: draft.item.storeType,
        ),
    ];
  }
}

class ReceiptShoppingDraft {
  const ReceiptShoppingDraft({
    required this.reviewId,
    required this.item,
    required this.reviewStatus,
  });

  final String reviewId;
  final ShoppingListItem item;
  final double reviewStatus;
}

List<ShoppingListItem> buildReviewedReceiptShoppingItems({
  required List<ReceiptShoppingDraft> drafts,
  required List<UnifiedItemData> reviewedItems,
  required int createdAt,
}) {
  if (drafts.isEmpty || reviewedItems.isEmpty) {
    return const <ShoppingListItem>[];
  }

  final draftsById = {for (final draft in drafts) draft.reviewId: draft};
  final nextItems = <ShoppingListItem>[];

  for (final reviewed in reviewedItems) {
    final sourceId = reviewed.sourceId;
    if (sourceId == null || sourceId.isEmpty) continue;
    final draft = draftsById[sourceId];
    if (draft == null) continue;

    final name = reviewed.name.trim();
    if (name.isEmpty) continue;
    final quantity = _shoppingQuantityLabel(reviewed.quantity, reviewed.unit);
    final createdAtForRow = createdAt + nextItems.length;

    nextItems.add(
      draft.item.copyWith(
        id: createdAtForRow.toString(),
        name: name,
        quantity: quantity,
        quantityValue: reviewed.quantity,
        quantityUnit: reviewed.unit.trim(),
        quantityIntent: _quantityIntentFor(reviewed.quantity, reviewed.unit),
        createdAt: createdAtForRow,
        category: reviewed.category,
        storageType: reviewed.storageType,
        price: reviewed.price ?? draft.item.price,
        currency: reviewed.currency ?? draft.item.currency,
        city: reviewed.city ?? draft.item.city,
        district: reviewed.district ?? draft.item.district,
        subdistrict: reviewed.subdistrict ?? draft.item.subdistrict,
        storeName: reviewed.storeName ?? draft.item.storeName,
        storeType: reviewed.storeType ?? draft.item.storeType,
        receiptId: draft.item.receiptId,
      ),
    );
  }

  return nextItems;
}

List<String> reviewedShoppingRemovalIds({
  required List<UnifiedItemData> reviewedItems,
  required List<ShoppingListItem> currentItems,
}) {
  final removeNames = reviewedItems
      .where((item) => item.isRemove)
      .map((item) => item.name.toLowerCase().trim())
      .where((name) => name.isNotEmpty)
      .toSet();
  if (removeNames.isEmpty) return const <String>[];

  return currentItems
      .where((item) => removeNames.contains(item.name.toLowerCase().trim()))
      .map((item) => item.id)
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList(growable: false);
}

class ShoppingListController {
  const ShoppingListController(this._ref);

  final Ref _ref;

  Future<void> addItem({
    required String name,
    String quantity = '',
    String? category,
    String? storageType,
    double? price,
    String? currency,
    String? city,
    String? district,
    String? subdistrict,
    bool isChecked = false,
    String? ingredientId,
    bool? needsMapping,
    String? storeName,
    String? storeType,
    String? receiptId,
  }) async {
    final input = quantity.isEmpty ? name : '$quantity $name';
    final parsed = UnitConverter.parseSmart(input);
    if (parsed.name.isEmpty) return;

    final analysis = IngredientAnalyzer.analyze(parsed.name);
    final personalization =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final warning = _personalizationWarning(parsed.name, personalization);

    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);

    final (:resolvedIngredientId, :resolvedNeedsMapping) =
        await _resolveIngredientAndMapping(
          pantryIngredientService: pantryIngredientService,
          name: parsed.name,
          ingredientId: ingredientId,
          needsMapping: needsMapping,
        );

    final user = _ref.read(authStateProvider).value;
    final userName = user != null
        ? (user.displayName.isNotEmpty ? user.displayName : user.username)
        : null;
    final now = DateTime.now().microsecondsSinceEpoch;
    final qtyLabel = _shoppingQuantityLabel(parsed.quantity, parsed.unit);
    final item = ShoppingListItem(
      id: now.toString(),
      name: parsed.name,
      quantity: qtyLabel,
      quantityValue: parsed.quantity,
      quantityUnit: parsed.unit,
      quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
      category: category ?? analysis.category,
      storageType: storageType ?? analysis.storageType,
      isChecked: isChecked,
      pantrySynced: false,
      createdAt: now,
      price: price,
      currency: currency ?? 'IDR',
      city: city,
      district: district,
      subdistrict: subdistrict,
      warning: warning,
      ingredientId: resolvedIngredientId,
      needsMapping: resolvedNeedsMapping,
      addedByUserId: user?.id,
      addedByName: userName,
      storeName: storeName,
      storeType: storeType,
      receiptId: receiptId,
    );

    await _mergeShoppingItems([item]);
  }

  /// Adds multiple shopping items in a single batched merge transaction,
  /// resolving ingredient metadata in parallel rather than sequentially.
  Future<int> addItems(
    List<
      ({
        String name,
        String quantity,
        String? category,
        String? storageType,
        double? price,
        String? currency,
        String? ingredientId,
        bool? needsMapping,
      })
    >
    inputs, {
    String? storeName,
  }) async {
    if (inputs.isEmpty) return 0;

    final personalization =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);
    final user = _ref.read(authStateProvider).value;
    final userName = user != null
        ? (user.displayName.isNotEmpty ? user.displayName : user.username)
        : null;
    final now = DateTime.now().microsecondsSinceEpoch;

    final resolvedItems = await Future.wait(
      inputs.asMap().entries.map((entry) async {
        final idx = entry.key;
        final data = entry.value;
        final input = data.quantity.isEmpty
            ? data.name
            : '${data.quantity} ${data.name}';
        final parsed = UnitConverter.parseSmart(input);
        if (parsed.name.isEmpty) return null;

        final analysis = IngredientAnalyzer.analyze(parsed.name);
        final warning = _personalizationWarning(parsed.name, personalization);
        final (:resolvedIngredientId, :resolvedNeedsMapping) =
            await _resolveIngredientAndMapping(
              pantryIngredientService: pantryIngredientService,
              name: parsed.name,
              ingredientId: data.ingredientId,
              needsMapping: data.needsMapping,
            );

        final createdAt = now + idx;
        return ShoppingListItem(
          id: createdAt.toString(),
          name: parsed.name,
          quantity: _shoppingQuantityLabel(parsed.quantity, parsed.unit),
          quantityValue: parsed.quantity,
          quantityUnit: parsed.unit,
          quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
          category: data.category ?? analysis.category,
          storageType: data.storageType ?? analysis.storageType,
          isChecked: false,
          pantrySynced: false,
          createdAt: createdAt,
          price: data.price,
          currency: data.currency ?? 'IDR',
          warning: warning,
          ingredientId: resolvedIngredientId,
          needsMapping: resolvedNeedsMapping,
          addedByUserId: user?.id,
          addedByName: userName,
          storeName: storeName,
        );
      }),
    );

    final nextItems = resolvedItems.whereType<ShoppingListItem>().toList();
    if (nextItems.isEmpty) return 0;
    await _mergeShoppingItems(nextItems);
    return nextItems.length;
  }

  Future<({String? resolvedIngredientId, bool resolvedNeedsMapping})>
  _resolveIngredientAndMapping({
    required PantryIngredientService pantryIngredientService,
    required String name,
    String? ingredientId,
    bool? needsMapping,
  }) async {
    final hasExplicitId =
        ingredientId != null &&
        ingredientId.trim().isNotEmpty &&
        ingredientId.trim() != 'unknown_ingredient';

    if (hasExplicitId && needsMapping != null) {
      return (
        resolvedIngredientId: ingredientId.trim(),
        resolvedNeedsMapping: needsMapping,
      );
    }

    final cleanSlug = PantryIngredientIds.localFromDisplayName(name);
    final brandFuture = hasExplicitId
        ? Future<String?>.value(ingredientId.trim())
        : pantryIngredientService.resolveBrandToIngredient(name);
    final slugFuture = needsMapping != null
        ? Future<bool>.value(!needsMapping)
        : pantryIngredientService.ingredientDocExists(cleanSlug);

    final results = await Future.wait<Object?>([brandFuture, slugFuture]);
    final resolvedId = results[0] as String?;
    final slugExists = results[1] as bool;

    if (needsMapping != null) {
      return (
        resolvedIngredientId: resolvedId,
        resolvedNeedsMapping: needsMapping,
      );
    }
    if (slugExists || (resolvedId != null && resolvedId.isNotEmpty)) {
      return (resolvedIngredientId: resolvedId, resolvedNeedsMapping: false);
    }

    final aliasExists = await pantryIngredientService.ingredientAliasExists(
      name,
    );
    return (
      resolvedIngredientId: resolvedId,
      resolvedNeedsMapping: !aliasExists,
    );
  }

  Future<void> applyReviewedShoppingItems({
    required List<UnifiedItemData> reviewedItems,
    required List<ShoppingListItem> currentItems,
  }) async {
    final validItems = reviewedItems
        .where((item) => item.name.trim().isNotEmpty)
        .toList(growable: false);
    if (validItems.isEmpty) return;

    final removalIds = reviewedShoppingRemovalIds(
      reviewedItems: validItems,
      currentItems: currentItems,
    );
    if (removalIds.isNotEmpty) {
      await deleteItems(removalIds);
    }

    final addItems = validItems
        .where((item) => !item.isRemove)
        .toList(growable: false);
    if (addItems.isEmpty) return;

    final personalization =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);
    final now = DateTime.now().microsecondsSinceEpoch;
    final resolvedItems = await Future.wait(
      addItems.asMap().entries.map((entry) async {
        final idx = entry.key;
        final data = entry.value;
        final quantityLabel = _shoppingQuantityLabel(data.quantity, data.unit);
        final input = quantityLabel.isEmpty
            ? data.name
            : '$quantityLabel ${data.name}';
        final parsed = UnitConverter.parseSmart(input);
        if (parsed.name.isEmpty) return null;

        final analysis = IngredientAnalyzer.analyze(parsed.name);
        final (:resolvedIngredientId, :resolvedNeedsMapping) =
            await _resolveIngredientAndMapping(
              pantryIngredientService: pantryIngredientService,
              name: parsed.name,
            );
        final warning = _personalizationWarning(parsed.name, personalization);
        final createdAt = now + idx;

        return ShoppingListItem(
          id: createdAt.toString(),
          name: parsed.name,
          quantity: _shoppingQuantityLabel(parsed.quantity, parsed.unit),
          quantityValue: parsed.quantity,
          quantityUnit: parsed.unit,
          quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
          category: data.category ?? analysis.category,
          storageType: data.storageType ?? analysis.storageType,
          isChecked: false,
          pantrySynced: false,
          createdAt: createdAt,
          price: data.price,
          currency: data.currency ?? 'IDR',
          warning: _combineWarnings([data.note, warning]),
          ingredientId: resolvedIngredientId,
          needsMapping: resolvedNeedsMapping,
          city: data.city,
          district: data.district,
          subdistrict: data.subdistrict,
          storeName: data.storeName,
          storeType: data.storeType,
        );
      }),
    );

    final nextItems = resolvedItems.whereType<ShoppingListItem>().toList();
    await _mergeShoppingItems(nextItems);
  }

  Future<int> processReceiptImage(
    Uint8List imageBytes, {
    ReceiptProcessingStageCallback? onStage,
  }) async {
    final batch = await prepareReceiptImage(imageBytes, onStage: onStage);
    if (batch == null) return 0;

    onStage?.call(ReceiptProcessingStage.adding);
    return commitReviewedReceiptBatch(batch, batch.toReviewItems());
  }

  Future<PendingReceiptShoppingBatch?> prepareReceiptImage(
    Uint8List imageBytes, {
    ReceiptProcessingStageCallback? onStage,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return null;

    onStage?.call(ReceiptProcessingStage.optimizing);
    final optimizedImage = await _ref
        .read(imageOptimizationServiceProvider)
        .optimizeReceiptImage(imageBytes);
    final receiptHash = sha256.convert(optimizedImage.bytes).toString();

    final personalization =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final fallbackCurrency = UserPersonalization.inferCurrencyForRegion(
      personalization.region,
    );

    // Tier 1 (0 Sparks, on-device): ML Kit OCR + Indonesian retail regex.
    onStage?.call(ReceiptProcessingStage.reading);
    var ocrText = '';
    if (!kIsWeb) {
      final ocrService = _ref.read(onDeviceOcrServiceProvider);
      try {
        ocrText = await ocrService.recognizeTextFromBytes(optimizedImage.bytes);
      } catch (_) {
        ocrText = '';
      }
      final tier1Data = ocrService.tryParseIndonesianSupermarket(ocrText);
      if (tier1Data != null && tier1Data.items.isNotEmpty) {
        onStage?.call(ReceiptProcessingStage.reviewing);
        return _buildPendingReceiptBatch(
          data: tier1Data,
          spend: null,
          receiptHash: receiptHash,
          personalization: personalization,
        );
      }
    }

    // Tiers 2 & 3 cost 1 Spark only after Tier 1 misses.
    onStage?.call(ReceiptProcessingStage.charging);
    final creditResult = await _ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: AiCreditAction.receiptOcr,
          sourceId: 'receipt_$receiptHash',
        );
    if (!creditResult.allowed) {
      throw AiCreditException(
        creditResult.reason ?? AiCreditDenialReason.unknown,
      );
    }

    final parser = _ref.read(receiptParserServiceProvider);
    try {
      onStage?.call(ReceiptProcessingStage.reading);
      ReceiptData? data;

      // Tier 2 (Fast Text AI, 1 Spark, Global): parse cleaned OCR text when legible.
      final nonEmptyOcrLines = ocrText
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .length;
      if (nonEmptyOcrLines >= 3) {
        data = await parser.parseFromOcrText(
          ocrText,
          fallbackCurrency: fallbackCurrency,
        );
      }

      // Tier 3 (Vision AI fallback, 1 Spark): needed for web uploads or noisy photos.
      if (data == null || data.items.isEmpty) {
        data = await parser.parse(
          optimizedImage.bytes,
          fallbackCurrency: fallbackCurrency,
        );
      }

      if (data == null || data.items.isEmpty) {
        await refundReceiptBatch(
          PendingReceiptShoppingBatch(
            drafts: const [],
            spend: creditResult.spend,
          ),
        );
        return null;
      }

      onStage?.call(ReceiptProcessingStage.reviewing);
      final batch = await _buildPendingReceiptBatch(
        data: data,
        spend: creditResult.spend,
        receiptHash: receiptHash,
        personalization: personalization,
      );
      if (batch == null) {
        await refundReceiptBatch(
          PendingReceiptShoppingBatch(
            drafts: const [],
            spend: creditResult.spend,
          ),
        );
        return null;
      }
      return batch;
    } catch (_) {
      await refundReceiptBatch(
        PendingReceiptShoppingBatch(
          drafts: const [],
          spend: creditResult.spend,
        ),
      );
      rethrow;
    }
  }

  Future<PendingReceiptShoppingBatch?> _buildPendingReceiptBatch({
    required ReceiptData data,
    required AiCreditSpend? spend,
    required String receiptHash,
    required UserPersonalization personalization,
  }) async {
    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);
    final skuIntelligenceService = _ref.read(skuIntelligenceServiceProvider);
    final now = DateTime.now().microsecondsSinceEpoch;
    final resolvedDrafts = await Future.wait(
      data.items.asMap().entries.map((entry) async {
        final idx = entry.key;
        final receiptItem = entry.value;
        final input =
            '${receiptItem.quantity} ${receiptItem.unit} ${receiptItem.name}';
        final parsed = UnitConverter.parseSmart(input);
        if (parsed.name.isEmpty) return null;

        final analysis = IngredientAnalyzer.analyze(parsed.name);
        final hasStore = data.storeName != null && data.storeName!.isNotEmpty;
        final lookupResults = await Future.wait<Object?>([
          pantryIngredientService.resolveBrandToIngredient(parsed.name),
          if (hasStore)
            skuIntelligenceService.matchReceiptLineItem(
              rawLine: receiptItem.rawLine.isNotEmpty
                  ? receiptItem.rawLine
                  : parsed.name,
              storeNameOrChain: data.storeName!,
              price: receiptItem.price > 0 ? receiptItem.price : null,
            ),
        ]);
        var resolvedIngredientId = lookupResults[0] as String?;
        var matchedExactPosAlias = false;
        if (hasStore) {
          final skuMatch = lookupResults[1]! as SkuMatchResult;
          if (skuMatch.confidenceType == SkuMatchConfidence.exactAlias &&
              skuMatch.matchedSku != null) {
            resolvedIngredientId = skuMatch.matchedSku!.ingredientId;
            matchedExactPosAlias = true;
          }
        }

        final ingredientId =
            resolvedIngredientId ??
            PantryIngredientIds.localFromDisplayName(parsed.name);
        final quantity = _shoppingQuantityLabel(parsed.quantity, parsed.unit);
        final receiptWarning = _receiptReviewWarning(receiptItem, data);
        final personalizationWarning = _personalizationWarning(
          parsed.name,
          personalization,
        );
        final reviewId = 'receipt:${now + idx}';
        return ReceiptShoppingDraft(
          reviewId: reviewId,
          reviewStatus: receiptItem.needsReview && !matchedExactPosAlias
              ? receiptItem.confidence.clamp(0, 0.5).toDouble()
              : receiptItem.confidence.clamp(0.75, 1).toDouble(),
          item: ShoppingListItem(
            id: '${now + idx}',
            name: parsed.name,
            quantity: quantity,
            quantityValue: parsed.quantity,
            quantityUnit: parsed.unit,
            quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
            category: receiptItem.category.isNotEmpty
                ? receiptItem.category
                : analysis.category,
            storageType: analysis.storageType,
            isChecked: !receiptItem.needsReview || matchedExactPosAlias,
            pantrySynced: false,
            createdAt: now + idx,
            price: receiptItem.price > 0 ? receiptItem.price : null,
            currency: data.currency,
            warning: _combineWarnings([
              receiptWarning,
              personalizationWarning,
            ]),
            ingredientId: ingredientId,
            needsMapping:
                !matchedExactPosAlias &&
                (resolvedIngredientId == null || receiptItem.needsReview),
            storeName: data.storeName,
            storeType: 'supermarket',
            receiptId: 'receipt_$receiptHash',
          ),
        );
      }),
    );
    final drafts = resolvedDrafts.whereType<ReceiptShoppingDraft>().toList();
    if (drafts.isEmpty) return null;

    return PendingReceiptShoppingBatch(
      drafts: drafts,
      spend: spend,
      receiptData: data,
    );
  }

  Future<void> refundReceiptBatch(PendingReceiptShoppingBatch? batch) async {
    if (batch == null) return;
    await _ref.read(aiCreditServiceProvider).refund(batch.spend);
  }

  Future<int> commitReviewedReceiptBatch(
    PendingReceiptShoppingBatch batch,
    List<UnifiedItemData> reviewedItems,
  ) async {
    final nextItems = buildReviewedReceiptShoppingItems(
      drafts: batch.drafts,
      reviewedItems: reviewedItems,
      createdAt: DateTime.now().microsecondsSinceEpoch,
    );

    if (nextItems.isEmpty) {
      await refundReceiptBatch(batch);
      return 0;
    }

    try {
      await _mergeShoppingItems(nextItems);
      return nextItems.length;
    } catch (_) {
      await refundReceiptBatch(batch);
      rethrow;
    }
  }

  Future<int> addMissingRecipeIngredients({
    required Recipe recipe,
    required List<PantryLine> pantryLines,
    double scale = 1.0,
  }) async {
    final personalization =
        _ref.read(personalizationProvider).value ?? UserPersonalization.empty();
    final currentItems = await _currentItems();
    // Map of normalized name to total quantity in base units
    final Map<String, ({double quantity, String unit})> shoppingQuantities = {};
    for (final item in currentItems) {
      if (item.isChecked) continue;
      final coverage = _shoppingRecipeCoverageQuantity(item);
      final norm = UnitConverter.normalize(coverage.quantity, coverage.unit);

      final key = _shoppingIdentityKey(
        ingredientId: item.ingredientId,
        name: item.name,
      );
      final existing = shoppingQuantities[key];
      if (existing == null) {
        shoppingQuantities[key] = (quantity: norm.quantity, unit: norm.unit);
      } else {
        final added = UnitConverter.add(
          existing.quantity,
          existing.unit,
          norm.quantity,
          norm.unit,
        );
        shoppingQuantities[key] = (quantity: added.quantity, unit: added.unit);
      }
    }

    final pantryIndex = PantryMatchIndex.fromPantry(
      pantryLines,
      assumeImplicitStaples: true,
    );
    final Map<String, ({double quantity, String unit})> pantryQuantities = {};
    for (final line in pantryLines) {
      if (line.quantityValue <= 0 ||
          line.status == 'empty' ||
          line.effectiveConfidence < 0.5) {
        continue;
      }
      final norm = UnitConverter.normalize(
        line.quantityValue,
        line.quantityUnit,
      );

      final localAliasId = line.displayName.trim().isNotEmpty
          ? PantryIngredientIds.localFromDisplayName(line.displayName)
          : 'unknown_ingredient';
      final resolvedLineIngredientId = line.ingredientId.trim().isNotEmpty
          ? line.ingredientId.trim()
          : (localAliasId != 'unknown_ingredient' ? localAliasId : null);
      final key = _shoppingIdentityKey(
        ingredientId: resolvedLineIngredientId,
        name: line.displayName,
      );
      if (key.isEmpty) continue;
      final existing = pantryQuantities[key];
      if (existing == null) {
        pantryQuantities[key] = (quantity: norm.quantity, unit: norm.unit);
      } else {
        final added = UnitConverter.add(
          existing.quantity,
          existing.unit,
          norm.quantity,
          norm.unit,
        );
        pantryQuantities[key] = (quantity: added.quantity, unit: added.unit);
      }
    }

    final now = DateTime.now().microsecondsSinceEpoch;
    final nextItems = <ShoppingListItem>[];
    var addedCount = 0;

    final userMetric = CulinaryQuantityFormatter.metricNormForRegion(
      personalization.region,
      fallback: personalization.isMetric,
    );

    for (final ingredient in recipe.ingredients) {
      final scaledQty = ingredient.quantity * scale;
      if (scaledQty <= 0 &&
          ingredient.unit.toLowerCase() != 'secukupnya' &&
          ingredient.unit.toLowerCase() != 'as needed') {
        continue;
      }

      final converted = UnitConverter.convertForUser(
        scaledQty,
        ingredient.unit,
        userMetric,
      );

      final integrated = IntegratedIngredient.fromRecipeIngredient(
        ingredient.copyWith(quantity: converted.quantity, unit: converted.unit),
      );
      final canonicalIngredientId = _recipeIngredientIdFor(ingredient);
      final key = _shoppingIdentityKey(
        ingredientId: canonicalIngredientId,
        name: integrated.name,
      );
      if (key.isEmpty) continue;

      final reqNorm = UnitConverter.normalize(
        integrated.quantity,
        integrated.unit,
      );

      double available = 0;
      String baseUnit = reqNorm.unit;

      // Check Pantry
      final inPantry = pantryQuantities[key];
      final pantryConverted = inPantry == null
          ? null
          : UnitConverter.convert(inPantry.quantity, inPantry.unit, baseUnit);
      if (inPantry != null) {
        if (pantryConverted == null) {
          // Different unit family (e.g. bottle/pcs vs ml/g): stocked item covers ingredient
          continue;
        }
        available += pantryConverted;
      }

      // Check Shopping List (already planned)
      final inShopping = shoppingQuantities[key];
      final shoppingConverted = inShopping == null
          ? null
          : UnitConverter.convert(
              inShopping.quantity,
              inShopping.unit,
              baseUnit,
            );
      if (inShopping != null) {
        if (shoppingConverted == null) {
          continue;
        }
        available += shoppingConverted;
      }

      if (inPantry == null &&
          inShopping == null &&
          pantryIndex.containsIngredient(
            name: integrated.name,
            ingredientId: canonicalIngredientId,
          )) {
        continue;
      }

      if (available < reqNorm.quantity ||
          (reqNorm.quantity == 0 && available == 0)) {
        final needed = (reqNorm.quantity - available).clamp(
          0.0,
          double.infinity,
        );
        if (needed <= 0 && reqNorm.quantity > 0) continue;

        final analysis = IngredientAnalyzer.analyze(integrated.name);
        final recipeNeededQuantity = needed > 0
            ? (quantity: needed, unit: baseUnit)
            : (quantity: reqNorm.quantity, unit: baseUnit);

        final userNeededVal =
            UnitConverter.convert(
              recipeNeededQuantity.quantity,
              recipeNeededQuantity.unit,
              converted.unit,
            ) ??
            recipeNeededQuantity.quantity;
        final userNeededUnit = converted.unit;

        final purchaseQuantity = _purchaseQuantityFor(
          integrated.copyWith(
            quantity: needed > 0 ? needed : integrated.quantity,
          ),
          ingredientId: canonicalIngredientId,
          region: personalization.region,
          category: analysis.category,
          storageType: analysis.storageType,
          shoppingHabits: personalization.shoppingHabits,
        );

        nextItems.add(
          ShoppingListItem(
            id: '${now + addedCount}',
            name: integrated.name,
            quantity: purchaseQuantity.quantityLabel,
            quantityValue: purchaseQuantity.quantity,
            quantityUnit: purchaseQuantity.unit,
            quantityIntent: purchaseQuantity.intent,
            recipeNeededQuantityValue: userNeededVal,
            recipeNeededQuantityUnit: userNeededUnit,
            recipeNeededQuantityLabel: _shoppingQuantityLabel(
              userNeededVal,
              userNeededUnit,
            ),
            category: analysis.category,
            storageType: analysis.storageType,
            isChecked: false,
            pantrySynced: false,
            createdAt: now + addedCount,
            recipeId: recipe.id,
            recipeTitle: recipe.title,
            ingredientId: canonicalIngredientId,
            needsMapping: canonicalIngredientId == null,
          ),
        );
        addedCount++;

        // Update local tracking to avoid adding same ingredient multiple times for same recipe (though rare)
        shoppingQuantities[key] = (
          quantity: available + needed,
          unit: baseUnit,
        );
      }
    }

    if (nextItems.isNotEmpty) {
      await _mergeShoppingItems(nextItems);
    }
    return addedCount;
  }

  Future<void> updateItem(ShoppingListItem item) async {
    await _mutateExistingItem(item);
  }

  Future<bool> toggleItem(String id, bool isChecked) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return false;
    final userName = user.displayName.isNotEmpty
        ? user.displayName
        : user.username;

    await _mutateExistingItemById(
      id,
      (previous) => ShoppingListItem(
        id: previous.id,
        name: previous.name,
        quantity: previous.quantity,
        quantityValue: previous.quantityValue,
        quantityUnit: previous.quantityUnit,
        quantityIntent: previous.quantityIntent,
        recipeNeededQuantityValue: previous.recipeNeededQuantityValue,
        recipeNeededQuantityUnit: previous.recipeNeededQuantityUnit,
        recipeNeededQuantityLabel: previous.recipeNeededQuantityLabel,
        category: previous.category,
        storageType: previous.storageType,
        isChecked: isChecked,
        pantrySynced: previous.pantrySynced,
        createdAt: previous.createdAt,
        recipeId: previous.recipeId,
        recipeTitle: previous.recipeTitle,
        price: previous.price,
        currency: previous.currency,
        warning: previous.warning,
        ingredientId: previous.ingredientId,
        needsMapping: previous.needsMapping,
        city: previous.city,
        district: previous.district,
        subdistrict: previous.subdistrict,
        addedByUserId: previous.addedByUserId,
        addedByName: previous.addedByName,
        boughtByUserId: isChecked ? user.id : null,
        boughtByName: isChecked ? userName : null,
        storeName: previous.storeName,
        storeType: previous.storeType,
        receiptId: previous.receiptId,
      ),
    );
    return false;
  }

  Future<ShoppingPutAwayResult> clearBoughtItemsToPantry() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      return const ShoppingPutAwayResult(addedToPantry: 0, keptForRetry: 0);
    }

    final items = await _currentItems();
    final bought = items.where((item) => item.isChecked).toList();

    if (bought.isEmpty) {
      return const ShoppingPutAwayResult(addedToPantry: 0, keptForRetry: 0);
    }
    final householdId = await _resolveHouseholdId(user);

    final completedIds = <String>{};
    final failedIds = <String>{};
    var added = 0;
    final toSync = <ShoppingListItem>[];
    for (final item in bought) {
      if (item.pantrySynced) {
        completedIds.add(item.id);
      } else {
        toSync.add(item);
      }
    }

    for (final chunk in _chunks(toSync, 6)) {
      final chunkResults = await Future.wait(
        chunk.map((item) async {
          try {
            final synced = await _addBoughtItemToPantry(
              item,
              householdId: householdId,
            );
            return (id: item.id, synced: synced);
          } catch (e) {
            FirestorePermissionLogger.logIfPermissionDenied(
              feature: 'ShoppingList',
              operation: 'addBoughtItemToPantry',
              path: 'pantry',
              error: e,
            );
            Logger.warn('Error syncing ${item.name} to pantry: $e');
            return (id: item.id, synced: false);
          }
        }),
      );
      for (final result in chunkResults) {
        if (result.synced) {
          added++;
          completedIds.add(result.id);
        } else {
          failedIds.add(result.id);
        }
      }
    }

    if (completedIds.isNotEmpty) {
      final completedItems = bought
          .where((item) => completedIds.contains(item.id))
          .toList();
      // Fall back to estimated regional index prices when items were checked off
      // without manual prices so Activity & Stats still record spending accurately.
      final tripEstimate = _ref.read(shoppingTripPriceEstimateProvider).asData?.value;
      final estimateByItemId = {
        for (final est in tripEstimate?.items ?? const <ShoppingItemPriceEstimate>[])
          est.itemId: est,
      };
      final itemsWithResolvedCost = completedItems.map((item) {
        if (item.price != null && item.price! > 0) return item;
        final est = estimateByItemId[item.id];
        if (est == null || est.estimatedPrice <= 0) return item;
        return item.copyWith(
          price: est.estimatedPrice,
          currency: est.currency.isNotEmpty ? est.currency : item.currency,
        );
      }).toList(growable: false);
      final costSnapshot = _shoppingHistoryCostSnapshot(itemsWithResolvedCost);
      final primaryStoreName = completedItems
          .map((item) => item.storeName)
          .where((name) => name != null && name.trim().isNotEmpty)
          .firstOrNull;
      final primaryStoreType = completedItems
          .map((item) => item.storeType)
          .where((type) => type != null && type.trim().isNotEmpty)
          .firstOrNull;
      try {
        final userName = user.displayName.isNotEmpty
            ? user.displayName
            : user.username;
        await FirebaseFirestore.instance.collection('shopping_history').add({
          'userId': user.id,
          'shopperName': userName,
          'householdId': householdId,
          'completedAt': FieldValue.serverTimestamp(),
          'storeName': ?primaryStoreName,
          'storeType': ?primaryStoreType,
          'items': completedItems.map((item) => item.toMap()).toList(),
          ...costSnapshot,
        });
      } catch (e) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'ShoppingList',
          operation: 'saveShoppingHistory',
          path: 'shopping_history',
          error: e,
        );
        Logger.error('Error saving shopping history: $e');
      }
    }

    try {
      await _commitPutAwayItemUpdates(
        completedItems: bought
            .where((item) => completedIds.contains(item.id))
            .toList(),
        failedItems: bought.where((item) => failedIds.contains(item.id)),
      );
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'clearBoughtItemsToPantry',
        path: 'shopping_lists/$householdId',
        error: e,
      );
      Logger.error('Error clearing put-away items: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }

    return ShoppingPutAwayResult(
      addedToPantry: added,
      keptForRetry: failedIds.length,
    );
  }

  Future<void> deleteItem(String id) async {
    await _deleteExistingItem(id);
  }

  Future<void> deleteItems(Iterable<String> ids) async {
    await _deleteExistingItems(ids);
  }

  Future<void> resolveMapping({
    required ShoppingListItem item,
    required String ingredientId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    // 1. Register mapping to community DB
    await _ref
        .read(pantryIngredientServiceProvider)
        .registerProductMapping(
          brandName: item.name,
          ingredientId: ingredientId,
          userId: user.id,
        );

    // 2. Reward points are now created as pending backend events.
    // 3. Update local item
    final updated = item.copyWith(
      ingredientId: ingredientId,
      needsMapping: false,
    );
    await updateItem(updated);
  }

  Future<void> seedEssentials() async {
    final personalization =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final languageCode = _ref.read(localeProvider).languageCode;
    final currentShoppingItems = await _currentItems();
    final pantryLines =
        _ref.read(pantryLinesProvider).asData?.value ?? const <PantryLine>[];
    final now = DateTime.now().microsecondsSinceEpoch;

    final recommendations = buildPersonalizedShoppingRecommendations(
      personalization: personalization,
      pantryLines: pantryLines,
      currentShoppingItems: currentShoppingItems,
      languageCode: languageCode,
    );

    final recommendedItems = <ShoppingListItem>[];
    for (var i = 0; i < recommendations.length; i++) {
      final recommendation = recommendations[i];
      final parsed = IntegratedIngredient.parseQuantity(
        recommendation.quantity,
      );
      recommendedItems.add(
        ShoppingListItem(
          id: '${now + i}',
          name: recommendation.name,
          quantity: recommendation.quantity,
          quantityValue: parsed.quantity,
          quantityUnit: parsed.unit,
          quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
          category: recommendation.category,
          storageType: recommendation.storageType,
          isChecked: false,
          pantrySynced: false,
          createdAt: now + i,
          warning: 'shopping_recommendation:${recommendation.reason}',
          ingredientId: recommendation.ingredientId,
        ),
      );
    }

    await _seedShoppingItemsIfEmpty(recommendedItems);
  }

  String? _personalizationWarning(
    String itemName,
    UserPersonalization personalization,
  ) {
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, itemName)) {
        return 'Allergy Warning: $itemName matches your allergy to $allergy';
      }
    }
    return null;
  }

  String? _receiptReviewWarning(ReceiptItem item, ReceiptData data) {
    final reasons = <String>{...item.reviewReasons, ...data.validationWarnings};
    if (!item.needsReview && reasons.isEmpty) return null;

    final reasonText = reasons.isEmpty ? 'low_confidence' : reasons.join(', ');
    return 'Review receipt item: $reasonText';
  }

  String? _combineWarnings(Iterable<String?> warnings) {
    final cleaned = warnings
        .whereType<String>()
        .map((warning) => warning.trim())
        .where((warning) => warning.isNotEmpty)
        .toList(growable: false);
    if (cleaned.isEmpty) return null;
    return cleaned.join(' | ');
  }

  Future<List<ShoppingListItem>> _currentItems() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return const <ShoppingListItem>[];

    try {
      final householdId = await _resolveHouseholdId(user);

      final snapshot = await FirebaseFirestore.instance
          .collection('shopping_lists')
          .doc(householdId)
          .collection('items')
          .get();

      final items = snapshot.docs
          .map((doc) => ShoppingListItem.fromMap(doc.data()))
          .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
          .toList();
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return items;
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'getCurrentItems',
        path: 'shopping_lists',
        error: e,
      );
      Logger.error('Error fetching current shopping items: $e');
      return const <ShoppingListItem>[];
    }
  }

  Future<void> _mergeShoppingItems(List<ShoppingListItem> items) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }
    if (items.isEmpty) return;

    try {
      final householdId = await _resolveHouseholdId(user);
      final mergedCandidates = _mergeCandidateItems(items);
      if (mergedCandidates.isEmpty) return;

      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          await _runMergeTransaction(
            householdId: householdId,
            userId: user.id,
            mergedCandidates: mergedCandidates,
          );
          return;
        } catch (e) {
          if (attempt == 0 && _isConflictError(e)) {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            continue;
          }
          rethrow;
        }
      }
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'mergeShoppingItems',
        path: 'shopping_lists',
        error: e,
      );
      Logger.error('ShoppingList write error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
  }

  Future<void> _runMergeTransaction({
    required String householdId,
    required String userId,
    required List<ShoppingListItem> mergedCandidates,
  }) async {
    final db = FirebaseFirestore.instance;
    final listRef = db.collection('shopping_lists').doc(householdId);
    final itemsRef = listRef.collection('items');

    await db.runTransaction<void>((transaction) async {
      final readResults = await Future.wait([
        transaction.get(listRef),
        for (final item in mergedCandidates)
          transaction.get(itemsRef.doc(item.id)),
      ]);
      final listSnapshot = readResults.first;
      final snapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{
        for (var i = 0; i < mergedCandidates.length; i++)
          mergedCandidates[i].id: readResults[i + 1],
      };

      var itemCountDelta = 0;
      var checkedCountDelta = 0;

      for (final candidate in mergedCandidates) {
        final snapshot = snapshots[candidate.id];
        final data = snapshot?.data();
        final existing = data == null || snapshot?.exists != true
            ? null
            : ShoppingListItem.fromMap(data);

        var next = candidate;
        if (existing != null &&
            existing.id.isNotEmpty &&
            existing.name.isNotEmpty) {
          if (existing.isChecked != candidate.isChecked) {
            checkedCountDelta +=
                (candidate.isChecked ? 1 : 0) - (existing.isChecked ? 1 : 0);
          }
          final alignedExisting = existing.isChecked == candidate.isChecked
              ? existing
              : existing.copyWith(isChecked: candidate.isChecked);
          final merged = [alignedExisting];
          mergeShoppingItemIntoList(merged, candidate);
          next = merged.single.copyWith(id: candidate.id);
        } else {
          itemCountDelta++;
          if (candidate.isChecked) checkedCountDelta++;
        }

        final nextMap = next.toMap();
        if (data == null || !shoppingItemMapsEqual(data, nextMap)) {
          transaction.set(itemsRef.doc(next.id), nextMap);
        }
      }

      final listData = listSnapshot.data();
      final currentItems = (listData?['itemCount'] as num?)?.toInt() ?? 0;
      final currentChecked = (listData?['checkedCount'] as num?)?.toInt() ?? 0;
      final nextItems = (currentItems + itemCountDelta).clamp(0, 5000);
      final nextChecked = (currentChecked + checkedCountDelta).clamp(0, 5000);

      transaction.set(
        listRef,
        {
          'householdId': householdId,
          'itemCount': nextItems,
          'checkedCount': nextChecked,
          'lastActorId': userId,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  List<ShoppingListItem> _mergeCandidateItems(List<ShoppingListItem> items) {
    final merged = <ShoppingListItem>[];
    for (final item in items) {
      if (item.id.isEmpty || item.name.isEmpty) continue;
      mergeShoppingItemIntoList(merged, _canonicalShoppingItem(item));
    }
    return merged.map(_canonicalShoppingItem).toList();
  }

  Future<void> _seedShoppingItemsIfEmpty(List<ShoppingListItem> items) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }
    if (items.isEmpty) return;

    try {
      final householdId = await _resolveHouseholdId(user);
      final db = FirebaseFirestore.instance;
      final listRef = db.collection('shopping_lists').doc(householdId);
      final itemsRef = listRef.collection('items');
      final mergedSeeds = _mergeCandidateItems(items);
      if (mergedSeeds.isEmpty) return;

      await db.runTransaction<void>((transaction) async {
        final existingSeedSnapshots = await Future.wait(
          mergedSeeds.map((seed) => transaction.get(itemsRef.doc(seed.id))),
        );
        if (existingSeedSnapshots.any((snapshot) => snapshot.exists)) return;

        for (final seed in mergedSeeds) {
          transaction.set(itemsRef.doc(seed.id), seed.toMap());
        }

        final counts = shoppingListItemCounts(mergedSeeds);
        transaction.set(listRef, {
          'householdId': householdId,
          'itemCount': counts['itemCount'],
          'checkedCount': counts['checkedCount'],
          'lastActorId': user.id,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'seedShoppingItems',
        path: 'shopping_lists',
        error: e,
      );
      Logger.error('ShoppingList seed error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
  }

  Future<void> _mutateExistingItem(ShoppingListItem item) async {
    await _mutateExistingItemById(item.id, (_) => item);
  }

  Future<void> _mutateExistingItemById(
    String id,
    ShoppingListItem Function(ShoppingListItem item) mutate,
  ) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      final householdId = await _resolveHouseholdId(user);
      final db = FirebaseFirestore.instance;
      final listRef = db.collection('shopping_lists').doc(householdId);
      final itemRef = listRef.collection('items').doc(id);
      final itemsRef = listRef.collection('items');

      await db.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(itemRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) return;

        final previous = ShoppingListItem.fromMap(data);
        if (previous.id.isEmpty || previous.name.isEmpty) return;

        final next = _canonicalShoppingItem(mutate(previous));
        if (next.id.isEmpty || next.name.isEmpty) return;

        if (next.id == id) {
          final nextMap = next.toMap();
          if (!shoppingItemMapsEqual(data, nextMap)) {
            transaction.set(itemRef, nextMap);
          }

          final checkedDelta =
              (next.isChecked ? 1 : 0) - (previous.isChecked ? 1 : 0);
          transaction.set(
            listRef,
            checkedDelta == 0
                ? _shoppingListSummaryTouch(
                    householdId: householdId,
                    userId: user.id,
                  )
                : _shoppingListSummaryDelta(
                    householdId: householdId,
                    userId: user.id,
                    checkedCountDelta: checkedDelta,
                  ),
            SetOptions(merge: true),
          );
          return;
        }

        final targetRef = itemsRef.doc(next.id);
        final targetSnapshot = await transaction.get(targetRef);
        final targetData = targetSnapshot.data();
        final target = targetData == null || !targetSnapshot.exists
            ? null
            : ShoppingListItem.fromMap(targetData);

        var writeItem = next;
        var targetWasChecked = false;
        if (target != null && target.id.isNotEmpty && target.name.isNotEmpty) {
          targetWasChecked = target.isChecked;
          final alignedTarget = target.isChecked == next.isChecked
              ? target
              : target.copyWith(isChecked: next.isChecked);
          final merged = [alignedTarget];
          mergeShoppingItemIntoList(merged, next);
          writeItem = merged.single.copyWith(id: next.id);
        }

        transaction.delete(itemRef);
        transaction.set(targetRef, writeItem.toMap());

        final oldChecked = previous.isChecked ? 1 : 0;
        final newChecked = next.isChecked ? 1 : 0;
        final itemCountDelta = target == null ? 0 : -1;
        final checkedCountDelta = target == null
            ? newChecked - oldChecked
            : -oldChecked + (newChecked - (targetWasChecked ? 1 : 0));
        transaction.set(
          listRef,
          _shoppingListSummaryDelta(
            householdId: householdId,
            userId: user.id,
            itemCountDelta: itemCountDelta,
            checkedCountDelta: checkedCountDelta,
          ),
          SetOptions(merge: true),
        );
      });
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'mutateExistingItem',
        path: 'shopping_lists/items/$id',
        error: e,
      );
      Logger.error('ShoppingList mutate error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
  }

  Future<void> _deleteExistingItem(String id) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      final householdId = await _resolveHouseholdId(user);
      final db = FirebaseFirestore.instance;
      final listRef = db.collection('shopping_lists').doc(householdId);
      final itemRef = listRef.collection('items').doc(id);

      await db.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(itemRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) return;

        final item = ShoppingListItem.fromMap(data);
        transaction.delete(itemRef);
        transaction.set(
          listRef,
          _shoppingListSummaryDelta(
            householdId: householdId,
            userId: user.id,
            itemCountDelta: -1,
            checkedCountDelta: item.isChecked ? -1 : 0,
          ),
          SetOptions(merge: true),
        );
      });
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'deleteExistingItem',
        path: 'shopping_lists/items/$id',
        error: e,
      );
      Logger.error('ShoppingList delete error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
  }

  Future<void> _deleteExistingItems(Iterable<String> ids) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final itemIds = _uniqueNonEmptyIds(ids);
    if (itemIds.isEmpty) return;

    try {
      final householdId = await _resolveHouseholdId(user);
      final db = FirebaseFirestore.instance;
      final listRef = db.collection('shopping_lists').doc(householdId);
      final itemsRef = listRef.collection('items');

      for (final idChunk in _chunks(itemIds, 450)) {
        final snapshots = await Future.wait(
          idChunk.map((id) => itemsRef.doc(id).get()),
        );
        final existingItems = <ShoppingListItem>[];
        final existingRefs = <DocumentReference<Map<String, dynamic>>>[];

        for (final snapshot in snapshots) {
          final data = snapshot.data();
          if (!snapshot.exists || data == null) continue;
          existingItems.add(ShoppingListItem.fromMap(data));
          existingRefs.add(snapshot.reference);
        }

        if (existingRefs.isEmpty) continue;

        final delta = shoppingDeleteSummaryDeltaForItems(existingItems);
        final batch = db.batch();
        for (final ref in existingRefs) {
          batch.delete(ref);
        }
        batch.set(
          listRef,
          _shoppingListSummaryDelta(
            householdId: householdId,
            userId: user.id,
            itemCountDelta: delta.itemCountDelta,
            checkedCountDelta: delta.checkedCountDelta,
          ),
          SetOptions(merge: true),
        );
        await batch.commit();
      }
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'ShoppingList',
        operation: 'deleteExistingItems',
        path: 'shopping_lists',
        error: e,
      );
      Logger.error('ShoppingList batch delete error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
  }

  Future<void> _commitPutAwayItemUpdates({
    required Iterable<ShoppingListItem> completedItems,
    required Iterable<ShoppingListItem> failedItems,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final completed = completedItems.toList();
    final failed = failedItems.toList();
    if (completed.isEmpty && failed.isEmpty) return;

    final householdId = await _resolveHouseholdId(user);
    final db = FirebaseFirestore.instance;
    final listRef = db.collection('shopping_lists').doc(householdId);
    final itemsRef = listRef.collection('items');

    await db.runTransaction<void>((transaction) async {
      final allSnapshots = await Future.wait([
        for (final item in completed) transaction.get(itemsRef.doc(item.id)),
        for (final item in failed) transaction.get(itemsRef.doc(item.id)),
      ]);
      final completedSnapshots = allSnapshots.sublist(0, completed.length);
      final failedSnapshots = allSnapshots.sublist(completed.length);

      var deletedCount = 0;
      var deletedCheckedCount = 0;

      for (final snapshot in completedSnapshots) {
        final data = snapshot.data();
        if (!snapshot.exists || data == null) continue;

        final existing = ShoppingListItem.fromMap(data);
        transaction.delete(snapshot.reference);
        deletedCount++;
        if (existing.isChecked) deletedCheckedCount++;
      }

      for (final snapshot in failedSnapshots) {
        if (!snapshot.exists) continue;
        transaction.set(snapshot.reference, {
          'warning': 'pantry_sync_failed',
        }, SetOptions(merge: true));
      }

      transaction.set(
        listRef,
        _shoppingListSummaryDelta(
          householdId: householdId,
          userId: user.id,
          itemCountDelta: -deletedCount,
          checkedCountDelta: -deletedCheckedCount,
        ),
        SetOptions(merge: true),
      );
    });
  }

  Map<String, dynamic> _shoppingListSummaryTouch({
    required String householdId,
    required String userId,
  }) {
    return {
      'householdId': householdId,
      'itemCount': FieldValue.increment(0),
      'checkedCount': FieldValue.increment(0),
      'lastActorId': userId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> _shoppingListSummaryDelta({
    required String householdId,
    required String userId,
    int itemCountDelta = 0,
    int checkedCountDelta = 0,
  }) {
    return {
      ..._shoppingListSummaryTouch(householdId: householdId, userId: userId),
      if (itemCountDelta != 0)
        'itemCount': FieldValue.increment(itemCountDelta),
      if (checkedCountDelta != 0)
        'checkedCount': FieldValue.increment(checkedCountDelta),
    };
  }

  Future<String> _resolveHouseholdId(AppUser user) async {
    var householdId = user.currentHouseholdId;
    if (householdId != null && householdId.isNotEmpty) {
      return householdId;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .get();
    householdId = doc.data()?['currentHouseholdId']?.toString();
    if (householdId != null && householdId.isNotEmpty) {
      return householdId;
    }
    return 'private_${user.id}';
  }

  bool _isConflictError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('aborted') ||
        message.contains('failed-precondition') ||
        message.contains('already-exists') ||
        message.contains('already_exists');
  }

  PurchaseUnitRecommendation _purchaseQuantityFor(
    IntegratedIngredient ingredient, {
    String? ingredientId,
    String region = '',
    String? category,
    String? storageType,
    List<String> shoppingHabits = const [],
  }) {
    return PurchaseUnitResolver.resolve(
      ingredient: ingredient,
      ingredientId: ingredientId,
      region: region,
      category: category,
      storageType: storageType,
      shoppingHabits: shoppingHabits,
    );
  }

  Future<bool> _addBoughtItemToPantry(
    ShoppingListItem item, {
    String? householdId,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return false;

    final resolvedHouseholdId =
        (householdId != null && householdId.isNotEmpty)
        ? householdId
        : await _resolveHouseholdId(user);

    final parsed = _shoppingOperationalQuantity(item);
    final PantryQuickDraft draft = (
      name: item.name,
      amount: parsed.quantity > 0 ? parsed.quantity : 1.0,
      unit: parsed.unit,
      confidence: ConfidenceLevel.high,
    );

    final personalization =
        _ref.read(personalizationProvider).value ?? UserPersonalization.empty();

    await _ref
        .read(pantryRepositoryProvider)
        .appendSmartParseAdd(
          userId: user.id,
          householdId: resolvedHouseholdId,
          actorUserId: user.id,
          draft: draft,
          price: item.price,
          currency: item.currency,
          city: item.city ?? personalization.city,
          district: item.district ?? personalization.district,
          subdistrict: item.subdistrict ?? personalization.subdistrict,
          storeName: item.storeName,
          storeType: item.storeType,
        );
    return true;
  }
}
