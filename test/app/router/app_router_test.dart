import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/app/router/app_router.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';

void main() {
  group('route extra helpers', () {
    test('recipeRouteExtra only accepts Recipe extras', () {
      final recipe = _recipe('recipe-1');

      expect(recipeRouteExtra(recipe), same(recipe));
      expect(recipeRouteExtra(null), isNull);
      expect(recipeRouteExtra({'id': 'recipe-1'}), isNull);
    });

    test('mapRouteExtra safely normalizes dynamic map extras', () {
      expect(mapRouteExtra(null), isEmpty);
      expect(mapRouteExtra('bad'), isEmpty);
      expect(
        mapRouteExtra({'roomId': 42, 'targetMessageId': 'm1'}),
        containsPair('roomId', 42),
      );
      expect(
        mapRouteExtra({1: 'one', null: 'skip'}),
        equals({'1': 'one'}),
      );
    });
  });
}

Recipe _recipe(String id) {
  return Recipe(
    id: id,
    title: 'Test recipe',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}
