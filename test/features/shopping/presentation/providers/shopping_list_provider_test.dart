import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/features/shopping/presentation/providers/shopping_list_provider.dart';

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
  );
}
