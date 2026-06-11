import 'package:bumbu/features/recipe/data/services/public_recipe_discovery_helpers.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('appendUniqueRecipesById', () {
    test('appends only unseen recipe ids', () {
      final current = [
        _recipe(id: 'recipe-1', title: 'First'),
        _recipe(id: 'recipe-2', title: 'Second'),
      ];
      final incoming = [
        _recipe(id: 'recipe-2', title: 'Second from fallback'),
        _recipe(id: 'recipe-3', title: 'Third'),
      ];

      final result = appendUniqueRecipesById(
        current: current,
        incoming: incoming,
      );

      expect(result.map((recipe) => recipe.id), [
        'recipe-1',
        'recipe-2',
        'recipe-3',
      ]);
      expect(result[1].title, 'Second');
    });

    test('falls back to source url or title when a recipe id is missing', () {
      final result = appendUniqueRecipesById(
        current: [
          _recipe(
            id: '',
            title: 'Imported Soup',
            sourceUrl: 'https://example.com/soup',
          ),
        ],
        incoming: [
          _recipe(
            id: '',
            title: 'Imported Soup Copy',
            sourceUrl: 'https://example.com/soup',
          ),
          _recipe(id: '', title: 'Manual Draft'),
          _recipe(id: '', title: 'manual draft'),
        ],
      );

      expect(result, hasLength(2));
      expect(result.map((recipe) => recipe.title), [
        'Imported Soup',
        'Manual Draft',
      ]);
    });
  });
}

Recipe _recipe({required String id, required String title, String? sourceUrl}) {
  return Recipe(
    id: id,
    title: title,
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author',
    createdAt: DateTime(2026, 6, 6),
    servings: 1,
    sourceType: sourceUrl == null ? 'manual' : 'imported',
    sourceUrl: sourceUrl,
    originalLanguage: 'en',
  );
}
