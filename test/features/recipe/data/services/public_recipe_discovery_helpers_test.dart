import 'package:slera/features/recipe/data/services/public_recipe_discovery_helpers.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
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

  group('publicRecipeQueryPlan', () {
    test('uses deterministic page and fallback sizes', () {
      final broad = publicRecipeQueryPlan(query: '');
      expect(broad.pageSize, publicRecipeSearchPageSize);
      expect(broad.fallbackLimit, publicRecipeSearchPageSize);
      expect(broad.hasServerFilters, isFalse);

      final filtered = publicRecipeQueryPlan(query: 'nasi goreng');
      expect(filtered.tokens, containsAll(['nasi', 'goreng']));
      expect(filtered.fallbackLimit, publicRecipeSearchPageSize * 3);
      expect(filtered.hasServerFilters, isTrue);
      expect(filtered.usesTokenQuery, isTrue);
    });

    test('uses tag query only when text tokens are absent', () {
      final tagOnly = publicRecipeQueryPlan(
        query: '',
        selectedTags: ['Quick Meals', ''],
      );
      expect(tagOnly.tokens, isEmpty);
      expect(tagOnly.tagSlugs, ['quick-meals']);
      expect(tagOnly.usesTagQuery, isTrue);

      final queryAndTag = publicRecipeQueryPlan(
        query: 'ayam',
        selectedTags: ['Quick'],
      );
      expect(queryAndTag.usesTokenQuery, isTrue);
      expect(queryAndTag.usesTagQuery, isFalse);
    });

    test('recognizes fallback-worthy Firestore errors', () {
      expect(
        shouldFallbackPublicRecipeQueryCode('failed-precondition'),
        isTrue,
      );
      expect(shouldFallbackPublicRecipeQueryCode('unavailable'), isTrue);
      expect(shouldFallbackPublicRecipeQueryCode('permission-denied'), isFalse);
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
