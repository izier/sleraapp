import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/domain/services/shopping_aisle_sorter.dart';

void main() {
  ShoppingListItem makeItem({
    required String id,
    required String name,
    required String category,
    String? ingredientId,
    bool isChecked = false,
  }) {
    return ShoppingListItem(
      id: id,
      name: name,
      quantity: '1 pc',
      quantityValue: 1,
      quantityUnit: 'pc',
      category: category,
      isChecked: isChecked,
      pantrySynced: false,
      createdAt: 1700000000,
      ingredientId: ingredientId,
    );
  }

  group('ShoppingAisleSorter', () {
    test('normalizes raw ontology categories and ingredientIds into canonical departments', () {
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(id: '1', name: 'Spinach', category: 'vegetables'),
        ),
        equals('Produce'),
      );
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(
            id: '2',
            name: 'Chicken Egg',
            category: 'dairy_eggs',
            ingredientId: 'chicken_egg',
          ),
        ),
        equals('Protein'),
      );
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(id: '3', name: 'Milk', category: 'dairy_eggs'),
        ),
        equals('Dairy'),
      );
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(
            id: '4',
            name: 'Green Tea',
            category: 'packaged',
            ingredientId: 'tea',
          ),
        ),
        equals('Beverages'),
      );
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(id: '5', name: 'Dumplings', category: 'frozen'),
        ),
        equals('Frozen'),
      );
      expect(
        ShoppingAisleSorter.normalizeAisle(
          makeItem(id: '6', name: 'Aluminum Foil', category: 'household_misc'),
        ),
        equals('Other'),
      );
    });

    test('groups unchecked items in canonical supermarket walk order and separates checked items to In Cart', () {
      final items = [
        makeItem(id: '1', name: 'Ice Cream', category: 'Frozen'),
        makeItem(id: '2', name: 'Olive Oil', category: 'Pantry'),
        makeItem(id: '3', name: 'Garlic', category: 'Produce'),
        makeItem(id: '4', name: 'Milk', category: 'Dairy'),
        makeItem(id: '5', name: 'Tofu', category: 'tofu_tempeh'),
        makeItem(id: '6', name: 'Coffee', category: 'Beverages'),
        makeItem(id: '7', name: 'Foil', category: 'Other'),
        makeItem(
          id: '8',
          name: 'Tomatoes',
          category: 'Produce',
          isChecked: true,
        ),
        makeItem(
          id: '9',
          name: 'Eggs',
          category: 'Protein',
          isChecked: true,
        ),
      ];

      final layout = ShoppingAisleSorter.groupForInStoreMode(items);

      expect(
        layout.aisleGroups.map((g) => g.aisle).toList(),
        equals([
          'Produce',
          'Protein',
          'Dairy',
          'Pantry',
          'Beverages',
          'Frozen',
          'Other',
        ]),
      );
      expect(layout.aisleGroups[0].items.map((i) => i.name), equals(['Garlic']));
      expect(layout.aisleGroups[1].items.map((i) => i.name), equals(['Tofu']));
      expect(layout.inCartItems.map((i) => i.id), equals(['8', '9']));
    });

    test('omits empty aisles from aisleGroups', () {
      final items = [
        makeItem(id: '1', name: 'Carrots', category: 'Produce'),
        makeItem(id: '2', name: 'Rice', category: 'Pantry'),
      ];

      final layout = ShoppingAisleSorter.groupForInStoreMode(items);
      expect(layout.aisleGroups.map((g) => g.aisle), equals(['Produce', 'Pantry']));
      expect(layout.inCartItems, isEmpty);
    });
  });
}
