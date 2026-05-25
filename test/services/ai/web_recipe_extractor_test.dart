import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/services/ai/web_recipe_extractor.dart';

void main() {
  group('WebRecipeExtraction', () {
    test('hasRecipeEvidence returns true for video platforms', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://youtube.com/watch?v=123',
        videoPlatform: 'youtube',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('hasRecipeEvidence returns true for combined keywords (Indonesian)', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://cookpad.com/id/resep/123',
        pageText: 'Bahan-bahan: Ayam, Serundeng. Langkah pembuatan: Goreng ayam.',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('hasRecipeEvidence returns true for combined keywords (English)', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://some-recipe.com/123',
        pageText: 'Ingredients: Salt. Directions: Mix.',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('hasRecipeEvidence returns true for Recipe + Ingredients', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://some-recipe.com/123',
        pageText: 'Recipe for cake. Ingredients: Flour.',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('hasRecipeEvidence returns false for only Ingredients', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://news.com/123',
        pageText: 'The ingredients for disaster are here.',
      );
      expect(extraction.hasRecipeEvidence, isFalse);
    });

    test('hasRecipeEvidence returns false for only Recipe keyword', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://news.com/123',
        pageText: 'This is my secret recipe for success.',
      );
      expect(extraction.hasRecipeEvidence, isFalse);
    });

    test('hasRecipeEvidence returns false when no keywords match', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://news.com/123',
        pageText: 'Today in news: nothing about cooking.',
      );
      expect(extraction.hasRecipeEvidence, isFalse);
    });

    test('toPromptEvidence includes transcript if present', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://youtube.com/watch?v=123',
        videoPlatform: 'youtube',
        transcript: 'Add salt and pepper.',
      );
      final evidence = extraction.toPromptEvidence();
      expect(evidence, contains('VIDEO TRANSCRIPT:'));
      expect(evidence, contains('Add salt and pepper.'));
    });
  });
}
