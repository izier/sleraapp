import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../../shared/utils/number_utils.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_quick_parser.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'package:bumbu/shared/utils/ingredient_analyzer.dart';
import 'package:bumbu/shared/utils/unit_converter.dart';
import 'package:bumbu/shared/utils/allergen_dictionary.dart';
import 'package:bumbu/shared/utils/culinary_quantity_terms.dart';
import 'package:bumbu/features/pantry/domain/services/pantry_ingredient_service.dart';
import 'package:bumbu/features/pantry/domain/services/pantry_ingredient.dart';
import 'package:bumbu/features/shopping/domain/services/purchase_unit_resolver.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/media/image_optimization_service.dart';

import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';

class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.quantityValue = 0,
    this.quantityUnit = '',
    this.quantityIntent = 'measured',
    this.recipeNeededQuantityValue = 0,
    this.recipeNeededQuantityUnit = '',
    this.recipeNeededQuantityLabel = '',
    required this.category,
    this.storageType = 'Pantry',
    required this.isChecked,
    required this.pantrySynced,
    required this.createdAt,
    this.recipeId,
    this.recipeTitle,
    this.price,
    this.currency = 'IDR',
    this.warning,
    this.ingredientId,
    this.needsMapping = false,
    this.city,
    this.district,
    this.subdistrict,
  });

  factory ShoppingListItem.fromMap(Map<String, dynamic> data) {
    int parseCreatedAt(dynamic v) {
      return NumberUtils.safeParseInt(v);
    }

    final quantityLabel = data['quantity']?.toString() ?? '';
    final parsedQuantity = IntegratedIngredient.parseQuantity(quantityLabel);

    return ShoppingListItem(
      id: data['id']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      quantity: quantityLabel,
      quantityValue:
          (data['quantityValue'] as num?)?.toDouble() ??
          parsedQuantity.quantity,
      quantityUnit: data['quantityUnit']?.toString() ?? parsedQuantity.unit,
      quantityIntent:
          data['quantityIntent']?.toString() ??
          _quantityIntentFor(parsedQuantity.quantity, parsedQuantity.unit),
      recipeNeededQuantityValue:
          (data['recipeNeededQuantityValue'] as num?)?.toDouble() ?? 0,
      recipeNeededQuantityUnit:
          data['recipeNeededQuantityUnit']?.toString() ?? '',
      recipeNeededQuantityLabel:
          data['recipeNeededQuantityLabel']?.toString() ?? '',
      category: data['category']?.toString() ?? 'Other',
      storageType: data['storageType']?.toString() ?? 'Pantry',
      isChecked: data['isChecked'] == true,
      pantrySynced: data['pantrySynced'] == true,
      createdAt: parseCreatedAt(data['createdAt']),
      recipeId: data['recipeId']?.toString(),
      recipeTitle: data['recipeTitle']?.toString(),
      price: NumberUtils.safeParseDouble(data['price'], defaultValue: 0.0),
      currency: data['currency']?.toString() ?? 'IDR',
      warning: data['warning']?.toString(),
      ingredientId: data['ingredientId']?.toString(),
      needsMapping: data['needsMapping'] == true,
      city: data['city']?.toString(),
      district: data['district']?.toString(),
      subdistrict: data['subdistrict']?.toString(),
    );
  }

  final String id;
  final String name;
  final String quantity;
  final double quantityValue;
  final String quantityUnit;
  final String quantityIntent;
  final double recipeNeededQuantityValue;
  final String recipeNeededQuantityUnit;
  final String recipeNeededQuantityLabel;
  final String category;
  final String storageType;
  final bool isChecked;
  final bool pantrySynced;
  final int createdAt;
  final String? recipeId;
  final String? recipeTitle;
  final double? price;
  final String currency;
  final String? warning;
  final String? ingredientId;
  final bool needsMapping;
  final String? city;
  final String? district;
  final String? subdistrict;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'quantityValue': quantityValue,
      'quantityUnit': quantityUnit,
      'quantityIntent': quantityIntent,
      'recipeNeededQuantityValue': recipeNeededQuantityValue,
      'recipeNeededQuantityUnit': recipeNeededQuantityUnit,
      'recipeNeededQuantityLabel': recipeNeededQuantityLabel,
      'category': category,
      'storageType': storageType,
      'isChecked': isChecked,
      'pantrySynced': pantrySynced,
      'createdAt': createdAt,
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
      'price': price,
      'currency': currency,
      'warning': warning,
      'ingredientId': ingredientId,
      'needsMapping': needsMapping,
      'city': city,
      'district': district,
      'subdistrict': subdistrict,
    };
  }

  ShoppingListItem copyWith({
    String? id,
    String? name,
    String? quantity,
    double? quantityValue,
    String? quantityUnit,
    String? quantityIntent,
    double? recipeNeededQuantityValue,
    String? recipeNeededQuantityUnit,
    String? recipeNeededQuantityLabel,
    String? category,
    String? storageType,
    bool? isChecked,
    bool? pantrySynced,
    String? recipeId,
    String? recipeTitle,
    double? price,
    String? currency,
    String? warning,
    String? ingredientId,
    bool? needsMapping,
    String? city,
    String? district,
    String? subdistrict,
  }) {
    return ShoppingListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      quantityValue: quantityValue ?? this.quantityValue,
      quantityUnit: quantityUnit ?? this.quantityUnit,
      quantityIntent: quantityIntent ?? this.quantityIntent,
      recipeNeededQuantityValue:
          recipeNeededQuantityValue ?? this.recipeNeededQuantityValue,
      recipeNeededQuantityUnit:
          recipeNeededQuantityUnit ?? this.recipeNeededQuantityUnit,
      recipeNeededQuantityLabel:
          recipeNeededQuantityLabel ?? this.recipeNeededQuantityLabel,
      category: category ?? this.category,
      storageType: storageType ?? this.storageType,
      isChecked: isChecked ?? this.isChecked,
      pantrySynced: pantrySynced ?? this.pantrySynced,
      createdAt: createdAt,
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      warning: warning ?? this.warning,
      ingredientId: ingredientId ?? this.ingredientId,
      needsMapping: needsMapping ?? this.needsMapping,
      city: city ?? this.city,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
    );
  }
}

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

String _quantityIntentFor(double quantity, String unit) {
  if (CulinaryQuantityTerms.isAsNeededUnit(unit)) return 'as_needed';
  if (quantity > 0) return 'measured';
  return 'unspecified';
}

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
    price: (existing.price ?? 0) + (nextItem.price ?? 0),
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

final shoppingListProvider = StreamProvider<List<ShoppingListItem>>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.when(
    data: (user) {
      if (user == null) {
        return Stream.value(const <ShoppingListItem>[]);
      }
      return ref
          .watch(pantryHouseholdIdProvider(user).future)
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
                      .where(
                        (item) => item.id.isNotEmpty && item.name.isNotEmpty,
                      )
                      .toList();
                  items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
                  return items;
                });
          });
    },
    loading: () => const Stream.empty(),
    error: (e, st) => Stream.error(e, st),
  );
});

final shoppingListControllerProvider = Provider<ShoppingListController>((ref) {
  return ShoppingListController(ref);
});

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
    bool isChecked = false,
    String? ingredientId,
    bool? needsMapping,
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

    // Resolve ingredient mapping if available
    final resolvedIngredientId =
        ingredientId ??
        await pantryIngredientService.resolveBrandToIngredient(parsed.name);

    // Determine if mapping is needed
    bool resolvedNeedsMapping = needsMapping ?? false;
    if (needsMapping == null) {
      final cleanSlug = PantryIngredientIds.localFromDisplayName(parsed.name);
      final doc = await FirebaseFirestore.instance
          .collection('ingredients')
          .doc(cleanSlug)
          .get();
      if (doc.exists) {
        resolvedNeedsMapping = false;
      } else {
        final snapshot = await FirebaseFirestore.instance
            .collection('ingredients')
            .where('aliases', arrayContains: parsed.name.toLowerCase().trim())
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          resolvedNeedsMapping = false;
        } else {
          resolvedNeedsMapping = resolvedIngredientId == null;
        }
      }
    }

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
      warning: warning,
      ingredientId: resolvedIngredientId,
      needsMapping: resolvedNeedsMapping,
    );

    await _mergeShoppingItems([item]);
  }

  Future<int> processReceiptImage(Uint8List imageBytes) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return 0;

    final optimizedImage = await _ref
        .read(imageOptimizationServiceProvider)
        .optimizeReceiptImage(imageBytes);
    final receiptHash = sha256.convert(optimizedImage.bytes).toString();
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

    var refunded = false;
    Future<void> refundOnce() async {
      if (refunded) return;
      refunded = true;
      await _ref.read(aiCreditServiceProvider).refund(creditResult.spend);
    }

    final parser = _ref.read(receiptParserServiceProvider);
    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);
    try {
      final data = await parser.parse(optimizedImage.bytes);
      if (data == null || data.items.isEmpty) {
        await refundOnce();
        return 0;
      }

      final personalization =
          _ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final now = DateTime.now().microsecondsSinceEpoch;
      final nextItems = <ShoppingListItem>[];

      for (final receiptItem in data.items) {
        final input =
            '${receiptItem.quantity} ${receiptItem.unit} ${receiptItem.name}';
        final parsed = UnitConverter.parseSmart(input);
        if (parsed.name.isEmpty) continue;

        final analysis = IngredientAnalyzer.analyze(parsed.name);
        final ingredientId = await pantryIngredientService
            .resolveBrandToIngredient(parsed.name);
        final quantity = _shoppingQuantityLabel(parsed.quantity, parsed.unit);
        nextItems.add(
          ShoppingListItem(
            id: '${now + nextItems.length}',
            name: parsed.name,
            quantity: quantity,
            quantityValue: parsed.quantity,
            quantityUnit: parsed.unit,
            quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
            category: receiptItem.category.isNotEmpty
                ? receiptItem.category
                : analysis.category,
            storageType: analysis.storageType,
            isChecked: true,
            pantrySynced: false,
            createdAt: now + nextItems.length,
            price: receiptItem.price,
            currency: data.currency,
            warning: _personalizationWarning(parsed.name, personalization),
            ingredientId: ingredientId,
            needsMapping: ingredientId == null,
          ),
        );
      }

      if (nextItems.isEmpty) {
        await refundOnce();
        return 0;
      }

      await _mergeShoppingItems(nextItems);
      return nextItems.length;
    } catch (_) {
      await refundOnce();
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

    final Map<String, ({double quantity, String unit})> pantryQuantities = {};
    for (final line in pantryLines) {
      if (line.quantityValue <= 0 || line.identityConfidence < 0.8) continue;
      final norm = UnitConverter.normalize(
        line.quantityValue,
        line.quantityUnit,
      );

      final key = _shoppingIdentityKey(
        ingredientId: line.ingredientId.isNotEmpty
            ? line.ingredientId
            : line.id,
        name: line.displayName,
      );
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

    for (final ingredient in recipe.ingredients) {
      final scaledQty = ingredient.quantity * scale;
      if (scaledQty <= 0 &&
          ingredient.unit.toLowerCase() != 'secukupnya' &&
          ingredient.unit.toLowerCase() != 'as needed') {
        continue;
      }

      final integrated = IntegratedIngredient.fromRecipeIngredient(
        ingredient.copyWith(quantity: scaledQty),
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
      if (inPantry != null) {
        available +=
            UnitConverter.convert(inPantry.quantity, inPantry.unit, baseUnit) ??
            0;
      }

      // Check Shopping List (already planned)
      final inShopping = shoppingQuantities[key];
      if (inShopping != null) {
        available +=
            UnitConverter.convert(
              inShopping.quantity,
              inShopping.unit,
              baseUnit,
            ) ??
            0;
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
            recipeNeededQuantityValue: recipeNeededQuantity.quantity,
            recipeNeededQuantityUnit: recipeNeededQuantity.unit,
            recipeNeededQuantityLabel: _shoppingQuantityLabel(
              recipeNeededQuantity.quantity,
              recipeNeededQuantity.unit,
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
    await _mutateExistingItemById(
      id,
      (item) => item.copyWith(isChecked: isChecked),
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
    for (final item in bought) {
      if (item.pantrySynced) {
        completedIds.add(item.id);
        continue;
      }

      try {
        if (await _addBoughtItemToPantry(item)) {
          added++;
          completedIds.add(item.id);
        } else {
          failedIds.add(item.id);
        }
      } catch (e) {
        failedIds.add(item.id);
        if (kDebugMode) {
          print('[ShoppingListController] Error syncing ${item.name}: $e');
        }
      }
    }

    if (completedIds.isNotEmpty) {
      final completedItems = bought
          .where((item) => completedIds.contains(item.id))
          .toList();
      final costSnapshot = _shoppingHistoryCostSnapshot(completedItems);
      try {
        await FirebaseFirestore.instance.collection('shopping_history').add({
          'userId': user.id,
          'householdId': householdId,
          'completedAt': FieldValue.serverTimestamp(),
          'items': completedItems.map((item) => item.toMap()).toList(),
          ...costSnapshot,
        });
      } catch (e) {
        if (kDebugMode) {
          print('[ShoppingListController] Error saving history: $e');
        }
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
      if (kDebugMode) print('[ShoppingListController] Error clearing list: $e');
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
    final now = DateTime.now().microsecondsSinceEpoch;

    final commonSeeds = [
      (
        'Eggs',
        personalization.region == 'USA' ? '1 dozen' : '6 pcs',
        'Protein',
      ),
      ('Milk', personalization.region == 'USA' ? '1 gal' : '1 l', 'Dairy'),
      ('Bread', '1 loaf', 'Pantry'),
      ('Garlic', '1 bulb', 'Produce'),
      ('Onion', '2 pcs', 'Produce'),
    ];

    final Map<String, List<(String, String, String)>> regionalSeeds = {
      'Indonesia': [
        ('Rice', '1 kg', 'Pantry'),
        ('Shallots', '100 g', 'Produce'),
        ('Chili', '50 g', 'Produce'),
        ('Cooking Oil', '1 l', 'Pantry'),
      ],
      'USA': [
        ('Rice', '2 lbs', 'Pantry'),
        ('Potatoes', '5 lbs', 'Produce'),
        ('Butter', '1 stick', 'Dairy'),
      ],
    };

    final Set<(String, String, String)> nextSeeds = {...commonSeeds};

    if (regionalSeeds.containsKey(personalization.region)) {
      nextSeeds.addAll(regionalSeeds[personalization.region]!);
    }

    // Filter out based on dietary/prohibitions (simplified)
    final filteredSeeds = nextSeeds.where((seed) {
      final name = seed.$1.toLowerCase();
      if (personalization.dietaryPreferences.contains('Vegan') &&
          seed.$3 == 'Protein' &&
          (name.contains('egg') || name.contains('meat'))) {
        return false;
      }
      if (personalization.dietaryPreferences.contains('Vegan') &&
          seed.$3 == 'Dairy') {
        return false;
      }
      for (final prohibition in personalization.foodProhibitions) {
        if (name.contains(prohibition.toLowerCase())) return false;
      }
      return true;
    }).toList();

    final seedItems = <ShoppingListItem>[];
    for (var i = 0; i < filteredSeeds.length; i++) {
      final seed = filteredSeeds[i];
      final parsed = IntegratedIngredient.parseQuantity(seed.$2);
      seedItems.add(
        ShoppingListItem(
          id: '${now + i}',
          name: seed.$1,
          quantity: seed.$2,
          quantityValue: parsed.quantity,
          quantityUnit: parsed.unit,
          quantityIntent: _quantityIntentFor(parsed.quantity, parsed.unit),
          category: seed.$3,
          isChecked: false,
          pantrySynced: false,
          createdAt: now + i,
        ),
      );
    }

    await _seedShoppingItemsIfEmpty(seedItems);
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
      if (kDebugMode) {
        print('[ShoppingListController] Error fetching current items: $e');
      }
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
      final db = FirebaseFirestore.instance;
      final listRef = db.collection('shopping_lists').doc(householdId);
      final itemsRef = listRef.collection('items');
      final mergedCandidates = _mergeCandidateItems(items);
      if (mergedCandidates.isEmpty) return;

      await db.runTransaction<void>((transaction) async {
        final snapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};
        for (final item in mergedCandidates) {
          final itemRef = itemsRef.doc(item.id);
          snapshots[item.id] = await transaction.get(itemRef);
        }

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
            final merged = [existing];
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
      if (kDebugMode) print('[ShoppingListController] Write error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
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
        final listSnapshot = await transaction.get(listRef);
        final itemCount =
            (listSnapshot.data()?['itemCount'] as num?)?.toInt() ?? 0;
        if (itemCount > 0) return;

        final existingSeedSnapshots =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final seed in mergedSeeds) {
          existingSeedSnapshots.add(
            await transaction.get(itemsRef.doc(seed.id)),
          );
        }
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
      if (kDebugMode) print('[ShoppingListController] Write error: $e');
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
        if (target != null && target.id.isNotEmpty && target.name.isNotEmpty) {
          final merged = [target];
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
            : -oldChecked;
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
      if (kDebugMode) print('[ShoppingListController] Write error: $e');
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
      if (kDebugMode) print('[ShoppingListController] Write error: $e');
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
      final completedSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in completed) {
        completedSnapshots.add(await transaction.get(itemsRef.doc(item.id)));
      }

      final failedSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final item in failed) {
        failedSnapshots.add(await transaction.get(itemsRef.doc(item.id)));
      }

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
        message.contains('failed-precondition');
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

  Future<bool> _addBoughtItemToPantry(ShoppingListItem item) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return false;

    String? householdId = user.currentHouseholdId;
    if (householdId == null || householdId.isEmpty) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.id)
          .get();
      householdId = doc.data()?['currentHouseholdId']?.toString();
      if (householdId == null || householdId.isEmpty) {
        householdId = 'private_${user.id}';
      }
    }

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
          householdId: householdId,
          actorUserId: user.id,
          draft: draft,
          price: item.price,
          currency: item.currency,
          city: item.city ?? personalization.city,
          district: item.district ?? personalization.district,
          subdistrict: item.subdistrict ?? personalization.subdistrict,
        );
    return true;
  }
}
