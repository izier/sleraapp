import 'package:slera/features/nutrition/domain/entities/nutrition_info.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe/domain/services/recipe_editor_preservation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('recipe editor preservation', () {
    test('uses main image plus secondary images for the editor gallery', () {
      final recipe = _recipe(
        mainImageUrl: 'https://cdn.example.com/main.jpg',
        imageUrls: const [
          'https://cdn.example.com/main.jpg',
          'https://cdn.example.com/step.jpg',
        ],
      );

      expect(recipeEditorImageUrlsFor(recipe), [
        'https://cdn.example.com/main.jpg',
        'https://cdn.example.com/step.jpg',
      ]);
    });

    test(
      'edited snapshot preserves metadata and stores first image as main',
      () {
        final existing = _recipe(
          mainImageUrl: 'https://cdn.example.com/main.jpg',
          imageUrls: const ['https://cdn.example.com/secondary.jpg'],
        );

        final edited = buildRecipeEditorSnapshot(
          existing: existing,
          id: existing.id,
          authorId: 'ignored-author',
          title: ' Edited title ',
          description: ' Edited description ',
          notes: '',
          portionSize: '',
          videoUrl: ' https://video.example.com/watch ',
          ingredients: existing.ingredients,
          steps: existing.steps,
          servings: 6,
          editorImageUrls: const [
            'https://cdn.example.com/new-main.jpg',
            'https://cdn.example.com/secondary.jpg',
          ],
          tags: const ['dinner'],
          languageCode: 'id',
        );

        expect(edited.authorId, existing.authorId);
        expect(edited.sourceType, existing.sourceType);
        expect(edited.sourceUrl, existing.sourceUrl);
        expect(edited.sourceAuthor, existing.sourceAuthor);
        expect(edited.originalLanguage, existing.originalLanguage);
        expect(edited.visibility, existing.visibility);
        expect(edited.thumbnailUrl, existing.thumbnailUrl);
        expect(edited.hardware, existing.hardware);
        expect(edited.originRegion, existing.originRegion);
        expect(edited.translations, existing.translations);
        expect(edited.variations, existing.variations);
        expect(edited.parentRecipeId, existing.parentRecipeId);
        expect(edited.relationshipGrade, existing.relationshipGrade);
        expect(edited.relationshipReason, existing.relationshipReason);
        expect(edited.inspiredByRecipeId, existing.inspiredByRecipeId);
        expect(edited.mainImageUrl, 'https://cdn.example.com/new-main.jpg');
        expect(edited.imageUrls, ['https://cdn.example.com/secondary.jpg']);
        expect(edited.notes, isNull);
        expect(edited.portionSize, isNull);
        expect(edited.videoUrl, 'https://video.example.com/watch');
        expect(edited.title, 'Edited title');
        expect(edited.servings, 6);
        expect(edited.steps.single.videoEndTimestamp, 95);
      },
    );

    test(
      'applies explicit visibility override while defaulting to existing visibility',
      () {
        final existing = _recipe();

        final withExplicit = buildRecipeEditorSnapshot(
          existing: existing,
          id: existing.id,
          authorId: existing.authorId,
          title: existing.title,
          description: existing.description,
          notes: '',
          portionSize: '',
          videoUrl: '',
          ingredients: existing.ingredients,
          steps: existing.steps,
          servings: existing.servings,
          editorImageUrls: const [],
          tags: const [],
          languageCode: 'en',
          visibility: 'private',
        );
        expect(withExplicit.visibility, 'private');

        final draftNew = buildRecipeEditorSnapshot(
          existing: null,
          id: '',
          authorId: 'user-1',
          title: 'Draft Recipe',
          description: 'Desc',
          notes: '',
          portionSize: '',
          videoUrl: '',
          ingredients: existing.ingredients,
          steps: existing.steps,
          servings: 2,
          editorImageUrls: const [],
          tags: const [],
          languageCode: 'en',
          visibility: 'draft',
        );
        expect(draftNew.visibility, 'draft');
      },
    );

    test(
      'resolves, preserves, and clears editor nutrition cleanly',
      () {
        const existingNutrition = NutritionInfo(
          calories: 420,
          protein: 30,
          carbohydrates: 35,
          fat: 16,
          fiber: 5,
          sodium: 480,
          nutriScore: 'a',
          basis: 'per_serving',
          source: 'ai_estimate',
          confidence: 'medium',
        );

        final updated = resolveRecipeEditorNutrition(
          existing: existingNutrition,
          caloriesText: '450',
          proteinText: '32',
          carbohydratesText: '35',
          fatText: '16',
          fiberText: '6',
          portionSize: '1 bowl',
        );
        expect(updated.clearNutrition, isFalse);
        expect(updated.nutrition, isNotNull);
        expect(updated.nutrition!.calories, 450);
        expect(updated.nutrition!.protein, 32);
        expect(updated.nutrition!.fiber, 6);
        expect(updated.nutrition!.sodium, 480);
        expect(updated.nutrition!.nutriScore, 'a');
        expect(updated.nutrition!.source, 'manual');

        final cleared = resolveRecipeEditorNutrition(
          existing: existingNutrition,
          caloriesText: '',
          proteinText: '',
          carbohydratesText: '',
          fatText: '',
          fiberText: '',
        );
        expect(cleared.clearNutrition, isTrue);
        expect(cleared.nutrition, isNull);

        final existingRecipe = _recipe();
        final snapshotWithNutrition = buildRecipeEditorSnapshot(
          existing: existingRecipe,
          id: existingRecipe.id,
          authorId: existingRecipe.authorId,
          title: existingRecipe.title,
          description: existingRecipe.description,
          notes: '',
          portionSize: '',
          videoUrl: '',
          ingredients: existingRecipe.ingredients,
          steps: existingRecipe.steps,
          servings: existingRecipe.servings,
          editorImageUrls: const [],
          tags: const [],
          languageCode: 'en',
          nutrition: updated.nutrition,
        );
        expect(snapshotWithNutrition.nutrition, updated.nutrition);

        final snapshotCleared = buildRecipeEditorSnapshot(
          existing: snapshotWithNutrition,
          id: existingRecipe.id,
          authorId: existingRecipe.authorId,
          title: existingRecipe.title,
          description: existingRecipe.description,
          notes: '',
          portionSize: '',
          videoUrl: '',
          ingredients: existingRecipe.ingredients,
          steps: existingRecipe.steps,
          servings: existingRecipe.servings,
          editorImageUrls: const [],
          tags: const [],
          languageCode: 'en',
          clearNutrition: true,
        );
        expect(snapshotCleared.nutrition, isNull);
      },
    );
  });
}

Recipe _recipe({String? mainImageUrl, List<String> imageUrls = const []}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Original title',
    description: 'Original description',
    ingredients: const [
      Ingredient(
        id: 'ing-1',
        name: 'Soy sauce',
        displayName: '250 ml Soy sauce',
        quantity: 250,
        unit: 'ml',
        ingredientId: 'soy_sauce',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Stir.',
        imageUrls: ['https://cdn.example.com/step-image.jpg'],
        videoUrls: ['https://video.example.com/step'],
        videoTimestamp: 42,
        videoEndTimestamp: 95,
      ),
    ],
    authorId: 'original-author',
    createdAt: DateTime(2026, 6, 1),
    servings: 4,
    sourceType: 'variation',
    sourceUrl: 'https://source.example.com/recipe',
    sourceAuthor: 'Source Author',
    originalLanguage: 'en',
    tags: const ['original'],
    imageUrls: imageUrls,
    mainImageUrl: mainImageUrl,
    thumbnailUrl: 'https://cdn.example.com/thumb.jpg',
    hardware: const ['Wok'],
    originRegion: 'Indonesia',
    translations: const {
      'id': {'title': 'Judul'},
    },
    variations: {
      'halal': Recipe(
        id: 'variation-1',
        title: 'Halal variation',
        description: '',
        ingredients: [],
        steps: [],
        authorId: 'slera_ai',
        createdAt: DateTime(2026, 6, 1),
        servings: 4,
        sourceType: 'variation',
        originalLanguage: 'en',
      ),
    },
    visibility: 'public',
    parentRecipeId: 'parent-1',
    variationKind: 'custom',
    goalKey: 'budget',
    generatedGoalSummary: 'Budget',
    relationshipGrade: 'custom_variation',
    relationshipReason: 'Preserves the dish.',
    inspiredByRecipeId: 'inspired-1',
    inspiredByVariationRequest: 'Make it cheaper.',
  );
}
