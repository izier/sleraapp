import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/collections/domain/entities/collection_item.dart';
import 'package:slera/features/collections/domain/entities/slera_collection.dart';

void main() {
  group('CollectionItem Entity', () {
    test('serializes and deserializes recipe collection item correctly', () {
      final item = CollectionItem(
        id: 'item_1',
        type: CollectionItemType.recipe,
        refId: 'recipe_123',
        title: 'Delicious Pasta',
        thumbnailUrl: 'https://example.com/pasta.jpg',
        authorName: 'Chef Luigi',
        addedByUserId: 'user_1',
        addedByName: 'Alice',
        addedAt: DateTime(2026, 8, 20, 12, 0),
      );

      final map = item.toMap();
      expect(map['id'], 'item_1');
      expect(map['type'], 'recipe');
      expect(map['refId'], 'recipe_123');
      expect(map['title'], 'Delicious Pasta');
      expect(map['addedByName'], 'Alice');

      final fromMap = CollectionItem.fromMap(map);
      expect(fromMap.id, 'item_1');
      expect(fromMap.type, CollectionItemType.recipe);
      expect(fromMap.refId, 'recipe_123');
      expect(fromMap.title, 'Delicious Pasta');
      expect(fromMap.addedByName, 'Alice');
    });

    test('serializes and deserializes video bite collection item correctly', () {
      const item = CollectionItem(
        id: 'item_2',
        type: CollectionItemType.bite,
        refId: 'bite_456',
        title: 'Quick 15-min snack reel',
        thumbnailUrl: 'https://example.com/snack.jpg',
        authorName: 'Chef Mario',
        addedByUserId: 'user_2',
        addedByName: 'Bob',
      );

      final map = item.toMap();
      expect(map['type'], 'bite');
      expect(map['refId'], 'bite_456');

      final fromMap = CollectionItem.fromMap(map);
      expect(fromMap.type, CollectionItemType.bite);
      expect(fromMap.refId, 'bite_456');
      expect(fromMap.addedByName, 'Bob');
    });
  });

  group('SleraCollection Entity', () {
    test('creates collaborative collection and calculates counts correctly', () {
      const recipeItem = CollectionItem(
        id: 'item_1',
        type: CollectionItemType.recipe,
        refId: 'recipe_101',
        title: 'Avocado Toast',
        addedByName: 'Alice',
      );

      const biteItem = CollectionItem(
        id: 'item_2',
        type: CollectionItemType.bite,
        refId: 'bite_202',
        title: 'Sourdough scoring video',
        addedByName: 'Bob',
      );

      const collection = SleraCollection(
        id: 'col_1',
        userId: 'user_1',
        ownerName: 'Alice',
        title: 'Weekend Brunch Ideas',
        description: 'Collaborative board for Sunday brunch',
        isCollaborative: true,
        householdId: 'household_123',
        collaboratorIds: ['user_1', 'user_2'],
        collaborators: {
          'user_1': {'name': 'Alice', 'role': 'owner'},
          'user_2': {'name': 'Bob', 'role': 'editor'},
        },
        recipeIds: ['recipe_101'],
        biteIds: ['bite_202'],
        items: [recipeItem, biteItem],
      );

      expect(collection.itemCount, 2);
      expect(collection.recipeCount, 1);
      expect(collection.biteCount, 1);
      expect(collection.isOwner('user_1'), true);
      expect(collection.isOwner('user_2'), false);
      expect(collection.isCollaborator('user_2'), true);
      expect(collection.isCollaborator('user_3'), false);

      final map = collection.toMap();
      expect(map['title'], 'Weekend Brunch Ideas');
      expect(map['isCollaborative'], true);
      expect((map['items'] as List).length, 2);

      final fromMap = SleraCollection.fromMap('col_1', map);
      expect(fromMap.title, 'Weekend Brunch Ideas');
      expect(fromMap.isCollaborative, true);
      expect(fromMap.items.length, 2);
      expect(fromMap.items[0].title, 'Avocado Toast');
      expect(fromMap.items[1].title, 'Sourdough scoring video');
    });

    test('falls back to recipeIds and biteIds lengths when items is empty', () {
      const legacy = SleraCollection(
        id: 'col_legacy',
        userId: 'user_1',
        ownerName: 'Alice',
        title: 'Legacy Collection',
        recipeIds: ['r1', 'r2', 'r3'],
        biteIds: ['b1', 'b2'],
        items: [],
      );

      expect(legacy.itemCount, 5);
      expect(legacy.recipeCount, 3);
      expect(legacy.biteCount, 2);
    });
  });
}
