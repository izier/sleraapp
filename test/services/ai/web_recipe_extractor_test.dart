import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:bumbu/services/ai/web_recipe_extractor.dart';

void main() {
  group('WebRecipeExtraction', () {
    test('hasRecipeEvidence does not treat bare video URLs as recipes', () {
      const extraction = WebRecipeExtraction(
        sourceUrl: 'https://youtube.com/watch?v=123',
        videoPlatform: 'youtube',
      );
      expect(extraction.hasRecipeEvidence, isFalse);
    });

    test(
      'hasRecipeEvidence returns true for combined keywords (Indonesian)',
      () {
        const extraction = WebRecipeExtraction(
          sourceUrl: 'https://cookpad.com/id/resep/123',
          pageText:
              'Bahan-bahan: Ayam, Serundeng. Langkah pembuatan: Goreng ayam.',
        );
        expect(extraction.hasRecipeEvidence, isTrue);
      },
    );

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

  group('WebRecipeExtractor.extractFromHtml', () {
    test('extracts schema.org JSON-LD recipe and resolves images', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/nasi-goreng',
        '''
        <html>
          <head>
            <meta property="og:title" content="Nasi Goreng">
            <meta property="og:image" content="/images/nasi.jpg">
            <script type="application/ld+json">
              {
                "@context": "https://schema.org",
                "@type": "Recipe",
                "name": "Nasi Goreng",
                "author": {"name": "Bumbu Test Kitchen"},
                "recipeIngredient": ["2 cups rice", "1 egg"],
                "recipeInstructions": [
                  {"@type": "HowToStep", "text": "Fry the egg."},
                  {"@type": "HowToStep", "text": "Add rice and season."}
                ]
              }
            </script>
          </head>
          <body><article>Ingredients and instructions are below.</article></body>
        </html>
        ''',
      );

      expect(extraction, isNotNull);
      expect(extraction!.hasRecipeEvidence, isTrue);
      expect(extraction.title, 'Nasi Goreng');
      expect(extraction.author, 'Bumbu Test Kitchen');
      expect(
        extraction.metaImages,
        contains('https://example.com/images/nasi.jpg'),
      );
    });

    test('extracts recipe data from microdata markup', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/soup',
        '''
        <div itemscope itemtype="https://schema.org/Recipe">
          <h1 itemprop="name">Tomato Soup</h1>
          <span itemprop="author">Ada</span>
          <li itemprop="recipeIngredient">500 g tomato</li>
          <li itemprop="recipeIngredient">1 tsp salt</li>
          <li itemprop="recipeInstructions">Blend tomatoes.</li>
          <li itemprop="recipeInstructions">Simmer for 20 minutes.</li>
        </div>
        ''',
      );

      final recipeJson = extraction!.recipeJson!;
      expect(extraction.hasRecipeEvidence, isTrue);
      expect(recipeJson['name'], 'Tomato Soup');
      expect(recipeJson['recipeIngredient'], contains('500 g tomato'));
      expect(recipeJson['recipeInstructions'], contains('Blend tomatoes.'));
    });

    test('falls back to ingredient and direction headings', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://food.example/blog/chicken',
        '''
        <article>
          <h1>Crispy Chicken</h1>
          <h2>Ingredients</h2>
          <ul>
            <li>1 chicken thigh</li>
            <li>2 cloves garlic</li>
          </ul>
          <h2>Directions</h2>
          <ol>
            <li>Season the chicken.</li>
            <li>Pan fry until cooked.</li>
          </ol>
        </article>
        ''',
      );

      expect(extraction!.hasRecipeEvidence, isTrue);
      expect(
        extraction.recipeJson!['recipeIngredient'],
        contains('1 chicken thigh'),
      );
      expect(
        extraction.recipeJson!['recipeInstructions'],
        contains('Season the chicken.'),
      );
    });
  });
}
