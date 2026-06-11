import 'package:bumbu/features/recipe/domain/entities/ingredient.dart';
import 'package:bumbu/features/recipe/domain/entities/recipe.dart';
import 'package:bumbu/features/recipe/domain/entities/step.dart';
import 'package:bumbu/features/recipe/domain/services/recipe_editor_preservation.dart';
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
        authorId: 'bumbu_ai',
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
