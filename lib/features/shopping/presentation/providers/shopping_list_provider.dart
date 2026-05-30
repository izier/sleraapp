import 'dart:async';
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
import 'package:bumbu/features/pantry/domain/services/pantry_ingredient_service.dart';
import 'package:bumbu/features/pantry/domain/services/pantry_ingredient.dart';
import '../../../../services/ai/ai_providers.dart';

import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';

class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.name,
    required this.quantity,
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

    return ShoppingListItem(
      id: data['id']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      quantity: data['quantity']?.toString() ?? '',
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
    String? name,
    String? quantity,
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
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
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

class ShoppingListConflictException implements Exception {
  const ShoppingListConflictException();
}

final shoppingListProvider = StreamProvider<List<ShoppingListItem>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null || user.currentHouseholdId == null) {
    return Stream.value(const []);
  }

  return FirebaseFirestore.instance
      .collection('shopping_lists')
      .doc(user.currentHouseholdId)
      .snapshots()
      .map((doc) {
        final rawItems = doc.data()?['items'];
        if (rawItems is! List) return const <ShoppingListItem>[];

        final items = rawItems
            .whereType<Map>()
            .map((item) {
              return ShoppingListItem.fromMap(
                item.map((key, value) => MapEntry(key.toString(), value)),
              );
            })
            .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
            .toList();
        items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return items;
      });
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

    // Check for personalization warnings
    String? warning;
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, parsed.name)) {
        warning =
            'Allergy Warning: ${parsed.name} matches your allergy to $allergy';
        break;
      }
    }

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
    final qtyLabel = Ingredient.formatQuantity(parsed.quantity, parsed.unit);

    await _mutateItems<void>((items) {
      final existingIndex = items.indexWhere(
        (i) =>
            i.name.toLowerCase() == parsed.name.toLowerCase() &&
            i.isChecked == isChecked,
      );

      if (existingIndex != -1) {
        final existing = items[existingIndex];
        final existingParsed = IntegratedIngredient.parseQuantity(
          existing.quantity,
        );
        final merged = UnitConverter.add(
          existingParsed.quantity,
          existingParsed.unit,
          parsed.quantity,
          parsed.unit,
        );

        final mergedQtyLabel = Ingredient.formatQuantity(
          merged.quantity,
          merged.unit,
        );

        items[existingIndex] = existing.copyWith(
          quantity: mergedQtyLabel,
          price: (existing.price ?? 0) + (price ?? 0),
        );
        return;
      }

      items.add(
        ShoppingListItem(
          id: now.toString(),
          name: parsed.name,
          quantity: qtyLabel,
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
        ),
      );
    });
  }

  Future<int> processReceiptImage(Uint8List imageBytes) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return 0;

    final creditResult = await _ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: AiCreditAction.receiptOcr,
          sourceId: 'receipt_${DateTime.now().millisecondsSinceEpoch}',
        );
    if (!creditResult.allowed) {
      throw AiCreditException(
        creditResult.reason ?? AiCreditDenialReason.unknown,
      );
    }

    final parser = _ref.read(receiptParserServiceProvider);
    final pantryIngredientService = _ref.read(pantryIngredientServiceProvider);
    final data = await (() async {
      try {
        return await parser.parse(imageBytes);
      } catch (_) {
        await _ref.read(aiCreditServiceProvider).refund(creditResult.spend);
        rethrow;
      }
    }());
    if (data == null || data.items.isEmpty) {
      await _ref.read(aiCreditServiceProvider).refund(creditResult.spend);
      return 0;
    }

    int addedCount = 0;
    for (final item in data.items) {
      final ingredientId = await pantryIngredientService
          .resolveBrandToIngredient(item.name);

      await addItem(
        name: item.name,
        quantity: '${item.quantity} ${item.unit}',
        price: item.price,
        currency: data.currency,
        category: item.category,
        isChecked: true, // Receipt items are already bought
        ingredientId: ingredientId,
        needsMapping: ingredientId == null,
      );
      addedCount++;
    }
    return addedCount;
  }

  Future<int> addMissingRecipeIngredients({
    required Recipe recipe,
    required List<PantryLine> pantryLines,
    double scale = 1.0,
  }) async {
    return _mutateItems<int>((currentItems) {
      // Map of normalized name to total quantity in base units
      final Map<String, ({double quantity, String unit})> shoppingQuantities =
          {};
      for (final item in currentItems) {
        if (item.isChecked) continue;
        final integrated = IntegratedIngredient.fromShoppingFields(
          name: item.name,
          quantity: item.quantity,
        );
        final norm = UnitConverter.normalize(
          integrated.quantity,
          integrated.unit,
        );

        final key = integrated.normalizedName;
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
          shoppingQuantities[key] = (
            quantity: added.quantity,
            unit: added.unit,
          );
        }
      }

      final Map<String, ({double quantity, String unit})> pantryQuantities = {};
      for (final line in pantryLines) {
        if (line.quantityValue <= 0 || line.identityConfidence < 0.8) continue;
        final norm = UnitConverter.normalize(
          line.quantityValue,
          line.quantityUnit,
        );

        final key = IntegratedIngredient.fromPantryLine(line).normalizedName;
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
      final nextItems = [...currentItems];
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
        final key = integrated.normalizedName;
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
              UnitConverter.convert(
                inPantry.quantity,
                inPantry.unit,
                baseUnit,
              ) ??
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

          nextItems.add(
            ShoppingListItem(
              id: '${now + addedCount}',
              name: integrated.name,
              quantity: _purchaseQuantityFor(
                integrated.copyWith(
                  quantity: needed > 0 ? needed : integrated.quantity,
                ),
              ),
              category: analysis.category,
              storageType: analysis.storageType,
              isChecked: false,
              pantrySynced: false,
              createdAt: now + addedCount,
              recipeId: recipe.id,
              recipeTitle: recipe.title,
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

      if (addedCount > 0) {
        currentItems
          ..clear()
          ..addAll(nextItems);
      }
      return addedCount;
    });
  }

  Future<void> updateItem(ShoppingListItem item) async {
    await _mutateItems<void>((items) {
      final index = items.indexWhere((i) => i.id == item.id);
      if (index == -1) return;
      items[index] = item;
    });
  }

  Future<bool> toggleItem(String id, bool isChecked) async {
    await _mutateItems<void>((items) {
      final index = items.indexWhere((item) => item.id == id);
      if (index == -1) return;
      items[index] = items[index].copyWith(isChecked: isChecked);
    });
    return false;
  }

  Future<int> clearBoughtItemsToPantry() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return 0;

    final items = await _currentItems();
    final bought = items.where((item) => item.isChecked).toList();

    if (bought.isEmpty) return 0;
    final boughtIds = bought.map((item) => item.id).toSet();
    final householdId = await _resolveHouseholdId(user);

    // 1. Save to History
    try {
      await FirebaseFirestore.instance.collection('shopping_history').add({
        'userId': user.id,
        'householdId': householdId,
        'completedAt': FieldValue.serverTimestamp(),
        'items': bought.map((item) => item.toMap()).toList(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('[ShoppingListController] Error saving history: $e');
      }
    }

    // 2. Sync to Pantry
    var added = 0;
    for (final item in bought) {
      if (!item.pantrySynced) {
        try {
          if (await _addBoughtItemToPantry(item)) {
            added++;
          }
        } catch (e) {
          if (kDebugMode) {
            print('[ShoppingListController] Error syncing ${item.name}: $e');
          }
          // Continue with next items
        }
      }
    }

    // 3. Remove from shopping list
    try {
      await _mutateItems<void>((items) {
        items.removeWhere(
          (item) => boughtIds.contains(item.id) && item.isChecked,
        );
      });
    } catch (e) {
      if (kDebugMode) print('[ShoppingListController] Error clearing list: $e');
    }

    return added;
  }

  Future<void> deleteItem(String id) async {
    await _mutateItems<void>((items) {
      items.removeWhere((item) => item.id == id);
    });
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

    await _mutateItems<void>((items) {
      if (items.isNotEmpty) return;
      items.addAll([
        for (var i = 0; i < filteredSeeds.length; i++)
          ShoppingListItem(
            id: '${now + i}',
            name: filteredSeeds[i].$1,
            quantity: filteredSeeds[i].$2,
            category: filteredSeeds[i].$3,
            isChecked: false,
            pantrySynced: false,
            createdAt: now + i,
          ),
      ]);
    });
  }

  Future<List<ShoppingListItem>> _currentItems() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return const <ShoppingListItem>[];

    try {
      final householdId = await _resolveHouseholdId(user);
      final doc = await FirebaseFirestore.instance
          .collection('shopping_lists')
          .doc(householdId)
          .get();

      return _itemsFromData(doc.data());
    } catch (e) {
      if (kDebugMode) {
        print('[ShoppingListController] Error fetching current items: $e');
      }
      return const <ShoppingListItem>[];
    }
  }

  Future<T> _mutateItems<T>(
    T Function(List<ShoppingListItem> items) mutate,
  ) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    try {
      final householdId = await _resolveHouseholdId(user);
      final listRef = FirebaseFirestore.instance
          .collection('shopping_lists')
          .doc(householdId);

      return await FirebaseFirestore.instance.runTransaction<T>((
        transaction,
      ) async {
        final snapshot = await transaction.get(listRef);
        final items = _itemsFromData(snapshot.data());
        final result = mutate(items);
        transaction.set(listRef, {
          'items': items.map((item) => item.toMap()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return result;
      });
    } catch (e) {
      if (kDebugMode) print('[ShoppingListController] Write error: $e');
      if (_isConflictError(e)) {
        throw const ShoppingListConflictException();
      }
      rethrow;
    }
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

  List<ShoppingListItem> _itemsFromData(Map<String, dynamic>? data) {
    final rawItems = data?['items'];
    if (rawItems is! List) return <ShoppingListItem>[];

    return rawItems
        .whereType<Map>()
        .map((item) {
          return ShoppingListItem.fromMap(
            item.map((key, value) => MapEntry(key.toString(), value)),
          );
        })
        .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
        .toList();
  }

  bool _isConflictError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('aborted') ||
        message.contains('failed-precondition');
  }

  String _purchaseQuantityFor(IntegratedIngredient ingredient) {
    final unit = ingredient.unit.toLowerCase().trim();
    final name = ingredient.name.toLowerCase();

    final isSmallCookingUnit = [
      'tbsp',
      'tsp',
      'sdm',
      'sdt',
      'sendok',
      'pinch',
      'cubit',
      'secukupnya',
      'siung',
      'clove',
    ].any((u) => unit.contains(u));

    // If it's a tiny amount or "as needed", suggest a standard purchase size
    if (ingredient.isAsNeeded ||
        isSmallCookingUnit ||
        (unit == 'g' && ingredient.quantity < 50) ||
        (unit == 'ml' && ingredient.quantity < 50)) {
      if (name.contains('ketchup') ||
          name.contains('sauce') ||
          name.contains('mayonnaise') ||
          name.contains('mustard') ||
          name.contains('vinegar') ||
          name.contains('minyak') ||
          name.contains('oil') ||
          name.contains('kecap') ||
          name.contains('saus') ||
          name.contains('sirup') ||
          name.contains('syrup')) {
        return '1 bottle';
      }
      if (name.contains('salt') ||
          name.contains('pepper') ||
          name.contains('spice') ||
          name.contains('powder') ||
          name.contains('oregano') ||
          name.contains('cumin') ||
          name.contains('paprika') ||
          name.contains('garam') ||
          name.contains('merica') ||
          name.contains('ketumbar') ||
          name.contains('kunyit') ||
          name.contains('kaldu') ||
          name.contains('bumbu')) {
        return '1 jar';
      }
      if (name.contains('garlic') || name.contains('bawang putih')) {
        return '1 bulb';
      }
      if (name.contains('egg') || name.contains('telur')) {
        return '1 pack';
      }
      return '1 pack';
    }

    if (ingredient.quantityLabel.isNotEmpty) return ingredient.quantityLabel;
    return '1 pack';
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

    final parsed = IntegratedIngredient.parseQuantity(item.quantity);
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
