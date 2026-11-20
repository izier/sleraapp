import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/presentation/providers/recipe_translation_provider.dart';
import 'package:slera/services/ai/recipe_translation_service.dart';

void main() {
  group('formatRecipeTranslationError', () {
    test('maps upstream AI Studio billing and quota errors clearly', () {
      const billingError =
          'Your prepayment credits are depleted. Please go to AI Studio to add more.';
      const quotaError = 'ClientException: 429 RESOURCE_EXHAUSTED quota exceeded';

      expect(
        formatRecipeTranslationError(Exception(billingError)),
        'AI translation service is temporarily unavailable. Please try again later.',
      );
      expect(
        formatRecipeTranslationError(Exception(quotaError)),
        'AI translation service is temporarily unavailable. Please try again later.',
      );
    });

    test('preserves unrelated translation error details', () {
      const error = 'FormatException: Unexpected character';
      expect(formatRecipeTranslationError(error), error);
    });
  });

  group('RecipeTranslationService', () {
    test('normalizes locale codes for GoogleTranslator', () {
      expect(RecipeTranslationService.normalizeLanguageCode('id_ID'), 'id');
      expect(RecipeTranslationService.normalizeLanguageCode('in'), 'id');
      expect(RecipeTranslationService.normalizeLanguageCode('en-US'), 'en');
      expect(RecipeTranslationService.normalizeLanguageCode(''), 'en');
    });

    test('translates text fields while preserving quantities, units, timers, and media', () async {
      final service = RecipeTranslationService(
        translateText: (text, {required String to}) async {
          return text
              .replaceAll('Fried Egg', 'Telur Goreng ($to)')
              .replaceAll('Crispy breakfast egg', 'Telur sarapan renyah')
              .replaceAll('egg', 'telur')
              .replaceAll('Egg', 'Telur')
              .replaceAll('Large brown', 'Cokelat besar')
              .replaceAll('Heat pan and fry.', 'Panaskan wajan dan goreng.')
              .replaceAll('Serve hot', 'Sajikan hangat')
              .replaceAll('breakfast', 'sarapan');
        },
      );

      final recipe = Recipe(
        id: 'recipe-tr-1',
        title: 'Fried Egg',
        description: 'Crispy breakfast egg',
        notes: 'Serve hot',
        ingredients: const [
          Ingredient(
            id: 'ing-1',
            name: 'egg',
            displayName: 'Egg',
            quantity: 2,
            unit: 'pcs',
            note: 'Large brown',
            ingredientId: 'egg-id',
          ),
        ],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Heat pan and fry.',
            timers: [180],
            imageUrls: ['https://cdn.example.com/step1.jpg'],
            videoUrls: ['https://youtube.com/shorts/demo123'],
            videoTimestamp: 12,
            videoEndTimestamp: 45,
          ),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 2,
        sourceType: 'youtube',
        videoUrl: 'https://youtube.com/shorts/demo123',
        tags: const ['breakfast'],
        originalLanguage: 'en',
        visibility: 'public',
      );

      final translated = await service.translateRecipe(recipe, 'id_ID');

      expect(translated.title, 'Telur Goreng (id)');
      expect(translated.description, 'Telur sarapan renyah');
      expect(translated.notes, 'Sajikan hangat');
      expect(translated.originalLanguage, 'en');
      expect(translated.ingredients.first.displayName, 'Telur');
      expect(translated.ingredients.first.quantity, 2);
      expect(translated.ingredients.first.unit, 'pcs');
      expect(translated.ingredients.first.note, 'Cokelat besar');
      expect(translated.steps.first.instruction, 'Panaskan wajan dan goreng.');
      expect(translated.steps.first.timers, [180]);
      expect(translated.steps.first.imageUrls, ['https://cdn.example.com/step1.jpg']);
      expect(translated.steps.first.videoUrls, ['https://youtube.com/shorts/demo123']);
      expect(translated.steps.first.videoTimestamp, 12);
      expect(translated.steps.first.videoEndTimestamp, 45);
      expect(translated.tags, ['sarapan']);
    });
  });
}

