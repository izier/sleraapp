import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/core/monetization/feature_entitlement_policy.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/nutrition/domain/entities/nutrition_info.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe_parser/data/services/recipe_import_service.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/domain/services/recipe_import_input.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/pantry/domain/services/pantry_ingredient.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_cost_provider.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe/domain/usecases/find_recipe_by_url.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/shopping/domain/entities/generated_ingredient_price_estimate.dart';
import 'package:slera/l10n/app_localizations_en.dart';
import 'package:slera/services/ai/ai_providers.dart';
import 'package:slera/services/ai/ai_service.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('recipeImportUrlFromInput', () {
    test('accepts bare http or https URL', () {
      expect(
        recipeImportUrlFromInput(' https://example.com/recipe '),
        'https://example.com/recipe',
      );
      expect(
        recipeImportUrlFromInput('http://example.com/recipe.'),
        'http://example.com/recipe',
      );
    });

    test('extracts URL and shared caption from mixed social share payloads', () {
      expect(
        recipeImportUrlFromInput('Recipe: https://example.com/recipe'),
        'https://example.com/recipe',
      );
      expect(
        recipeImportAdditionalContextFromInput(
          'Resep Ayam Crispy! https://vt.tiktok.com/ZS12345/ Bahan: 500g ayam',
        ),
        'Resep Ayam Crispy! Bahan: 500g ayam',
      );
    });

    test('rejects text-only and unsupported URL schemes', () {
      expect(recipeImportUrlFromInput('2 eggs and flour'), isNull);
      expect(recipeImportUrlFromInput('ftp://example.com/recipe'), isNull);
      expect(recipeImportUrlFromInput('example.com/recipe'), isNull);
    });
  });

  group('parsedRecipeCachePayload', () {
    test(
      'strips recipe relationship fields rejected by parsed cache rules',
      () {
        final payload = parsedRecipeCachePayload(
          _recipeModel(
            parentRecipeId: 'parent',
            variationKind: 'custom',
            goalKey: 'halal',
            generatedGoalSummary: 'summary',
            relationshipGrade: 'custom_variation',
            relationshipReason: 'reason',
            inspiredByRecipeId: 'inspired',
            inspiredByVariationRequest: 'request',
          ),
        );

        expect(payload['title'], 'Lemon Tea');
        expect(payload, isNot(contains('authorId')));
        expect(payload, isNot(contains('createdAt')));
        expect(payload, isNot(contains('visibility')));
        expect(payload, isNot(contains('parentRecipeId')));
        expect(payload, isNot(contains('variationKind')));
        expect(payload, isNot(contains('goalKey')));
        expect(payload, isNot(contains('generatedGoalSummary')));
        expect(payload, isNot(contains('relationshipGrade')));
        expect(payload, isNot(contains('relationshipReason')));
        expect(payload, isNot(contains('inspiredByRecipeId')));
        expect(payload, isNot(contains('inspiredByVariationRequest')));
      },
    );

    test('preserves nutrition map in parsedRecipeCachePayload', () {
      final payload = parsedRecipeCachePayload(
        _recipeModel(
          nutrition: const NutritionInfo(
            calories: 320,
            protein: 18,
            carbohydrates: 40,
            fat: 9,
            fiber: 4,
            basis: 'per_serving',
            source: 'ai_estimate',
            confidence: 'medium',
          ),
        ),
      );

      expect(payload['nutrition'], isA<Map<String, dynamic>>());
      expect(payload['nutrition']['calories'], 320.0);
      expect(payload['nutrition']['basis'], 'per_serving');
      expect(payload['nutrition']['source'], 'ai_estimate');
    });
  });

  group('Canonical ingredient & database price scope', () {
    test('PantryIngredientIds.canonicalize maps Indonesian AI slugs to database keys', () {
      expect(
        PantryIngredientIds.canonicalize(
          ingredientId: 'bawang_putih',
          name: 'Bawang putih',
        ),
        'garlic',
      );
      expect(
        PantryIngredientIds.canonicalize(
          ingredientId: 'daun_salam',
          name: 'Daun salam',
        ),
        'bay_leaf',
      );
      expect(
        PantryIngredientIds.canonicalize(
          ingredientId: 'telur',
          name: 'Telur ayam',
        ),
        'chicken_egg',
      );
      expect(
        PantryIngredientIds.canonicalize(
          ingredientId: 'ayam',
          name: 'Daging ayam',
        ),
        'chicken',
      );
    });

    test('resolveRecipeCostScope falls back to Indonesia/IDR when personalization is empty', () {
      final fallback = resolveRecipeCostScope(region: '', currency: '');
      expect(fallback.region, 'Indonesia');
      expect(fallback.currency, 'IDR');

      final explicit = resolveRecipeCostScope(region: 'Japan', currency: '');
      expect(explicit.region, 'Japan');
      expect(explicit.currency, 'JPY');
    });
  });

  group('Deterministic price estimate & pantry matching', () {
    test('GeneratedIngredientPriceEstimate recognizes deterministic and manual sources as fresh', () {
      final now = DateTime.now();
      final regionalEstimate = GeneratedIngredientPriceEstimate(
        id: 'est_1',
        userId: 'alice',
        ingredientId: 'shallot',
        ingredient: 'Bawang Merah',
        region: 'Indonesia',
        currency: 'IDR',
        quantity: 5,
        unit: 'siung',
        estimatedPrice: 3500,
        minPrice: 3000,
        maxPrice: 4000,
        confidence: 0.85,
        source: 'regional_index',
        generatedAt: now,
        expiresAt: now.add(const Duration(days: 14)),
        model: 'regional_price_index',
        templateVersion: 'deterministic_v1',
      );
      final proxyEstimate = GeneratedIngredientPriceEstimate(
        id: 'est_2',
        userId: 'alice',
        ingredientId: 'chicken_breast',
        ingredient: 'Dada Ayam',
        region: 'Indonesia',
        currency: 'IDR',
        quantity: 250,
        unit: 'g',
        estimatedPrice: 12000,
        minPrice: 11000,
        maxPrice: 13000,
        confidence: 0.8,
        source: 'proxy_commodity_index',
        generatedAt: now,
        expiresAt: now.add(const Duration(days: 14)),
        model: 'commodity_proxy',
        templateVersion: 'deterministic_v1',
      );
      final manualEstimate = GeneratedIngredientPriceEstimate(
        id: 'est_3',
        userId: 'alice',
        ingredientId: 'artisan_sauce',
        ingredient: 'Saus Artisan',
        region: 'Indonesia',
        currency: 'IDR',
        quantity: 1,
        unit: 'bottle',
        estimatedPrice: 25000,
        minPrice: 25000,
        maxPrice: 25000,
        confidence: 1.0,
        source: 'manual',
        generatedAt: now,
        expiresAt: now.add(const Duration(days: 30)),
        model: 'manual_input',
        templateVersion: 'user_v1',
      );

      expect(regionalEstimate.isFresh(now), isTrue);
      expect(proxyEstimate.isFresh(now), isTrue);
      expect(manualEstimate.isFresh(now), isTrue);
    });

    test('RecipePantryMatcher reconciles ingredients against in-stock pantry items', () {
      final recipe = RecipeModel(
        id: 'rec_1',
        title: 'Nasi Goreng',
        description: 'Test recipe',
        sourceType: 'imported',
        originalLanguage: 'id',
        ingredients: const [
          Ingredient(
            id: 'ing_1',
            name: 'bawang merah',
            displayName: '3 siung bawang merah',
            quantity: 3,
            unit: 'siung',
            ingredientId: 'bawang_merah',
          ),
          Ingredient(
            id: 'ing_2',
            name: 'nasi putih',
            displayName: '2 piring nasi putih',
            quantity: 2,
            unit: 'piring',
            ingredientId: 'nasi_putih',
          ),
          Ingredient(
            id: 'ing_3',
            name: 'kecap manis',
            displayName: '1 sdm kecap manis',
            quantity: 1,
            unit: 'sdm',
            ingredientId: 'kecap_manis',
          ),
        ],
        steps: const [Step(index: 0, instruction: 'Goreng')],
        authorId: 'test',
        createdAt: DateTime.now(),
        servings: 2,
      );

      final List<PantryLine> pantry = [
        PantryLine.fromJson(const {
          'id': 'bawang_merah',
          'ingredientId': 'bawang_merah',
          'displayName': 'Bawang Merah',
          'status': 'in_stock',
          'identity': {'confidence': 0.9},
          'quantity': {'value': 10, 'unit': 'siung'},
        }),
        PantryLine.fromJson(const {
          'id': 'nasi_putih',
          'ingredientId': 'nasi_putih',
          'displayName': 'Nasi Putih',
          'status': 'in_stock',
          'identity': {'confidence': 0.8},
          'quantity': {'value': 3, 'unit': 'piring'},
        }),
      ];

      const matcher = RecipePantryMatcher();
      final missingCount = matcher.countMissing(recipe, pantry);
      final matchPercentage = matcher.calculateMatchPercentage(recipe, pantry);

      expect(missingCount, 1); // kecap_manis is missing
      expect(matchPercentage, closeTo(66.67, 0.1));
    });
  });

  group('normalizeParsedStepClips', () {
    test('infers missing videoEndTimestamp from subsequent step start and clears degenerate zero', () {
      final normalized = normalizeParsedStepClips(const [
        Step(index: 0, instruction: 'Gather ingredients', videoTimestamp: 0),
        Step(index: 1, instruction: 'Sear chicken', videoTimestamp: 18),
        Step(index: 2, instruction: 'Add sauce', videoTimestamp: 45, videoEndTimestamp: 62),
        Step(index: 3, instruction: 'Plate dish', videoTimestamp: 0),
      ]);

      expect(normalized[0].videoTimestamp, 0);
      expect(normalized[0].videoEndTimestamp, 18);
      expect(normalized[1].videoTimestamp, 18);
      expect(normalized[1].videoEndTimestamp, 45);
      expect(normalized[2].videoTimestamp, 45);
      expect(normalized[2].videoEndTimestamp, 62);
      expect(normalized[3].videoTimestamp, isNull);
      expect(normalized[3].videoEndTimestamp, isNull);
    });
  });

  group('Schema.org JSON-LD and ingredient parsing', () {
    test('parseStructuredIngredientLine parses Indonesian and fractional units correctly', () {
      final ayam = parseStructuredIngredientLineForTesting('500 gr dada ayam');
      expect(ayam['quantity'], 500.0);
      expect(ayam['unit'], 'gr');
      expect(ayam['name'], 'dada ayam');
      expect(ayam['ingredientId'], 'dada_ayam');

      final bawang = parseStructuredIngredientLineForTesting('4 siung bawang putih cincang');
      expect(bawang['quantity'], 4.0);
      expect(bawang['unit'], 'siung');
      expect(bawang['name'], 'bawang putih cincang');

      final minyak = parseStructuredIngredientLineForTesting('Secukupnya Minyak Goreng Rose Brand utk menggoreng');
      expect(minyak['quantity'], 0.0);
      expect(minyak['unit'], 'secukupnya');
      expect(minyak['name'], 'Minyak Goreng Rose Brand utk menggoreng');

      final garam = parseStructuredIngredientLineForTesting('1/2 sdt garam');
      expect(garam['quantity'], 0.5);
      expect(garam['unit'], 'sdt');
      expect(garam['name'], 'garam');
    });

    test('hasSufficientStructuredRecipe validates recipe ingredients and instructions', () {
      expect(
        hasSufficientStructuredRecipeForTesting({
          'recipeIngredient': ['1 egg'],
          'recipeInstructions': ['Fry it'],
        }),
        isTrue,
      );
      expect(
        hasSufficientStructuredRecipeForTesting({
          'recipeIngredient': [],
          'recipeInstructions': ['Fry it'],
        }),
        isFalse,
      );
    });

    test('recipeMapFromSchemaOrgJsonLd parses full Cookpad Schema.org Recipe', () {
      final cookpadJsonLd = {
        '@context': 'https://schema.org',
        '@type': 'Recipe',
        'name': 'Ayam Goreng Bawang Putih',
        'image': 'https://img-global.cpcdn.com/recipes/4097b7419322ed59/1200x630cq80/photo.jpg',
        'url': 'https://cookpad.com/id/resep/26638648',
        'description': 'Ayam goreng bawang putih populer Batam.',
        'recipeYield': '4 orang',
        'recipeInstructions': [
          {
            '@type': 'HowToStep',
            'text': 'Campur ayam dengan bumbu marinasi dan diamkan selama 30 menit.',
            'image': ['https://img-global.cpcdn.com/steps/1.jpg'],
          },
          {
            '@type': 'HowToStep',
            'text': 'Goreng hingga golden brown.',
          },
        ],
        'recipeIngredient': [
          '500 gr dada ayam',
          '4 siung bawang putih cincang',
          'Secukupnya Minyak Goreng',
        ],
        'author': {
          '@type': 'Person',
          'name': 'lina NH',
        },
        'recipeCuisine': 'Indonesia',
      };

      final map = recipeMapFromSchemaOrgJsonLdForTesting(
        cookpadJsonLd,
        detectedSourceUrl: 'https://cookpad.com/id/resep/26638648',
      );

      expect(map['needsMoreContent'], isFalse);
      expect(map['title'], 'Ayam Goreng Bawang Putih');
      expect(map['sourceAuthor'], 'lina NH');
      expect(map['servings'], 4);
      expect(map['originalLanguage'], 'id');
      expect(map['mainImageUrl'], contains('photo.jpg'));

      final ingredients = map['ingredients'] as List;
      expect(ingredients, hasLength(3));
      expect(ingredients[0]['unit'], 'gr');
      expect(ingredients[0]['name'], 'dada ayam');
      expect(ingredients[2]['unit'], 'secukupnya');

      final steps = map['steps'] as List;
      expect(steps, hasLength(2));
      expect(steps[0]['timers'], [1800]); // 30 mins
      expect(steps[0]['imageUrls'], ['https://img-global.cpcdn.com/steps/1.jpg']);
    });

    test('recipeMapFromSchemaOrgJsonLd unwraps HowToSection and decodes HTML entities', () {
      final blogJsonLd = {
        '@context': 'https://schema.org',
        '@type': ['Recipe', 'Article'],
        'name': 'Mom&#39;s Mac &amp; Cheese',
        'description': 'Creamy &amp; cheesy pasta.',
        'recipeYield': ['6 servings'],
        'recipeIngredient': [
          '250 g macaroni &amp; cheese pasta',
          '&frac12; cup cheddar',
        ],
        'recipeInstructions': [
          {
            '@type': 'HowToSection',
            'name': 'Sauce Prep',
            'itemListElement': [
              {
                '@type': 'HowToStep',
                'text': '<p>Melt butter &amp; whisk flour for 2 minutes.</p>',
                'image': {'url': 'https://example.com/step-sauce.jpg'},
              },
              {
                '@type': 'HowToStep',
                'text': 'Bake for 20 minutes until golden.',
              },
            ],
          },
        ],
      };

      expect(hasSufficientStructuredRecipeForTesting(blogJsonLd), isTrue);

      final map = recipeMapFromSchemaOrgJsonLdForTesting(
        blogJsonLd,
        detectedSourceUrl: 'https://example.com/mac-and-cheese',
      );

      expect(map['title'], "Mom's Mac & Cheese");
      expect(map['description'], 'Creamy & cheesy pasta.');
      expect(map['servings'], 6);

      final ingredients = map['ingredients'] as List;
      expect(ingredients, hasLength(2));
      expect(ingredients[1]['quantity'], 0.5);
      expect(ingredients[1]['unit'], 'cup');

      final steps = map['steps'] as List;
      expect(steps, hasLength(2));
      expect(
        steps[0]['instruction'],
        'Melt butter & whisk flour for 2 minutes.',
      );
      expect(steps[0]['timers'], [120]);
      expect(steps[0]['imageUrls'], ['https://example.com/step-sauce.jpg']);
      expect(steps[1]['timers'], [1200]);
    });
  });

  group('RecipeParserController plain-text import', () {
    const freeUser = AppUser(
      id: 'user_free',
      email: 'free@slera.app',
      subscriptionTier: SubscriptionTier.free,
    );

    test('rejects short text under 15 chars before spending AI credits', () async {
      final importService = _FakeRecipeImportService();
      final creditService = _FakeAiCreditService();
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
          latestRecipeImportJobProvider('user_free').overrideWith(
            (ref) => Stream.value(null),
          ),
          recipeImportServiceProvider.overrideWithValue(importService),
          aiCreditServiceProvider.overrideWithValue(creditService),
          featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(recipeParserControllerProvider.future);
      await container
          .read(recipeParserControllerProvider.notifier)
          .parse('short text', locale: 'en');

      expect(creditService.spentActions, isEmpty);
      expect(importService.createdInputs, ['short text']);
      expect(
        importService.lastError,
        AppLocalizationsEn().errorRecipeUrlRequired,
      );
    });

    test('routes pasted recipe text >= 15 chars to AiCreditAction.recipeTextImport for Free users', () async {
      final importService = _FakeRecipeImportService();
      final creditService = _FakeAiCreditService();
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
          latestRecipeImportJobProvider('user_free').overrideWith(
            (ref) => Stream.value(null),
          ),
          recipeImportServiceProvider.overrideWithValue(importService),
          aiCreditServiceProvider.overrideWithValue(creditService),
          featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(recipeParserControllerProvider.future);
      const recipeText = '250g flour, 2 eggs, 300ml milk, mix and bake 20 min.';
      await container
          .read(recipeParserControllerProvider.notifier)
          .parse(recipeText, locale: 'en');

      expect(creditService.spentActions, [AiCreditAction.recipeTextImport]);
      expect(importService.lastStatus, RecipeImportStatus.error);
    });
  });

  group('isVideoRecipeSourceUrl and isPlayableRecipeVideoUrl', () {
    test('recognizes social and video hosts including Reddit, Pinterest, Vimeo, and shortlinks', () {
      expect(
        isVideoRecipeSourceUrl('https://www.instagram.com/reel/C12345/'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://vt.tiktok.com/ZS12345/'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://www.facebook.com/share/r/12345/'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://x.com/chef/status/12345'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://www.reddit.com/r/GifRecipes/comments/abc/dish/'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://redd.it/abc123'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://pin.it/xyz123'),
        isTrue,
      );
      expect(
        isVideoRecipeSourceUrl('https://cookpad.com/id/resep/12345'),
        isFalse,
      );
    });

    test('isPlayableRecipeVideoUrl accepts YouTube and direct media streams while rejecting HTML social permalinks', () {
      expect(
        isPlayableRecipeVideoUrl('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://www.youtube.com/shorts/dQw4w9WgXcQ'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://video.twimg.com/ext_tw_video/123/pu/vid/720x1280/clip.mp4'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://v.redd.it/abc123/DASH_720.mp4?source=fallback'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://v16.tiktokcdn.com/video/tos/12345.mp4'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://www.instagram.com/reel/C12345/'),
        isFalse,
      );
      expect(
        isPlayableRecipeVideoUrl('https://www.tiktok.com/@chef/video/12345'),
        isFalse,
      );
      expect(
        isPlayableRecipeVideoUrl('https://x.com/chef/status/12345'),
        isFalse,
      );
      expect(
        isPlayableRecipeVideoUrl('https://www.facebook.com/reel/12345/'),
        isFalse,
      );
      expect(
        isPlayableRecipeVideoUrl('https://pbs.twimg.com/ext_tw_video_thumb/123/img.jpg'),
        isFalse,
      );
      expect(
        isPlayableRecipeVideoUrl('https://www.youtube.com/live/dQw4w9WgXcQ'),
        isTrue,
      );
      expect(
        isPlayableRecipeVideoUrl('https://cdn-cf-east.streamable.com/video/mp4/abc.mp4'),
        isTrue,
      );
    });
  });

  group('Local media detection and multimodal parsing', () {
    const plusUser = AppUser(
      id: 'user_plus',
      email: 'plus@slera.app',
      subscriptionTier: SubscriptionTier.plus,
    );

    test('recipeImportLocalMediaFromInput detects local video and image file paths', () {
      final video = recipeImportLocalMediaFromInput('/storage/emulated/0/Download/reel.mp4');
      expect(video, isNotNull);
      expect(video!.kind, RecipeLocalMediaKind.video);
      expect(
        recipeImportMimeTypeForPath(video.path, kind: video.kind),
        'video/mp4',
      );

      final image = recipeImportLocalMediaFromInput('file:///tmp/cookbook_page.png');
      expect(image, isNotNull);
      expect(image!.kind, RecipeLocalMediaKind.image);
      expect(
        recipeImportMimeTypeForPath(image.path, kind: image.kind),
        'image/png',
      );
      expect(
        recipeImportLocalMediaFromInput('https://example.com/clip.mp4'),
        isNull,
      );
      expect(
        recipeImportLocalMediaFromInput('2 eggs, 1 cup flour'),
        isNull,
      );
    });

    test('parsedRecipesCachePayload includes canonicalUrl and multi-recipe entries', () {
      final first = _recipeModel().copyWith(id: 'rec-1', title: 'First Dish');
      final second = _recipeModel().copyWith(id: 'rec-2', title: 'Second Dish');
      final payload = parsedRecipesCachePayload(
        [first, second],
        canonicalUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );

      expect(payload['title'], 'First Dish');
      expect(
        payload['canonicalUrl'],
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(payload['recipes'], isA<List>());
      expect((payload['recipes'] as List).length, 2);
    });

    test('parseLocalVideo rejects empty video before spending credits and routes valid clip to processMedia', () async {
      final importService = _FakeRecipeImportService();
      final creditService = _AllowingFakeAiCreditService();
      final aiService = _FakeMediaAiService(
        mediaResponse: {
          'needsMoreContent': true,
          'reason': 'Not enough evidence in clip',
        },
      );
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(plusUser)),
          latestRecipeImportJobProvider('user_plus').overrideWith(
            (ref) => Stream.value(null),
          ),
          recipeImportServiceProvider.overrideWithValue(importService),
          aiCreditServiceProvider.overrideWithValue(creditService),
          featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
          aiServiceProvider.overrideWithValue(aiService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(recipeParserControllerProvider.future);
      await container
          .read(recipeParserControllerProvider.notifier)
          .parseLocalVideo(
            bytes: Uint8List.fromList(List<int>.filled(4096, 1)),
            fileName: 'reel.mp4',
            mimeType: 'video/mp4',
            locale: 'en',
          );
      for (var i = 0; i < 40 && importService.lastStatus != RecipeImportStatus.needsMoreContent; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }

      expect(creditService.spentActions, [AiCreditAction.recipeVideoImport]);
      expect(aiService.mediaCalls, 1);
      expect(creditService.refundCount, 1);
      expect(importService.lastStatus, RecipeImportStatus.needsMoreContent);
    });

    test('parseLocalImages spends recipeTextImport credit and invokes processMedia', () async {
      final importService = _FakeRecipeImportService();
      final creditService = _AllowingFakeAiCreditService();
      final aiService = _FakeMediaAiService(
        mediaResponse: {
          'needsMoreContent': true,
          'reason': 'Blurry photo',
        },
      );
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(plusUser)),
          latestRecipeImportJobProvider('user_plus').overrideWith(
            (ref) => Stream.value(null),
          ),
          recipeImportServiceProvider.overrideWithValue(importService),
          aiCreditServiceProvider.overrideWithValue(creditService),
          featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
          aiServiceProvider.overrideWithValue(aiService),
        ],
      );
      addTearDown(container.dispose);

      await container.read(recipeParserControllerProvider.future);
      await container
          .read(recipeParserControllerProvider.notifier)
          .parseLocalImages(
            images: [
              RecipeMediaPart(
                bytes: Uint8List.fromList(List<int>.filled(1024, 2)),
                mimeType: 'image/jpeg',
              ),
            ],
            locale: 'en',
          );
      for (var i = 0; i < 80 && importService.lastStatus != RecipeImportStatus.needsMoreContent; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }

      expect(creditService.spentActions, [AiCreditAction.recipeTextImport]);
      expect(aiService.mediaCalls, 1);
      expect(creditService.refundCount, 1);
      expect(importService.lastStatus, RecipeImportStatus.needsMoreContent);
    });
  });

  group('RecipeParserController.stop() single-tap cancellation', () {
    const freeUser = AppUser(
      id: 'user_stop',
      email: 'stop@slera.app',
      subscriptionTier: SubscriptionTier.free,
    );

    test('stop() clears state immediately, calls deleteBusyJobs, and ignores cancelled mid-flight jobs', () async {
      final importService = _FakeRecipeImportService();
      final creditService = _AllowingFakeAiCreditService();
      final completer = Completer<Map<String, dynamic>>();
      final aiService = _CompleterAiService(completer);
      final jobController = StreamController<RecipeImportJob?>.broadcast();
      addTearDown(jobController.close);

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
          latestRecipeImportJobProvider('user_stop').overrideWith(
            (ref) => jobController.stream,
          ),
          recipeImportServiceProvider.overrideWithValue(importService),
          aiCreditServiceProvider.overrideWithValue(creditService),
          featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
          aiServiceProvider.overrideWithValue(aiService),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(recipeParserControllerProvider, (_, _) {});
      addTearDown(sub.close);

      jobController.add(null);
      await container.read(recipeParserControllerProvider.future);
      jobController.add(null);
      await Future<void>.delayed(Duration.zero);

      final controller = container.read(recipeParserControllerProvider.notifier);
      const recipeText = '250g flour, 2 eggs, 300ml milk, mix and bake 20 min.';
      await controller.parse(recipeText, locale: 'en');
      await Future<void>.delayed(Duration.zero);

      // Emit the active busy job into stream
      final busyJob = RecipeImportJob(
        id: 'job_1',
        userId: 'user_stop',
        input: recipeText,
        status: RecipeImportStatus.processing,
        createdAt: DateTime.utc(2026, 11, 27),
      );
      jobController.add(busyJob);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(recipeParserControllerProvider).asData?.value?.isBusy, isTrue);

      final updatesBeforeStop = importService.statusUpdates.length;

      // Single tap stop()
      await controller.stop();

      expect(container.read(recipeParserControllerProvider).asData?.value, isNull);
      expect(importService.deleteBusyJobsCalls, 1);
      expect(importService.lastDeletedIncludeJobId, 'job_1');

      // Even if stream re-emits the cancelled job ID, controller ignores it
      jobController.add(busyJob);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(recipeParserControllerProvider).asData?.value, isNull);

      // Complete the mid-flight AI future; cancelled job must short-circuit without writing status
      completer.complete({'needsMoreContent': true, 'reason': 'late'});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(importService.statusUpdates.length, updatesBeforeStop);
    });
  });

  group('Backup import & stranded-job resilience', () {
    const freeUser = AppUser(
      id: 'user_backup',
      email: 'backup@slera.app',
      subscriptionTier: SubscriptionTier.free,
    );

    test(
      'parsePaprikaOrJsonBytes imports .paprikarecipe and .json backups with 0 Sparks spent',
      () async {
        final importService = _FakeRecipeImportService();
        final creditService = _FakeAiCreditService();
        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
            latestRecipeImportJobProvider('user_backup').overrideWith(
              (ref) => Stream.value(null),
            ),
            recipeImportServiceProvider.overrideWithValue(importService),
            aiCreditServiceProvider.overrideWithValue(creditService),
            featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
            personalizationProvider.overrideWith(() => _FakePersonalizationNotifier()),
          ],
        );
        addTearDown(container.dispose);

        await container.read(recipeParserControllerProvider.future);
        final controller = container.read(recipeParserControllerProvider.notifier);

        final paprikaJson = jsonEncode({
          'uid': 'pap-toast-1',
          'name': 'Garlic Butter Toast',
          'ingredients': '2 slices bread\n1 tbsp butter',
          'directions': '1. Toast bread for 3 minutes.',
          'servings': 1,
        });
        final gzipped = Uint8List.fromList(
          const GZipEncoder().encode(utf8.encode(paprikaJson)),
        );
        final paprikaCount = await controller.parsePaprikaOrJsonBytes(
          bytes: gzipped,
          fileName: 'toast.paprikarecipe',
          locale: 'en',
        );

        expect(paprikaCount, 1);
        expect(creditService.spentActions, isEmpty);
        expect(importService.importedRecipeTitles, ['Garlic Butter Toast']);
        expect(importService.statusUpdates, [
          RecipeImportStatus.importing,
          RecipeImportStatus.imported,
        ]);
        expect(importService.lastParsedRecipesCount, 1);
        expect(importService.lastImportedRecipeIds, ['imported_rec_1']);

        final jsonBackup = Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'recipes': [
                {
                  'title': 'Honey Oat Bowl',
                  'ingredients': [
                    {'name': 'oats', 'displayName': '50 g oats', 'quantity': 50, 'unit': 'g'},
                  ],
                  'steps': [
                    {'index': 0, 'instruction': 'Simmer oats for 5 minutes.'},
                  ],
                  'servings': 1,
                },
                {
                  'title': 'Iced Matcha',
                  'ingredients': [
                    {'name': 'matcha', 'displayName': '1 tsp matcha', 'quantity': 1, 'unit': 'tsp'},
                  ],
                  'steps': [
                    {'index': 0, 'instruction': 'Whisk matcha with cold milk.'},
                  ],
                  'servings': 1,
                },
              ],
            }),
          ),
        );
        final jsonCount = await controller.parsePaprikaOrJsonBytes(
          bytes: jsonBackup,
          fileName: 'slera-backup.json',
          locale: 'en',
        );

        expect(jsonCount, 2);
        expect(creditService.spentActions, isEmpty);
        expect(
          importService.importedRecipeTitles,
          ['Garlic Butter Toast', 'Honey Oat Bowl', 'Iced Matcha'],
        );
        expect(importService.lastParsedRecipesCount, 2);
        expect(
          importService.lastImportedRecipeIds,
          ['imported_rec_2', 'imported_rec_3'],
        );
      },
    );

    test(
      'parsePaprikaOrJsonBytes never strands checkingDuplicate job when updateJobStatus throws permission-denied',
      () async {
        final importService = _FakeRecipeImportService()
          ..throwPermissionDeniedWhenParsedRecipesPresent = true;
        final creditService = _FakeAiCreditService();
        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
            latestRecipeImportJobProvider('user_backup').overrideWith(
              (ref) => Stream.value(null),
            ),
            recipeImportServiceProvider.overrideWithValue(importService),
            aiCreditServiceProvider.overrideWithValue(creditService),
            featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
            personalizationProvider.overrideWith(() => _FakePersonalizationNotifier()),
          ],
        );
        addTearDown(container.dispose);

        await container.read(recipeParserControllerProvider.future);
        final controller = container.read(recipeParserControllerProvider.notifier);

        final jsonBackup = Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'title': 'Permission Denied Soup',
              'ingredients': '1 cup broth',
              'directions': 'Boil broth.',
            }),
          ),
        );

        final count = await controller.parsePaprikaOrJsonBytes(
          bytes: jsonBackup,
          fileName: 'soup.json',
          locale: 'en',
        );

        expect(count, 0);
        // First update (importing with parsedRecipes) threw, rich importError threw,
        // fallback importError without parsedRecipes succeeded cleanly.
        expect(importService.statusUpdates, [RecipeImportStatus.importError]);
        expect(importService.lastStatus, RecipeImportStatus.importError);
        expect(importService.lastError, isNotEmpty);
      },
    );

    test(
      'parse() duplicate-URL fast path and _rejectBeforeSpend handle updateJobStatus failures without stranding',
      () async {
        final importService = _FakeRecipeImportService()
          ..throwPermissionDeniedOnAllUpdates = true;
        final creditService = _FakeAiCreditService();
        final existingRecipe = _recipeModel().copyWith(
          id: 'existing_1',
          sourceUrl: 'https://example.com/lemon-tea',
        );
        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
            latestRecipeImportJobProvider('user_backup').overrideWith(
              (ref) => Stream.value(null),
            ),
            recipeImportServiceProvider.overrideWithValue(importService),
            aiCreditServiceProvider.overrideWithValue(creditService),
            featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
            findRecipeByUrlProvider.overrideWithValue(
              _FakeFindRecipeByUrl(existingRecipe),
            ),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(recipeParserControllerProvider, (_, _) {});
        addTearDown(sub.close);

        await container.read(recipeParserControllerProvider.future);
        final controller = container.read(recipeParserControllerProvider.notifier);

        // Duplicate URL fast path throws on updateJobStatus -> sets AsyncError instead of unhandled throw
        await controller.parse('https://example.com/lemon-tea', locale: 'en');
        expect(importService.createdInputs, ['https://example.com/lemon-tea']);
        expect(container.read(recipeParserControllerProvider).hasError, isTrue);

        // Reset state cleanly before testing _rejectBeforeSpend resilience
        importService.throwPermissionDeniedOnAllUpdates = false;
        await controller.reset();
        importService.throwPermissionDeniedOnAllUpdates = true;

        await controller.parse('short', locale: 'en');
        expect(
          importService.createdInputs,
          ['https://example.com/lemon-tea', 'short'],
        );
        expect(container.read(recipeParserControllerProvider).hasError, isTrue);
      },
    );

    test(
      'parse() text flow parses AI nutrition into imported RecipeModel',
      () async {
        final importService = _FakeRecipeImportService();
        final creditService = _AllowingFakeAiCreditService();
        final aiService = _CompleterAiService(
          Completer<Map<String, dynamic>>()..complete({
            'needsMoreContent': false,
            'title': 'Protein Oat Pancakes',
            'description': 'Fluffy oat pancakes.',
            'servings': 2,
            'originalLanguage': 'en',
            'ingredients': [
              {
                'name': 'Rolled oats',
                'quantity': 100,
                'unit': 'g',
                'ingredientId': 'rolled_oats',
              },
            ],
            'steps': [
              {'instruction': 'Blend and cook on skillet.', 'timers': [180]},
            ],
            'nutrition': {
              'calories': 360,
              'protein': 24,
              'carbohydrates': 45,
              'fat': 8,
              'fiber': 6,
              'sodium': 220,
              'basis': 'per_serving',
              'source': 'ai_estimate',
              'confidence': 'medium',
            },
          }),
        );

        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith((ref) => _FakeAuthNotifier(freeUser)),
            latestRecipeImportJobProvider('user_backup').overrideWith(
              (ref) => Stream.value(null),
            ),
            recipeImportServiceProvider.overrideWithValue(importService),
            aiCreditServiceProvider.overrideWithValue(creditService),
            featureFlagServiceProvider.overrideWithValue(_FakeFeatureFlagService()),
            aiServiceProvider.overrideWithValue(aiService),
          ],
        );
        addTearDown(container.dispose);

        await container.read(recipeParserControllerProvider.future);
        await container
            .read(recipeParserControllerProvider.notifier)
            .parse(
              '100g rolled oats, 2 eggs, blend and cook for 3 minutes.',
              locale: 'en',
            );

        for (var i = 0;
            i < 60 && importService.lastStatus != RecipeImportStatus.imported;
            i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }

        expect(importService.lastStatus, RecipeImportStatus.imported);
        expect(importService.importedRecipes, hasLength(1));
        final imported = importService.importedRecipes.single;
        expect(imported.nutrition, isNotNull);
        expect(imported.nutrition!.calories, 360.0);
        expect(imported.nutrition!.protein, 24.0);
        expect(imported.nutrition!.basis, 'per_serving');
        expect(imported.nutrition!.source, 'ai_estimate');
        expect(imported.nutrition!.confidence, 'medium');
      },
    );
  });
}

RecipeModel _recipeModel({
  String? originRegion = 'Indonesia',
  String? parentRecipeId,
  String? variationKind,
  String? goalKey,
  String? generatedGoalSummary,
  String? relationshipGrade,
  String? relationshipReason,
  String? inspiredByRecipeId,
  String? inspiredByVariationRequest,
  NutritionInfo? nutrition,
}) {
  return RecipeModel(
    id: '',
    title: 'Lemon Tea',
    description: 'A simple drink.',
    ingredients: const [
      Ingredient(
        id: 'ing-1',
        name: 'Lemon',
        displayName: '1 tbsp Lemon',
        quantity: 1,
        unit: 'tbsp',
      ),
    ],
    steps: const [Step(index: 0, instruction: 'Mix and serve.')],
    authorId: 'external_source',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'imported',
    sourceUrl: 'https://example.com/lemon-tea',
    sourceAuthor: 'Example Kitchen',
    originalLanguage: 'en',
    originRegion: originRegion,
    parentRecipeId: parentRecipeId,
    variationKind: variationKind,
    goalKey: goalKey,
    generatedGoalSummary: generatedGoalSummary,
    relationshipGrade: relationshipGrade,
    relationshipReason: relationshipReason,
    inspiredByRecipeId: inspiredByRecipeId,
    inspiredByVariationRequest: inspiredByVariationRequest,
    nutrition: nutrition,
  );
}

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _FakeFindRecipeByUrl implements FindRecipeByUrl {
  _FakeFindRecipeByUrl(this.recipe);

  final Recipe? recipe;

  @override
  Future<Recipe?> call(String url) async => recipe;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRecipeImportService implements RecipeImportService {
  final List<String> createdInputs = [];
  final List<RecipeImportStatus> statusUpdates = [];
  final List<String> importedRecipeTitles = [];
  final List<Recipe> importedRecipes = [];
  int deleteBusyJobsCalls = 0;
  String? lastDeletedIncludeJobId;
  RecipeImportStatus? lastStatus;
  String? lastError;
  int? lastParsedRecipesCount;
  List<String>? lastImportedRecipeIds;
  bool throwPermissionDeniedWhenParsedRecipesPresent = false;
  bool throwPermissionDeniedOnAllUpdates = false;

  @override
  Future<String> createJob({
    required String userId,
    required String input,
    String? sourceUrl,
  }) async {
    createdInputs.add(input);
    return 'job_${createdInputs.length}';
  }

  @override
  Future<void> updateJobStatus(
    String userId,
    String jobId,
    RecipeImportStatus status, {
    String? error,
    RecipeModel? parsedRecipe,
    List<RecipeModel>? parsedRecipes,
    String? importedRecipeId,
    List<String>? importedRecipeIds,
    bool? reusedExistingRecipe,
    List<GeneratedIngredientPriceEstimate>? nationalPriceEstimates,
    Map<String, dynamic>? priceEstimateSummary,
  }) async {
    if (throwPermissionDeniedOnAllUpdates ||
        (throwPermissionDeniedWhenParsedRecipesPresent &&
            parsedRecipes != null)) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      );
    }
    statusUpdates.add(status);
    lastStatus = status;
    lastError = error;
    if (parsedRecipes != null) {
      lastParsedRecipesCount = parsedRecipes.length;
    }
    if (importedRecipeIds != null) {
      lastImportedRecipeIds = List<String>.from(importedRecipeIds);
    }
  }

  @override
  Future<String> importParsedRecipe(
    Recipe recipe, {
    List<GeneratedIngredientPriceEstimate> nationalPriceEstimates = const [],
    String? sourceJobId,
    String? region,
    String? currency,
    int multiRecipeCount = 1,
  }) async {
    importedRecipeTitles.add(recipe.title);
    importedRecipes.add(recipe);
    return 'imported_rec_${importedRecipeTitles.length}';
  }

  @override
  Future<void> deleteJob(String userId, String jobId) async {}

  @override
  Future<void> deleteBusyJobs(String userId, {String? includeJobId}) async {
    deleteBusyJobsCalls++;
    lastDeletedIncludeJobId = includeJobId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CompleterAiService extends AIService {
  _CompleterAiService(this.completer);

  final Completer<Map<String, dynamic>> completer;

  @override
  Future<Map<String, dynamic>> process(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  }) => completer.future;

  @override
  Future<List<String>> generateTags(
    String recipeTitle,
    String recipeDescription,
  ) async => const [];
}

class _FakeAiCreditService implements AiCreditService {
  final List<AiCreditAction> spentActions = [];

  @override
  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
    bool allowFallbackOnUnavailable = false,
  }) async {
    spentActions.add(action);
    return AiCreditSpendResult.denied(
      action: action,
      reason: AiCreditDenialReason.insufficientCredits,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AllowingFakeAiCreditService implements AiCreditService {
  final List<AiCreditAction> spentActions = [];
  int refundCount = 0;

  @override
  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
    bool allowFallbackOnUnavailable = false,
  }) async {
    spentActions.add(action);
    return AiCreditSpendResult.allowed(
      action: action,
      cost: AiCreditPolicy.costFor(action),
      spend: AiCreditSpend(
        accountId: 'user_${user.id}',
        periodId: '2026-11',
        ledgerId: 'ledger_${spentActions.length}',
        action: action,
        cost: AiCreditPolicy.costFor(action),
      ),
    );
  }

  @override
  Future<bool> refund(AiCreditSpend? spend) async {
    if (spend != null) refundCount++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaAiService extends AIService {
  _FakeMediaAiService({required this.mediaResponse});

  final Map<String, dynamic> mediaResponse;
  int mediaCalls = 0;

  @override
  Future<Map<String, dynamic>> process(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  }) async {
    return const {'needsMoreContent': true};
  }

  @override
  Future<Map<String, dynamic>> processMedia({
    required List<RecipeMediaPart> mediaParts,
    String? additionalContext,
    String? sourceUrl,
    String? locale,
  }) async {
    mediaCalls++;
    return mediaResponse;
  }

  @override
  Future<List<String>> generateTags(
    String recipeTitle,
    String recipeDescription,
  ) async {
    return const [];
  }
}

class _FakeFeatureFlagService implements FeatureFlagService {
  @override
  FeatureAccessStatus checkAccess(
    AppFeature feature, {
    required SubscriptionTier userTier,
  }) {
    return FeatureEntitlementPolicy.isTierEntitled(feature, userTier)
        ? FeatureAccessStatus.available
        : FeatureAccessStatus.tierLocked;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
