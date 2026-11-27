import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:slera/services/ai/web_recipe_extractor.dart';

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
                "author": {"name": "Slera Test Kitchen"},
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
      expect(extraction.author, 'Slera Test Kitchen');
      expect(
        extraction.metaImages,
        contains('https://example.com/images/nasi.jpg'),
      );
    });

    test('preserves JSON-LD HowToStep image evidence', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/lamb-stew',
        '''
        <script type="application/ld+json">
          {
            "@context": "https://schema.org",
            "@type": "Recipe",
            "name": "Lamb Stew",
            "recipeIngredient": ["500 g lamb"],
            "recipeInstructions": [
              {
                "@type": "HowToStep",
                "text": "Brown the lamb.",
                "image": {
                  "url": "https://cdn.example.com/lamb-step-1600.jpg"
                }
              }
            ]
          }
        </script>
        ''',
      );

      final instructions =
          extraction!.recipeJson!['recipeInstructions'] as List;
      expect(instructions.single, isA<Map>());
      expect(
        (instructions.single as Map)['image'],
        'https://cdn.example.com/lamb-step-1600.jpg',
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

    test('prefers the highest resolution image candidate from srcset', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/soto',
        '''
        <article>
          <h1>Soto</h1>
          <h2>Ingredients</h2>
          <p>Chicken</p>
          <h2>Directions</h2>
          <p>Simmer the broth.</p>
          <img
            src="/images/soto-320.jpg"
            srcset="/images/soto-320.jpg 320w, /images/soto-1200.jpg 1200w"
            alt="Soto step">
        </article>
        ''',
      );

      expect(extraction!.pageImages, isNotEmpty);
      expect(
        extraction.pageImages!.first['src'],
        'https://example.com/images/soto-1200.jpg',
      );
    });

    test('prefers full-size data image over thumbnail src', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/lamb',
        '''
        <article>
          <h1>Lamb Curry</h1>
          <h2>Ingredients</h2>
          <p>Lamb shoulder</p>
          <h2>Directions</h2>
          <p>Brown the lamb.</p>
          <img
            src="/uploads/lamb-150x150.jpg"
            data-large-file="/uploads/lamb-1600x1200.jpg"
            alt="Browned lamb">
        </article>
        ''',
      );

      expect(extraction!.pageImages, isNotEmpty);
      expect(
        extraction.pageImages!.first['src'],
        'https://example.com/uploads/lamb-1600x1200.jpg',
      );
    });

    test('extracts high resolution picture source candidates', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://example.com/recipes/rendang',
        '''
        <article>
          <h1>Rendang</h1>
          <h2>Ingredients</h2>
          <p>Beef</p>
          <h2>Directions</h2>
          <p>Simmer.</p>
          <picture>
            <source
              srcset="/images/rendang-480.webp 480w, /images/rendang-1800.webp 1800w">
            <img src="/images/rendang-thumb.jpg" alt="Rendang step">
          </picture>
        </article>
        ''',
      );

      expect(extraction!.pageImages, isNotEmpty);
      expect(
        extraction.pageImages!.first['src'],
        'https://example.com/images/rendang-1800.webp',
      );
    });

    test('extracts Cookpad recipe page structure with Indonesian headings', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://cookpad.com/id/resep/26450885',
        '''
        <html>
          <head>
            <meta property="og:title" content="Resep Rendang Daging Praktis oleh Mba Wen">
            <meta property="og:image" content="https://img-global.cpcdn.com/recipes/e272af9acc01cc67/1200x630cq80/photo.jpg">
          </head>
          <body>
            <article id="recipe">
              <h1>Rendang Daging Praktis</h1>
              <div class="ingredients-list">
                <section id="ingredients">
                  <h2>Bahan-bahan</h2>
                  <div class="ingredient-list">
                    <ul>
                      <li><bdi>500 gr</bdi> <span>daging rendang</span></li>
                      <li><bdi>1 bungkus</bdi> <span>Sajiku Bumbu Rendang</span></li>
                      <li><bdi>500 gr</bdi> <span>santan encer</span></li>
                      <li><bdi>200 gr</bdi> <span>santan kental</span></li>
                    </ul>
                  </div>
                </section>
              </div>
              <section id="steps">
                <h2>Cara Membuat</h2>
                <ol>
                  <li class="step">
                    <p>Siapkan bahan. Potong daging dengan ketebalan 1 cm.</p>
                  </li>
                  <li class="step">
                    <p>Tambahkan santan encer. Lalu masak dengan api sedang selama 20 menit.</p>
                  </li>
                </ol>
              </section>
            </article>
          </body>
        </html>
        ''',
      );

      expect(extraction, isNotNull);
      expect(extraction!.hasRecipeEvidence, isTrue);
      expect(extraction.title, contains('Rendang Daging Praktis'));
      expect(extraction.pageText, contains('500 gr'));
      expect(extraction.pageText, contains('Sajiku Bumbu Rendang'));
      expect(extraction.pageText, contains('Potong daging'));
      expect(
        extraction.metaImages,
        contains('https://img-global.cpcdn.com/recipes/e272af9acc01cc67/1200x630cq80/photo.jpg'),
      );
    });
  });

  group('Multi-platform video URL detection & social extractors', () {
    test('recognizes video platforms and shortlinks across Instagram, TikTok, Facebook, X, Reddit, Pinterest, Vimeo', () {
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://www.instagram.com/reel/C9xYz123/'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://vt.tiktok.com/ZS12345/'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://www.facebook.com/share/r/12345/'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://fb.watch/abc123/'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://x.com/chef/status/1899999999'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://www.reddit.com/r/GifRecipes/comments/1abcde/crispy_tofu/'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://redd.it/1abcde'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://pin.it/3xyz987'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://vimeo.com/123456789'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://www.xiaohongshu.com/explore/66abc123'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://cookpad.com/id/resep/12345'),
        isFalse,
      );
    });

    test('extractFromHtml detects embedded YouTube iframe on regular recipe blogs', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.extractFromHtml(
        'https://foodblog.example/ramen-video',
        '''
        <html>
          <head><title>Homemade Ramen</title></head>
          <body>
            <article>
              <p>Watch how I make rich ramen broth below!</p>
              <iframe src="https://www.youtube.com/embed/dQw4w9WgXcQ?rel=0"></iframe>
            </article>
          </body>
        </html>
        ''',
      );
      expect(extraction, isNotNull);
      expect(
        extraction!.embeddedYouTubeUrl,
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(extraction.hasMultimodalMedia, isTrue);
      expect(
        extraction.toPromptEvidence(),
        contains('EMBEDDED VIDEO URL: https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      );
    });

    test('skips direct blog HTTP GET on Web to avoid CORS console errors', () async {
      final dio = Dio();
      var getCalled = false;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            getCalled = true;
            handler.reject(
              DioException(requestOptions: options),
            );
          },
        ),
      );
      final extractor = WebRecipeExtractor(dio, isWebOverride: true);

      final blogResult = await extractor.extract(
        'https://www.allrecipes.com/recipe/10813/best-chocolate-chip-cookies/',
      );
      expect(blogResult, isNull);
      expect(getCalled, isFalse);

      final ytResult = await extractor.extract(
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(ytResult?.videoPlatform, 'youtube');
      expect(getCalled, isFalse);
    });
  });
}

