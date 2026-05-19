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

    test('hasRecipeEvidence returns true for new keywords (Indonesian)', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://cookpad.com/id/resep/123',
        pageText: 'Bahan-bahan: Ayam, Serundeng. Langkah pembuatan: Goreng ayam.',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('hasRecipeEvidence returns true for new keywords (English)', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://some-recipe.com/123',
        pageText: 'Directions: Bake at 200C.',
      );
      expect(extraction.hasRecipeEvidence, isTrue);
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
