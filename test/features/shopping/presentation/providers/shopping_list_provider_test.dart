import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/shared/widgets/inputs/unified_item_sheet.dart';

void main() {
  group('mergeShoppingItemIntoList', () {
    test('merges duplicate unchecked items by quantity and price', () {
      final items = [
        _item(id: '1', name: 'chicken', quantity: '200 g', price: 20000),
      ];

      mergeShoppingItemIntoList(
        items,
        _item(
          id: '2',
          name: 'Chicken',
          quantity: '300 g',
          price: 30000,
          ingredientId: 'chicken',
        ),
      );

      expect(items, hasLength(1));
      expect(items.single.quantity, '500 g');
      expect(items.single.quantityValue, 500);
      expect(items.single.quantityUnit, 'g');
      expect(items.single.quantityIntent, 'measured');
      expect(items.single.price, 50000);
      expect(items.single.ingredientId, 'chicken');
    });

    test('keeps checked and unchecked rows separate', () {
      final items = [_item(id: '1', name: 'rice', quantity: '1 kg')];

      mergeShoppingItemIntoList(
        items,
        _item(id: '2', name: 'rice', quantity: '1 kg', isChecked: true),
      );

      expect(items, hasLength(2));
      expect(items.where((item) => item.isChecked), hasLength(1));
    });

    test('preserves an existing warning when merging', () {
      final items = [
        _item(id: '1', name: 'peanut', quantity: '1 pack', warning: 'allergy'),
      ];

      mergeShoppingItemIntoList(
        items,
        _item(id: '2', name: 'peanut', quantity: '1 pack'),
      );

      expect(items.single.warning, 'allergy');
    });

    test('merges items by ingredient identity when display names differ', () {
      final items = [
        _item(
          id: '1',
          name: 'ayam fillet',
          quantity: '200 g',
          ingredientId: 'chicken_breast',
        ),
      ];

      mergeShoppingItemIntoList(
        items,
        _item(
          id: '2',
          name: 'chicken breast',
          quantity: '300 g',
          ingredientId: 'chicken_breast',
        ),
      );

      expect(items, hasLength(1));
      expect(items.single.quantity, '500 g');
      expect(items.single.ingredientId, 'chicken_breast');
    });

    test('merges recipe-needed coverage separately from purchase quantity', () {
      final items = [
        _item(
          id: '1',
          name: 'soy sauce',
          quantity: '1 bottle',
          quantityValue: 1,
          quantityUnit: 'bottle',
          recipeNeededQuantityValue: 15,
          recipeNeededQuantityUnit: 'ml',
          recipeNeededQuantityLabel: '1 tbsp',
          ingredientId: 'soy_sauce',
        ),
      ];

      mergeShoppingItemIntoList(
        items,
        _item(
          id: '2',
          name: 'soy sauce',
          quantity: '1 bottle',
          quantityValue: 1,
          quantityUnit: 'bottle',
          recipeNeededQuantityValue: 15,
          recipeNeededQuantityUnit: 'ml',
          recipeNeededQuantityLabel: '1 tbsp',
          ingredientId: 'soy_sauce',
        ),
      );

      expect(items, hasLength(1));
      expect(items.single.quantity, '2 bottle');
      expect(items.single.quantityValue, 2);
      expect(items.single.quantityUnit, 'bottle');
      expect(items.single.recipeNeededQuantityValue, 30);
      expect(items.single.recipeNeededQuantityUnit, 'ml');
      expect(items.single.recipeNeededQuantityLabel, '30 ml');
    });
  });

  group('ShoppingPutAwayResult', () {
    test('reports successful and retry counts separately', () {
      const result = ShoppingPutAwayResult(addedToPantry: 2, keptForRetry: 1);

      expect(result.addedToPantry, 2);
      expect(result.keptForRetry, 1);
    });
  });

  group('shoppingListItemCounts', () {
    test('builds parent summary counts for item-doc shopping lists', () {
      final counts = shoppingListItemCounts([
        _item(id: '1', name: 'rice', quantity: '1 kg'),
        _item(id: '2', name: 'egg', quantity: '6 pcs', isChecked: true),
        _item(id: '3', name: 'milk', quantity: '1 l', isChecked: true),
      ]);

      expect(counts, {'itemCount': 3, 'checkedCount': 2});
    });
  });

  group('shoppingDeleteSummaryDeltaForItems', () {
    test('counts deleted items and checked rows once per batch', () {
      final delta = shoppingDeleteSummaryDeltaForItems([
        _item(id: '1', name: 'rice', quantity: '1 kg'),
        _item(id: '2', name: 'egg', quantity: '6 pcs', isChecked: true),
        _item(id: '3', name: 'milk', quantity: '1 l', isChecked: true),
      ]);

      expect(delta.itemCountDelta, -3);
      expect(delta.checkedCountDelta, -2);
    });
  });

  group('shoppingListItemDocumentId', () {
    test('is stable for equivalent ingredient identities', () {
      final first = _item(
        id: '1',
        name: 'Chicken Breast',
        quantity: '200 g',
        ingredientId: 'chicken_breast',
      );
      final second = _item(
        id: '2',
        name: 'ayam fillet',
        quantity: '300 g',
        ingredientId: 'chicken_breast',
      );

      expect(
        shoppingListItemDocumentId(first),
        shoppingListItemDocumentId(second),
      );
    });

    test('separates open and checked rows for the same ingredient', () {
      final open = _item(id: '1', name: 'rice', quantity: '1 kg');
      final checked = _item(
        id: '2',
        name: 'rice',
        quantity: '1 kg',
        isChecked: true,
      );

      expect(
        shoppingListItemDocumentId(open),
        isNot(shoppingListItemDocumentId(checked)),
      );
    });
  });

  group('buildReviewedReceiptShoppingItems', () {
    test('commits reviewed receipt rows by source id after removals', () {
      final drafts = [
        ReceiptShoppingDraft(
          reviewId: 'receipt:1',
          reviewStatus: 1,
          item: _item(
            id: '1',
            name: 'tomato',
            quantity: '2 pcs',
            quantityValue: 2,
            quantityUnit: 'pcs',
            ingredientId: 'tomato',
            warning: 'Review receipt item: raw line',
          ),
        ),
        ReceiptShoppingDraft(
          reviewId: 'receipt:2',
          reviewStatus: 0.4,
          item: _item(
            id: '2',
            name: 'milk',
            quantity: '1 l',
            quantityValue: 1,
            quantityUnit: 'l',
            ingredientId: 'milk',
            warning: 'Review receipt item: low_confidence',
            storeName: 'Super Indo',
            storeType: 'supermarket',
            price: 25000,
          ),
        ),
      ];

      final items = buildReviewedReceiptShoppingItems(
        drafts: drafts,
        createdAt: 9000,
        reviewedItems: const [
          UnifiedItemData(
            sourceId: 'receipt:2',
            name: 'oat milk',
            quantity: 2,
            unit: 'carton',
            category: 'Dairy',
            storageType: 'Fridge',
            price: 28000,
          ),
        ],
      );

      expect(items, hasLength(1));
      expect(items.single.id, '9000');
      expect(items.single.name, 'oat milk');
      expect(items.single.quantity, '2 carton');
      expect(items.single.quantityValue, 2);
      expect(items.single.quantityUnit, 'carton');
      expect(items.single.category, 'Dairy');
      expect(items.single.storageType, 'Fridge');
      expect(items.single.ingredientId, 'milk');
      expect(items.single.warning, 'Review receipt item: low_confidence');
      expect(items.single.storeName, 'Super Indo');
      expect(items.single.storeType, 'supermarket');
      expect(items.single.price, 28000);
    });
  });

  group('reviewedShoppingRemovalIds', () {
    test('matches reviewed remove rows once by current item name', () {
      final ids = reviewedShoppingRemovalIds(
        reviewedItems: const [
          UnifiedItemData(
            name: 'Rice',
            quantity: 1,
            unit: 'kg',
            isRemove: true,
          ),
          UnifiedItemData(
            name: 'rice ',
            quantity: 1,
            unit: 'kg',
            isRemove: true,
          ),
          UnifiedItemData(name: 'milk', quantity: 1, unit: 'l'),
        ],
        currentItems: [
          _item(id: 'a', name: 'rice', quantity: '1 kg'),
          _item(id: 'b', name: 'Rice', quantity: '500 g'),
          _item(id: 'c', name: 'milk', quantity: '1 l'),
        ],
      );

      expect(ids, unorderedEquals(['a', 'b']));
    });
  });

  group('shoppingItemMapsEqual', () {
    test('detects unchanged item payloads before writing', () {
      final item = _item(id: '1', name: 'rice', quantity: '1 kg');

      expect(shoppingItemMapsEqual(item.toMap(), item.toMap()), isTrue);
      expect(
        shoppingItemMapsEqual(
          item.toMap(),
          item.copyWith(isChecked: true).toMap(),
        ),
        isFalse,
      );
    });
  });

  group('buildPersonalizedShoppingRecommendations', () {
    test('uses localized region staples and skips pantry stock', () {
      final recommendations = buildPersonalizedShoppingRecommendations(
        personalization: UserPersonalization.empty().copyWith(
          region: 'Indonesia',
          unitSystem: 'Metric',
        ),
        pantryLines: [
          _pantryLine(
            id: 'rice',
            ingredientId: 'rice',
            displayName: 'Beras',
            quantityValue: 5,
            quantityUnit: 'kg',
          ),
        ],
        currentShoppingItems: const [],
        languageCode: 'id',
      );

      expect(
        recommendations.map((item) => item.ingredientId),
        isNot(contains('rice')),
      );
      expect(
        recommendations.map((item) => item.name),
        contains('Minyak goreng'),
      );
      expect(
        recommendations.map((item) => item.reason),
        everyElement(startsWith('Disarankan:')),
      );
    });

    test('skips items already planned in the shopping list', () {
      final recommendations = buildPersonalizedShoppingRecommendations(
        personalization: UserPersonalization.empty().copyWith(
          region: 'USA',
          unitSystem: 'Imperial',
        ),
        pantryLines: const [],
        currentShoppingItems: [
          _item(
            id: 'eggs',
            name: 'Eggs',
            quantity: '1 dozen',
            ingredientId: 'eggs',
          ),
        ],
        languageCode: 'en',
      );

      expect(
        recommendations.map((item) => item.ingredientId),
        isNot(contains('eggs')),
      );
      expect(recommendations.map((item) => item.name), contains('Bread'));
    });

    test('respects vegan personalization for cold-start recommendations', () {
      final recommendations = buildPersonalizedShoppingRecommendations(
        personalization: UserPersonalization.empty().copyWith(
          dietaryPreferences: const ['Vegan'],
        ),
        pantryLines: const [],
        currentShoppingItems: const [],
        languageCode: 'en',
      );

      final names = recommendations.map((item) => item.name.toLowerCase());
      expect(names, isNot(contains('eggs')));
      expect(names, isNot(contains('milk')));
    });

    test('recommends restocking when pantry line is decayed or status is unsure with low confidence', () {
      final recommendations = buildPersonalizedShoppingRecommendations(
        personalization: UserPersonalization.empty().copyWith(
          region: 'Indonesia',
          unitSystem: 'Metric',
        ),
        pantryLines: [
          PantryLine(
            id: 'rice',
            householdId: 'household',
            ingredientId: 'rice',
            displayName: 'Beras',
            quantityValue: 1,
            quantityUnit: 'kg',
            unitFamily: UnitFamily.mass,
            quantityConfidence: 0.2, // Low confidence
            identityConfidence: 0.9,
            lastEventAt: DateTime.now().subtract(const Duration(days: 60)),
            lastUpdatedAt: DateTime.now().subtract(const Duration(days: 60)),
            shelfLifeDays: 30, // Expired
            status: 'unsure',
          ),
        ],
        currentShoppingItems: const [],
        languageCode: 'id',
      );

      expect(
        recommendations.map((item) => item.ingredientId),
        contains('rice'),
      );
    });
  });
}

ShoppingListItem _item({
  required String id,
  required String name,
  required String quantity,
  bool isChecked = false,
  double? price,
  String? warning,
  String? ingredientId,
  double quantityValue = 0,
  String quantityUnit = '',
  double recipeNeededQuantityValue = 0,
  String recipeNeededQuantityUnit = '',
  String recipeNeededQuantityLabel = '',
  String? storeName,
  String? storeType,
  String? receiptId,
}) {
  return ShoppingListItem(
    id: id,
    name: name,
    quantity: quantity,
    quantityValue: quantityValue,
    quantityUnit: quantityUnit,
    recipeNeededQuantityValue: recipeNeededQuantityValue,
    recipeNeededQuantityUnit: recipeNeededQuantityUnit,
    recipeNeededQuantityLabel: recipeNeededQuantityLabel,
    category: 'Pantry',
    storageType: 'Pantry',
    isChecked: isChecked,
    pantrySynced: false,
    createdAt: id.hashCode,
    price: price,
    warning: warning,
    ingredientId: ingredientId,
    storeName: storeName,
    storeType: storeType,
    receiptId: receiptId,
  );
}

PantryLine _pantryLine({
  required String id,
  required String ingredientId,
  required String displayName,
  required double quantityValue,
  required String quantityUnit,
}) {
  return PantryLine(
    id: id,
    householdId: 'household',
    ingredientId: ingredientId,
    displayName: displayName,
    quantityValue: quantityValue,
    quantityUnit: quantityUnit,
    unitFamily: UnitFamily.count,
    quantityConfidence: 1,
    identityConfidence: 1,
    lastEventAt: DateTime(2026),
    lastUpdatedAt: DateTime(2026),
    status: 'in_stock',
  );
}
