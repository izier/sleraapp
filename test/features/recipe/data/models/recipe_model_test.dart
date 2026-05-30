import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/features/recipe/data/models/recipe_model.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';

void main() {
  group('RecipeModel', () {
    test('toMap should exclude social aggregate fields', () {
      final recipe = RecipeModel(
        id: '1',
        title: 'Test Recipe',
        description: 'Test Description',
        ingredients: const [],
        steps: const [],
        authorId: 'user1',
        createdAt: DateTime.now(),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        likesCount: 10,
        commentsCount: 5,
        savesCount: 3,
        plansCount: 2,
      );

      final map = recipe.toMap();

      expect(map.containsKey('likesCount'), isFalse);
      expect(map.containsKey('commentsCount'), isFalse);
      expect(map.containsKey('savesCount'), isFalse);
      expect(map.containsKey('plansCount'), isFalse);
    });

    test('fromMap should include social aggregate fields', () {
      final now = DateTime.now();
      final map = {
        'title': 'Test Recipe',
        'description': 'Test Description',
        'ingredients': [],
        'steps': [],
        'authorId': 'user1',
        'createdAt': now,
        'servings': 1,
        'sourceType': 'manual',
        'originalLanguage': 'en',
        'likesCount': 10,
        'commentsCount': 5,
        'savesCount': 3,
        'plansCount': 2,
      };

      final model = RecipeModel.fromMap('1', map);

      expect(model.likesCount, 10);
      expect(model.commentsCount, 5);
      expect(model.savesCount, 3);
      expect(model.plansCount, 2);
    });
  });
}
