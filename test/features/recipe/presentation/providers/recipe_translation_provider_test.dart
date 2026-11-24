import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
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
    test('normalizes locale codes and maps supported ML Kit languages', () {
      expect(RecipeTranslationService.normalizeLanguageCode('id_ID'), 'id');
      expect(RecipeTranslationService.normalizeLanguageCode('in'), 'id');
      expect(RecipeTranslationService.normalizeLanguageCode('en-US'), 'en');
      expect(RecipeTranslationService.normalizeLanguageCode(''), 'en');
      expect(
        RecipeTranslationService.mlKitLanguageForCode('id_ID'),
        TranslateLanguage.indonesian,
      );
      expect(
        RecipeTranslationService.mlKitLanguageForCode('ja-JP'),
        TranslateLanguage.japanese,
      );
      expect(RecipeTranslationService.mlKitLanguageForCode('xx-UNKNOWN'), isNull);
    });

    test('uses primary ML Kit batch callback when available', () async {
      var mlKitCalls = 0;
      final service = RecipeTranslationService(
        mlKitTranslateBatch: (texts, {required String? from, required String to}) async {
          mlKitCalls++;
          return {for (final text in texts) text: '$text [$from->$to]'};
        },
      );

      final recipe = Recipe(
        id: 'recipe-mlkit-1',
        title: 'Nasi Uduk',
        description: 'Savory coconut rice',
        ingredients: const [
          Ingredient(
            id: 'ing-1',
            name: 'rice',
            displayName: 'Rice',
            quantity: 300,
            unit: 'g',
            ingredientId: 'rice',
          ),
        ],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Steam with coconut milk.'),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 2,
        sourceType: 'user',
        tags: const ['breakfast'],
        originalLanguage: 'id',
        visibility: 'public',
      );

      final translated = await service.translateRecipe(recipe, 'en_US');
      expect(mlKitCalls, 1);
      expect(translated.title, 'Nasi Uduk [id->en]');
      expect(translated.ingredients.first.quantity, 300);
      expect(translated.ingredients.first.unit, 'g');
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

    test('hides recipe translation when original language matches target locale', () {
      final indonesianRecipe = Recipe(
        id: 'rec_id_1',
        title: 'Nasi Goreng Kampung',
        description: 'Nasi goreng gurih dengan bawang merah dan cabai rawit.',
        ingredients: const [],
        steps: const [],
        authorId: 'u1',
        createdAt: DateTime(2026, 11, 20),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'id',
      );

      expect(
        RecipeTranslationService.shouldOfferRecipeTranslation(
          recipe: indonesianRecipe,
          targetLanguage: 'id',
        ),
        isFalse,
      );
      expect(
        RecipeTranslationService.shouldOfferRecipeTranslation(
          recipe: indonesianRecipe,
          targetLanguage: 'en',
        ),
        isTrue,
      );

      final undeclaredEnglish = Recipe(
        id: 'rec_en_und',
        title: 'Crispy Garlic Chicken',
        description: 'Golden fried chicken with garlic and herbs for dinner.',
        ingredients: const [],
        steps: const [],
        authorId: 'u1',
        createdAt: DateTime(2026, 11, 20),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: '',
      );
      expect(
        RecipeTranslationService.shouldOfferRecipeTranslation(
          recipe: undeclaredEnglish,
          targetLanguage: 'en',
        ),
        isFalse,
      );
      expect(
        RecipeTranslationService.shouldOfferRecipeTranslation(
          recipe: undeclaredEnglish,
          targetLanguage: 'id',
        ),
        isTrue,
      );
    });

    test('translateText translates and caches short social text on demand', () async {
      var calls = 0;
      final service = RecipeTranslationService(
        translateText: (text, {required String to}) async {
          calls++;
          return 'Terjemahan ($to): $text';
        },
      );

      final first = await service.translateText(
        'Delicious and super crispy!',
        targetLanguage: 'id',
      );
      final second = await service.translateText(
        'Delicious and super crispy!',
        targetLanguage: 'id',
      );

      expect(first, 'Terjemahan (id): Delicious and super crispy!');
      expect(second, first);
      expect(calls, 1);
    });
  });
}

