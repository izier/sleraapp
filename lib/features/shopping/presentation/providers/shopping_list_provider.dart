import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/utils/number_utils.dart';
import '../../../../shared/models/integrated_ingredient.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_quick_parser.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import 'package:bumbu/shared/utils/ingredient_analyzer.dart';
import 'package:bumbu/shared/utils/unit_converter.dart';
import 'package:bumbu/shared/utils/allergen_dictionary.dart';
import '../../../../services/ai/ai_providers.dart';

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
    );
  }
}

final shoppingListProvider = StreamProvider<List<ShoppingListItem>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null || user.currentHouseholdId == null) return Stream.value(const []);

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
  }) async {
    final input = quantity.isEmpty ? name : '$quantity $name';
    final parsed = UnitConverter.parseSmart(input);
    if (parsed.name.isEmpty) return;

    final analysis = IngredientAnalyzer.analyze(parsed.name);
    final personalization = _ref.read(personalizationProvider).asData?.value ?? UserPersonalization.empty();
    
    // Check for personalization warnings
    String? warning;
    for (final allergy in personalization.allergies) {
      if (AllergenDictionary.matchesAllergy(allergy, parsed.name)) {
        warning = 'Allergy Warning: ${parsed.name} matches your allergy to $allergy';
        break;
      }
    }

    final items = await _currentItems();
    
    // Check for existing item to merge
    final existingIndex = items.indexWhere((i) => i.name.toLowerCase() == parsed.name.toLowerCase() && i.isChecked == isChecked);
    
    if (existingIndex != -1) {
      final existing = items[existingIndex];
      final existingParsed = IntegratedIngredient.parseQuantity(existing.quantity);
      final merged = UnitConverter.add(
        existingParsed.quantity,
        existingParsed.unit,
        parsed.quantity,
        parsed.unit,
      );
      
      final qtyLabel = merged.quantity == merged.quantity.toInt() 
          ? '${merged.quantity.toInt()}${merged.unit.isNotEmpty ? ' ${merged.unit}' : ''}'
          : '${merged.quantity.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}${merged.unit.isNotEmpty ? ' ${merged.unit}' : ''}';

      items[existingIndex] = existing.copyWith(
        quantity: qtyLabel,
        price: (existing.price ?? 0) + (price ?? 0),
      );
      await _writeItems(items);
      return;
    }

    final now = DateTime.now().microsecondsSinceEpoch;
    final qtyLabel = parsed.quantity == parsed.quantity.toInt()
        ? '${parsed.quantity.toInt()}${parsed.unit.isNotEmpty ? ' ${parsed.unit}' : ''}'
        : '${parsed.quantity.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}${parsed.unit.isNotEmpty ? ' ${parsed.unit}' : ''}';

    final next = [
      ...items,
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
      ),
    ];
    await _writeItems(next);
  }

  Future<void> processReceiptImage(Uint8List imageBytes) async {
    final parser = _ref.read(receiptParserServiceProvider);
    final data = await parser.parse(imageBytes);
    if (data == null) return;

    for (final item in data.items) {
      await addItem(
        name: item.name,
        quantity: '${item.quantity} ${item.unit}',
        price: item.price,
        currency: data.currency,
        category: item.category,
        isChecked: true, // Receipt items are already bought
      );
    }
  }

  Future<int> addMissingRecipeIngredients({
    required Recipe recipe,
    required List<PantryLine> pantryLines,
    double scale = 1.0,
  }) async {
    final currentItems = await _currentItems();
    final shoppingNames = currentItems
        .map(
          (item) => IntegratedIngredient.fromShoppingFields(
            name: item.name,
            quantity: item.quantity,
          ).normalizedName,
        )
        .toSet();
    final pantryNames = pantryLines
        .where(
          (line) => line.quantityValue > 0 && line.identityConfidence >= 0.85,
        )
        .map((line) => IntegratedIngredient.fromPantryLine(line).normalizedName)
        .toSet();

    final now = DateTime.now().microsecondsSinceEpoch;
    final nextItems = [...currentItems];
    var added = 0;

    for (final ingredient in recipe.ingredients) {
      final scaledIngredient = ingredient.copyWith(
        quantity: ingredient.quantity * scale,
      );
      final integrated = IntegratedIngredient.fromRecipeIngredient(scaledIngredient);

      if (integrated.normalizedName.isEmpty) continue;
      if (pantryNames.contains(integrated.normalizedName)) continue;
      if (shoppingNames.contains(integrated.normalizedName)) continue;

      final analysis = IngredientAnalyzer.analyze(integrated.name);

      nextItems.add(
        ShoppingListItem(
          id: '${now + added}',
          name: integrated.name,
          quantity: _purchaseQuantityFor(integrated),
          category: analysis.category,
          storageType: analysis.storageType,
          isChecked: false,
          pantrySynced: false,
          createdAt: now + added,
          recipeId: recipe.id,
          recipeTitle: recipe.title,
        ),
      );
      shoppingNames.add(integrated.normalizedName);
      added++;
    }

    if (added > 0) await _writeItems(nextItems);
    return added;
  }

  Future<void> updateItem(ShoppingListItem item) async {
    final items = await _currentItems();
    final index = items.indexWhere((i) => i.id == item.id);
    if (index == -1) return;

    items[index] = item;
    await _writeItems(items);
  }

  Future<bool> toggleItem(String id, bool isChecked) async {
    final items = await _currentItems();
    final next = items.map((item) {
      if (item.id != id) return item;
      return item.copyWith(isChecked: isChecked);
    }).toList();
    await _writeItems(next);
    return false;
  }

  Future<int> clearBoughtItemsToPantry() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return 0;

    final items = await _currentItems();
    final bought = items
        .where((item) => item.isChecked)
        .toList();

    if (bought.isEmpty) return 0;

    // 1. Save to History
    try {
      await FirebaseFirestore.instance.collection('shopping_history').add({
        'userId': user.id,
        'completedAt': FieldValue.serverTimestamp(),
        'items': bought.map((item) => item.toMap()).toList(),
      });
    } catch (e) {
      if (kDebugMode) print('[ShoppingListController] Error saving history: $e');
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
          if (kDebugMode) print('[ShoppingListController] Error syncing ${item.name}: $e');
          // Continue with next items
        }
      }
    }

    // 3. Remove from shopping list
    try {
      await _writeItems(items.where((item) => !item.isChecked).toList());
    } catch (e) {
      if (kDebugMode) print('[ShoppingListController] Error clearing list: $e');
    }

    return added;
  }

  Future<void> deleteItem(String id) async {
    final items = await _currentItems();
    await _writeItems(items.where((item) => item.id != id).toList());
  }

  Future<void> seedEssentials() async {
    final items = await _currentItems();
    if (items.isNotEmpty) return;

    final personalization = _ref.read(personalizationProvider).asData?.value ?? UserPersonalization.empty();
    final now = DateTime.now().microsecondsSinceEpoch;
    
    final commonSeeds = [
      ('Eggs', personalization.region == 'USA' ? '1 dozen' : '6 pcs', 'Protein'),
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
      if (personalization.dietaryPreferences.contains('Vegan') && seed.$3 == 'Protein' && (name.contains('egg') || name.contains('meat'))) return false;
      if (personalization.dietaryPreferences.contains('Vegan') && seed.$3 == 'Dairy') return false;
      for (final prohibition in personalization.foodProhibitions) {
        if (name.contains(prohibition.toLowerCase())) return false;
      }
      return true;
    }).toList();

    await _writeItems([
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
  }

  Future<List<ShoppingListItem>> _currentItems() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || user.currentHouseholdId == null) return const <ShoppingListItem>[];

    try {
      final doc = await FirebaseFirestore.instance
          .collection('shopping_lists')
          .doc(user.currentHouseholdId)
          .get();
      
      if (!doc.exists) return const <ShoppingListItem>[];

      final data = doc.data();
      final rawItems = data?['items'];
      if (rawItems is! List) return const <ShoppingListItem>[];

      return rawItems
          .whereType<Map>()
          .map((item) {
            return ShoppingListItem.fromMap(
              item.map((key, value) => MapEntry(key.toString(), value)),
            );
          })
          .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
          .toList();
    } catch (e) {
      if (kDebugMode) print('[ShoppingListController] Error fetching current items: $e');
      return const <ShoppingListItem>[];
    }
  }

  Future<void> _writeItems(List<ShoppingListItem> items) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || user.currentHouseholdId == null) return;

    await FirebaseFirestore.instance
        .collection('shopping_lists')
        .doc(user.currentHouseholdId)
        .set({
          'items': items.map((item) => item.toMap()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true),);
  }

  String _purchaseQuantityFor(IntegratedIngredient ingredient) {
    final unit = ingredient.unit.toLowerCase().trim();
    final name = ingredient.name.toLowerCase();

    final isSmallCookingUnit = [
      'tbsp', 'tsp', 'sdm', 'sdt', 'sendok', 'pinch', 'cubit', 'secukupnya', 'siung', 'clove',
    ].any((u) => unit.contains(u));

    // If it's a tiny amount or "as needed", suggest a standard purchase size
    if (ingredient.isAsNeeded || isSmallCookingUnit || (unit == 'g' && ingredient.quantity < 50) || (unit == 'ml' && ingredient.quantity < 50)) {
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

    final parsed = IntegratedIngredient.parseQuantity(item.quantity);
    final PantryQuickDraft draft = (
      name: item.name,
      amount: parsed.quantity > 0 ? parsed.quantity : 1.0,
      unit: parsed.unit,
      confidence: ConfidenceLevel.high,
    );

    await _ref
        .read(pantryRepositoryProvider)
        .appendSmartParseAdd(
          userId: user.id,
          householdId: user.currentHouseholdId!,
          actorUserId: user.id,
          draft: draft,
          price: item.price,
          currency: item.currency,
        );
    return true;
  }
}
