import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;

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
        ratingAverage: 4.5,
        ratingCount: 8,
      );

      final map = recipe.toMap();

      expect(map.containsKey('likesCount'), isFalse);
      expect(map.containsKey('commentsCount'), isFalse);
      expect(map.containsKey('savesCount'), isFalse);
      expect(map.containsKey('plansCount'), isFalse);
      expect(map.containsKey('ratingAverage'), isFalse);
      expect(map.containsKey('ratingCount'), isFalse);
      expect(map['visibility'], 'public');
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
        'ratingAverage': 4.5,
        'ratingCount': 8,
      };

      final model = RecipeModel.fromMap('1', map);

      expect(model.likesCount, 10);
      expect(model.commentsCount, 5);
      expect(model.savesCount, 3);
      expect(model.plansCount, 2);
      expect(model.ratingAverage, 4.5);
      expect(model.ratingCount, 8);
      expect(model.visibility, 'public');
    });

    test('fromMap ignores legacy inline per-user social maps', () {
      final model = RecipeModel.fromMap('1', {
        'title': 'Test Recipe',
        'description': 'Test Description',
        'ingredients': [],
        'steps': [],
        'authorId': 'user1',
        'createdAt': DateTime.now(),
        'servings': 1,
        'sourceType': 'manual',
        'originalLanguage': 'en',
        'likes': {'viewer': true},
        'saves': {'viewer': true},
        'plans': {'viewer': true},
      }, currentUserId: 'viewer');

      expect(model.isLikedByMe, isFalse);
      expect(model.isSavedByMe, isFalse);
      expect(model.isPlanned, isFalse);
    });

    test('imported recipes default to private visibility', () {
      final model = RecipeModel.fromMap('1', {
        'title': 'Imported Recipe',
        'description': '',
        'ingredients': [],
        'steps': [],
        'authorId': 'user1',
        'createdAt': DateTime.now(),
        'servings': 1,
        'sourceType': 'imported',
        'originalLanguage': 'en',
      });

      expect(model.visibility, 'private');
      expect(model.toMap()['visibility'], 'private');
    });

    test('toMap preserves ingredientId from domain ingredients', () {
      final recipe = RecipeModel(
        id: '1',
        title: 'Test Recipe',
        description: 'Test Description',
        ingredients: const [
          Ingredient(
            id: 'row-1',
            name: 'Chicken breast',
            displayName: '200 g Chicken breast',
            quantity: 200,
            unit: 'g',
            ingredientId: 'chicken_breast',
          ),
        ],
        steps: const [],
        authorId: 'user1',
        createdAt: DateTime.now(),
        servings: 1,
        sourceType: 'imported',
        originalLanguage: 'en',
      );

      final ingredients = recipe.toMap()['ingredients'] as List;
      expect(ingredients.single['ingredientId'], 'chicken_breast');
    });

    test('round-trips step media separately from headline images', () {
      final recipe = RecipeModel(
        id: '1',
        title: 'Step Media Recipe',
        description: '',
        ingredients: const [],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Toast the spices.',
            imageUrls: ['https://example.com/step-1.jpg'],
            videoUrls: ['https://example.com/step-1.mp4'],
            videoTimestamp: 45,
          ),
        ],
        authorId: 'user1',
        createdAt: DateTime.now(),
        servings: 1,
        sourceType: 'imported',
        originalLanguage: 'en',
        mainImageUrl: 'https://example.com/main.jpg',
        imageUrls: ['https://example.com/gallery.jpg'],
      );

      final map = recipe.toMap();
      final steps = map['steps'] as List;
      expect(steps.single['imageUrls'], ['https://example.com/step-1.jpg']);
      expect(steps.single['videoUrls'], ['https://example.com/step-1.mp4']);
      expect(steps.single['videoTimestamp'], 45);
      expect(map['mainImageUrl'], 'https://example.com/main.jpg');
      expect(map['imageUrls'], ['https://example.com/gallery.jpg']);

      final restored = RecipeModel.fromMap('1', map);
      expect(restored.steps.single.imageUrls, [
        'https://example.com/step-1.jpg',
      ]);
      expect(restored.steps.single.videoUrls, [
        'https://example.com/step-1.mp4',
      ]);
      expect(restored.steps.single.videoTimestamp, 45);
      expect(restored.mainImageUrl, 'https://example.com/main.jpg');
      expect(restored.imageUrls, ['https://example.com/gallery.jpg']);
    });

    test('round-trips public variation metadata', () {
      final recipe = RecipeModel.fromMap('variation_1', {
        'title': 'Halal Test Recipe',
        'description': '',
        'ingredients': [],
        'steps': [],
        'authorId': 'slera_ai',
        'createdAt': DateTime.now(),
        'servings': 1,
        'sourceType': 'variation',
        'originalLanguage': 'en',
        'visibility': 'public',
        'parentRecipeId': 'parent_1',
        'variationKind': 'template',
        'goalKey': 'halal',
        'generatedGoalSummary': 'Halal',
        'relationshipGrade': 'template_variation',
        'relationshipReason': 'Preserves the dish while removing conflicts.',
        'inspiredByRecipeId': 'parent_1',
        'inspiredByVariationRequest': null,
      });

      expect(recipe.sourceType, 'variation');
      expect(recipe.authorId, 'slera_ai');
      expect(recipe.parentRecipeId, 'parent_1');
      expect(recipe.variationKind, 'template');
      expect(recipe.goalKey, 'halal');
      expect(recipe.generatedGoalSummary, 'Halal');
      expect(recipe.relationshipGrade, 'template_variation');
      expect(
        recipe.relationshipReason,
        'Preserves the dish while removing conflicts.',
      );

      final map = recipe.toMap();
      expect(map['sourceType'], 'variation');
      expect(map['parentRecipeId'], 'parent_1');
      expect(map['variationKind'], 'template');
      expect(map['goalKey'], 'halal');
      expect(map['generatedGoalSummary'], 'Halal');
      expect(map['relationshipGrade'], 'template_variation');
      expect(
        map['relationshipReason'],
        'Preserves the dish while removing conflicts.',
      );
      expect(map['inspiredByRecipeId'], 'parent_1');
      expect(map['inspiredByVariationRequest'], isNull);
    });

    test('round-trips inspired recipe relationship metadata', () {
      final recipe = RecipeModel.fromMap('inspired_1', {
        'title': 'Lentil Curry Inspired by Fried Chicken',
        'description': '',
        'ingredients': [],
        'steps': [],
        'authorId': 'slera_ai',
        'createdAt': DateTime.now(),
        'servings': 1,
        'sourceType': 'manual',
        'originalLanguage': 'en',
        'visibility': 'public',
        'generatedGoalSummary': 'Turn it into a vegan lentil curry',
        'relationshipGrade': 'new_recipe_candidate',
        'relationshipReason': 'Changes the core dish identity.',
        'inspiredByRecipeId': 'parent_1',
        'inspiredByVariationRequest': 'Turn it into a vegan lentil curry',
      });

      expect(recipe.sourceType, 'manual');
      expect(recipe.relationshipGrade, 'new_recipe_candidate');
      expect(recipe.relationshipReason, 'Changes the core dish identity.');
      expect(recipe.inspiredByRecipeId, 'parent_1');
      expect(
        recipe.inspiredByVariationRequest,
        'Turn it into a vegan lentil curry',
      );

      final map = recipe.toMap();
      expect(map['sourceType'], 'manual');
      expect(map['relationshipGrade'], 'new_recipe_candidate');
      expect(map['relationshipReason'], 'Changes the core dish identity.');
      expect(map['inspiredByRecipeId'], 'parent_1');
      expect(
        map['inspiredByVariationRequest'],
        'Turn it into a vegan lentil curry',
      );
    });

    test('round-trips step video clip start and end timestamps', () {
      final recipe = RecipeModel.fromMap('video_1', {
        'title': 'Clipped Video Recipe',
        'description': '',
        'ingredients': [],
        'steps': [
          {
            'index': 0,
            'instruction': 'Chop garlic',
            'timers': <int>[],
            'imageUrls': <String>[],
            'videoUrls': <String>[],
            'videoTimestamp': 0,
            'videoEndTimestamp': 14,
          },
          {
            'index': 1,
            'instruction': 'Saute garlic',
            'timers': <int>[],
            'imageUrls': <String>[],
            'videoUrls': ['https://example.com/step2.mp4'],
            'videoTimestamp': 20,
            'videoEndTimestamp': 15, // Invalid: <= start
          },
        ],
        'authorId': 'user1',
        'createdAt': DateTime(2026, 1, 1),
        'servings': 2,
        'sourceType': 'imported',
        'originalLanguage': 'en',
        'videoUrl': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      });

      expect(recipe.steps[0].videoTimestamp, 0);
      expect(recipe.steps[0].videoEndTimestamp, 14);
      expect(recipe.steps[1].videoTimestamp, 20);
      expect(recipe.steps[1].videoEndTimestamp, isNull);

      final roundTripped = recipe.toMap()['steps'] as List<dynamic>;
      expect(roundTripped[0]['videoTimestamp'], 0);
      expect(roundTripped[0]['videoEndTimestamp'], 14);
      expect(roundTripped[1]['videoEndTimestamp'], isNull);
    });

    test('round-trips nutrition map with basis, source, and confidence', () {
      final recipe = RecipeModel.fromMap('nutr_1', {
        'title': 'Grilled Chicken Salad',
        'description': 'High protein salad',
        'ingredients': [],
        'steps': [],
        'authorId': 'user1',
        'createdAt': DateTime(2026, 6, 1),
        'servings': 2,
        'sourceType': 'manual',
        'originalLanguage': 'en',
        'nutrition': {
          'calories': 390,
          'protein': 38.0,
          'carbohydrates': 14.0,
          'fat': 19.0,
          'fiber': 5.0,
          'sodium': 410.0,
          'basis': 'per_serving',
          'source': 'manual',
          'confidence': 'high',
        },
      });

      expect(recipe.nutrition, isNotNull);
      expect(recipe.nutrition!.calories, 390.0);
      expect(recipe.nutrition!.protein, 38.0);
      expect(recipe.nutrition!.basis, 'per_serving');
      expect(recipe.nutrition!.source, 'manual');
      expect(recipe.nutrition!.confidence, 'high');

      final map = recipe.toMap();
      final nutritionMap = map['nutrition'] as Map<String, dynamic>;
      expect(nutritionMap['calories'], 390.0);
      expect(nutritionMap['basis'], 'per_serving');
      expect(nutritionMap['source'], 'manual');
      expect(nutritionMap['confidence'], 'high');
    });
  });
}
