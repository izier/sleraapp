import '../../../../shared/utils/ingredient_analyzer.dart';
import '../entities/shopping_item.dart';

class ShoppingAisleGroup {
  const ShoppingAisleGroup({
    required this.aisle,
    required this.items,
  });

  final String aisle;
  final List<ShoppingListItem> items;
}

class ShoppingInStoreLayout {
  const ShoppingInStoreLayout({
    required this.aisleGroups,
    required this.inCartItems,
  });

  final List<ShoppingAisleGroup> aisleGroups;
  final List<ShoppingListItem> inCartItems;

  bool get isEmpty => aisleGroups.isEmpty && inCartItems.isEmpty;
}

/// Normalizes shopping items into canonical supermarket walk order for
/// distraction-free In-Store Shopping Mode.
class ShoppingAisleSorter {
  const ShoppingAisleSorter._();

  static const List<String> canonicalAisleOrder = [
    'Produce',
    'Protein',
    'Dairy',
    'Pantry',
    'Beverages',
    'Frozen',
    'Other',
  ];

  static String normalizeAisle(ShoppingListItem item) {
    final rawCategory = item.category.trim();
    final department = rawCategory.isEmpty
        ? IngredientAnalyzer.analyze(
            item.name,
            storageType: item.storageType,
          ).category
        : IngredientAnalyzer.toDepartment(
            rawCategory,
            ingredientId: item.ingredientId,
          );
    return canonicalAisleOrder.contains(department) ? department : 'Other';
  }

  static int aisleSortIndex(String aisle) {
    final idx = canonicalAisleOrder.indexOf(aisle);
    return idx >= 0 ? idx : canonicalAisleOrder.length - 1;
  }

  static ShoppingInStoreLayout groupForInStoreMode(
    List<ShoppingListItem> items,
  ) {
    final buckets = <String, List<ShoppingListItem>>{};
    final inCart = <ShoppingListItem>[];

    for (final item in items) {
      if (item.isChecked) {
        inCart.add(item);
        continue;
      }
      final aisle = normalizeAisle(item);
      buckets.putIfAbsent(aisle, () => []).add(item);
    }

    final groups = <ShoppingAisleGroup>[
      for (final aisle in canonicalAisleOrder)
        if (buckets[aisle] case final List<ShoppingListItem> aisleItems)
          ShoppingAisleGroup(aisle: aisle, items: List.unmodifiable(aisleItems)),
    ];

    return ShoppingInStoreLayout(
      aisleGroups: List.unmodifiable(groups),
      inCartItems: List.unmodifiable(inCart),
    );
  }
}
