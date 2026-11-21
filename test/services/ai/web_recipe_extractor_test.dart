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

    test('parses TikTok TikWM and hydration data with direct video URL', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseTikTokData(
        sourceUrl: 'https://www.tiktok.com/@chef_id/video/7400001',
        tikwmData: {
          'id': '7400001',
          'title': 'Ayam Goreng Mentega: 500 gr ayam, 3 sdm mentega, 2 siung bawang putih. Goreng ayam lalu tumis saus.',
          'play': '/video/media/play/7400001.mp4',
          'origin_cover': 'https://p16-sign.tiktokcdn.com/cover.jpg',
          'author': {'nickname': 'Chef Indonesia', 'unique_id': 'chef_id'},
        },
      );

      expect(extraction, isNotNull);
      expect(extraction!.videoPlatform, 'tiktok');
      expect(extraction.videoId, '7400001');
      expect(extraction.author, 'Chef Indonesia');
      expect(extraction.videoUrl, 'https://www.tikwm.com/video/media/play/7400001.mp4');
      expect(extraction.hasRecipeEvidence, isTrue);
      expect(extraction.toPromptEvidence(), contains('DIRECT VIDEO URL: https://www.tikwm.com/video/media/play/7400001.mp4'));
    });

    test('parses Instagram captioned embed HTML with full caption and video_url', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseInstagramEmbedHtml(
        'https://www.instagram.com/reel/C888XYZ/',
        '''
        <html>
          <body>
            <a class="CaptionUsername" href="/chef_slera/">chef_slera</a>
            <div class="Caption">
              <a class="CaptionUsername">chef_slera</a>
              Garlic Butter Shrimp!<br/>500g shrimp<br/>3 tbsp butter<br/>4 cloves garlic<br/>Saute garlic in butter and fry shrimp for 3 mins.
              <div class="CaptionComments">View all 42 comments</div>
            </div>
            <script>
              window.__additionalData = {"video_url":"https:\\/\\/scontent.cdninstagram.com\\/v\\/t66.30100-16\\/shrimp.mp4","display_url":"https:\\/\\/scontent.cdninstagram.com\\/v\\/shrimp.jpg"};
            </script>
          </body>
        </html>
        ''',
        shortcode: 'C888XYZ',
      );

      expect(extraction, isNotNull);
      expect(extraction!.videoPlatform, 'instagram');
      expect(extraction.author, 'chef_slera');
      expect(extraction.pageText, contains('500g shrimp'));
      expect(extraction.pageText, isNot(contains('View all 42 comments')));
      expect(extraction.videoUrl, 'https://scontent.cdninstagram.com/v/t66.30100-16/shrimp.mp4');
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('parses Instagram double-escaped contextJSON and ignores login wall boilerplate', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseInstagramEmbedHtml(
        'https://www.instagram.com/reels/DYhNyeKBxAi/',
        r'''
        <html>
          <head>
            <meta property="og:description" content="Create an account or log in to Instagram - Share what you're into with the people who get you." />
          </head>
          <body>
            <script>
              s.handle({"contextJSON":"{\"gql_data\":{\"shortcode_media\":{\"owner\":{\"username\":\"reel_chef\"},\"video_url\":\"https:\\\/\\\/scontent.cdninstagram.com\\\/v\\\/reel_video.mp4\",\"display_url\":\"https:\\\/\\\/scontent.cdninstagram.com\\\/v\\\/reel_thumb.jpg\",\"edge_media_to_caption\":{\"edges\":[{\"node\":{\"text\":\"Resep Ayam Geprek: 500g ayam, 10 cabai rawit, 3 siung bawang putih. Goreng ayam hingga krispi.\"}}]}}}}"});
            </script>
          </body>
        </html>
        ''',
        shortcode: 'DYhNyeKBxAi',
      );

      expect(extraction, isNotNull);
      expect(extraction!.author, 'reel_chef');
      expect(extraction.videoUrl, 'https://scontent.cdninstagram.com/v/reel_video.mp4');
      expect(extraction.pageText, contains('Resep Ayam Geprek'));
      expect(extraction.pageText, isNot(contains('Create an account')));
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('parses X / Twitter API payload with video variants and full text', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseTwitterApiPayload(
        'https://x.com/homecook/status/1900123',
        {
          'tweet': {
            'id': '1900123',
            'text': 'Crispy Chili Egg:\n2 eggs\n1 tbsp chili oil\n1 tsp soy sauce\nFry eggs in chili oil for 2 minutes.',
            'author': {'name': 'Home Cook', 'screen_name': 'homecook'},
            'media': {
              'videos': [
                {
                  'url': 'https://video.twimg.com/ext_tw_video/1900123/pu/vid/720x1280/egg.mp4',
                  'thumbnail_url': 'https://pbs.twimg.com/ext_tw_video_thumb/1900123/pu/img/egg.jpg',
                },
              ],
            },
          },
        },
      );

      expect(extraction, isNotNull);
      expect(extraction!.videoPlatform, 'x');
      expect(extraction.author, 'Home Cook');
      expect(extraction.videoUrl, 'https://video.twimg.com/ext_tw_video/1900123/pu/vid/720x1280/egg.mp4');
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('parses Reddit JSON listing with reddit_video and OP recipe reply under AutoModerator', () {
      final extractor = WebRecipeExtractor(Dio());
      final redditListing = [
        {
          'data': {
            'children': [
              {
                'data': {
                  'id': '1xyz99',
                  'title': '15-Minute Garlic Noodles',
                  'author': 'noodle_master',
                  'selftext': '',
                  'secure_media': {
                    'reddit_video': {
                      'fallback_url': 'https://v.redd.it/vid99/DASH_720.mp4?source=fallback',
                    },
                  },
                  'preview': {
                    'images': [
                      {
                        'source': {'url': 'https://preview.redd.it/noodles.jpg'},
                      },
                    ],
                  },
                },
              },
            ],
          },
        },
        {
          'data': {
            'children': [
              {
                'data': {
                  'author': 'AutoModerator',
                  'body': 'Please reply to this comment with your recipe!',
                  'replies': {
                    'data': {
                      'children': [
                        {
                          'data': {
                            'author': 'noodle_master',
                            'body': 'Ingredients:\n200g noodles\n4 cloves garlic\n2 tbsp oyster sauce\n\nInstructions:\nBoil noodles for 4 minutes, then stir fry with garlic and sauce.',
                          },
                        },
                      ],
                    },
                  },
                },
              },
            ],
          },
        },
      ];

      final extraction = extractor.parseRedditJsonPayload(
        'https://www.reddit.com/r/GifRecipes/comments/1xyz99/15minute_garlic_noodles/',
        redditListing,
      );

      expect(extraction, isNotNull);
      expect(extraction!.videoPlatform, 'reddit');
      expect(extraction.title, '15-Minute Garlic Noodles');
      expect(extraction.author, 'noodle_master');
      expect(extraction.videoUrl, 'https://v.redd.it/vid99/DASH_720.mp4?source=fallback');
      expect(extraction.pageText, contains('200g noodles'));
      expect(extraction.pageText, isNot(contains('Please reply to this comment')));
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('parses Facebook Relay HTML with playable_url and message text', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseFacebookHtml(
        'https://www.facebook.com/reel/987654321/',
        '''
        <html>
          <head>
            <meta property="og:title" content="Facebook" />
            <meta property="og:image" content="https://scontent.fbcdn.net/thumb.jpg" />
          </head>
          <body>
            <script>
              {"owner":{"name":"Dapur Nusantara"},"message":{"text":"Resep Sambal Bawang:\\n10 buah cabai rawit\\n5 siung bawang putih\\n50 ml minyak panas\\nHaluskan cabai dan bawang lalu siram minyak panas."},"playable_url_quality_hd":"https:\\/\\/video.fbcdn.net\\/v\\/sambal_hd.mp4"}
            </script>
          </body>
        </html>
        ''',
        videoId: '987654321',
      );

      expect(extraction, isNotNull);
      expect(extraction!.videoPlatform, 'facebook');
      expect(extraction.author, 'Dapur Nusantara');
      expect(extraction.videoUrl, 'https://video.fbcdn.net/v/sambal_hd.mp4');
      expect(extraction.pageText, contains('10 buah cabai rawit'));
      expect(extraction.hasRecipeEvidence, isTrue);
    });

    test('detects direct video URLs, Streamable, and arbitrary YouTube query param order', () {
      expect(
        WebRecipeExtractor.isDirectVideoUrl('https://cdn.example.com/pasta.mp4?token=1'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://cdn.example.com/pasta.mp4'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.isVideoPlatformUrl('https://streamable.com/abc123'),
        isTrue,
      );
      expect(
        WebRecipeExtractor.extractVideoIdFromUrl(
          'https://www.youtube.com/watch?feature=shared&v=dQw4w9WgXcQ&t=5',
        ),
        'dQw4w9WgXcQ',
      );
      expect(
        WebRecipeExtractor.extractVideoIdFromUrl(
          'https://www.youtube.com/live/AbCdEf12345?si=xyz',
        ),
        'AbCdEf12345',
      );
    });

    test('unwrapLoginRedirectUrl recovers canonical social post URLs', () {
      expect(
        WebRecipeExtractor.unwrapLoginRedirectUrl(
          'https://www.instagram.com/accounts/login/?next=%2Freel%2FC888XYZ%2F',
        ),
        'https://www.instagram.com/reel/C888XYZ/',
      );
      expect(
        WebRecipeExtractor.unwrapLoginRedirectUrl(
          'https://www.facebook.com/login/?next=https%3A%2F%2Fwww.facebook.com%2Freel%2F999',
        ),
        'https://www.facebook.com/reel/999',
      );
    });

    test('parseTikTokData extracts photo carousel slides and alternate video URLs', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseTikTokData(
        sourceUrl: 'https://www.tiktok.com/@chef/photo/7500001',
        tikwmData: {
          'id': '7500001',
          'title': 'Swipe for Nasi Goreng recipe!',
          'play': '/video/media/play/7500001.mp4',
          'hdplay': '/video/media/hdplay/7500001.mp4',
          'images': [
            'https://p16.tiktokcdn.com/slide1.jpg',
            'https://p16.tiktokcdn.com/slide2.jpg',
          ],
        },
      );
      expect(extraction, isNotNull);
      expect(extraction!.hasMultimodalMedia, isTrue);
      expect(extraction.carouselImages, [
        'https://p16.tiktokcdn.com/slide1.jpg',
        'https://p16.tiktokcdn.com/slide2.jpg',
      ]);
      expect(extraction.additionalVideoUrls, [
        'https://www.tikwm.com/video/media/hdplay/7500001.mp4',
      ]);
      final evidence = extraction.toPromptEvidence();
      expect(evidence, contains('CAROUSEL IMAGES:'));
      expect(evidence, contains('ALTERNATE VIDEO URL:'));
    });

    test('parseInstagramEmbedHtml preserves full caption across nested divs', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseInstagramEmbedHtml(
        'https://www.instagram.com/reel/NESTED1/',
        '''
        <html><body>
          <div class="Caption">
            <a class="CaptionUsername">chef_nested</a>
            <div class="CaptionHeader">Spicy Butter Chicken</div>
            500g chicken, 2 tbsp butter, 3 cloves garlic. Fry chicken 8 minutes.
            <div class="CaptionComments">View all 12 comments</div>
          </div>
        </body></html>
        ''',
        shortcode: 'NESTED1',
      );
      expect(extraction, isNotNull);
      expect(extraction!.pageText, contains('500g chicken'));
      expect(extraction.pageText, contains('Fry chicken 8 minutes'));
      expect(extraction.pageText, isNot(contains('View all 12 comments')));
    });

    test('parseFacebookHtml filters login boilerplate in og:description', () {
      final extractor = WebRecipeExtractor(Dio());
      final extraction = extractor.parseFacebookHtml(
        'https://www.facebook.com/reel/12345/',
        '''
        <html>
          <head>
            <meta property="og:title" content="Facebook" />
            <meta property="og:description" content="Log into Facebook to start sharing and connecting with your friends." />
          </head>
          <body></body>
        </html>
        ''',
      );
      expect(extraction, isNull);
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
  });
}

