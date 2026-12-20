import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/repositories/recipe_repository.dart';
import 'package:slera/features/recipe/domain/usecases/find_recipe_by_url.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/recipe_parser/data/services/recipe_import_service.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/shopping/domain/entities/generated_ingredient_price_estimate.dart';
import 'package:slera/services/ai/ai_providers.dart';
import 'package:slera/services/ai/ai_service.dart';
import 'package:slera/services/ai/web_recipe_extractor.dart';

class _TestAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _TestAuthNotifier(AppUser user) : super(AsyncData(user));
}

class _TestPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _NullFindRecipeByUrl extends FindRecipeByUrl {
  _NullFindRecipeByUrl() : super(_DummyRecipeRepository());

  @override
  Future<Recipe?> call(String url) async => null;
}

class _DummyRecipeRepository with Fake implements RecipeRepository {}

class _SpyAiCreditService with Fake implements AiCreditService {
  int spendCalls = 0;
  final List<AiCreditAction> actionsSpent = [];

  @override
  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
    int? quantity,
  }) async {
    spendCalls++;
    actionsSpent.add(action);
    return AiCreditSpendResult.allowed(
      action: action,
      cost: AiCreditPolicy.costFor(action),
      spend: AiCreditSpend(
        accountId: 'user_${user.id}',
        periodId: '2026-11',
        ledgerId: 'led_$spendCalls',
        action: action,
        cost: AiCreditPolicy.costFor(action),
      ),
      remainingMonthly: 14,
      remainingDaily: 4,
    );
  }

  @override
  Future<void> refund(AiCreditSpend? spend) async {}
}

class _SpyAiService with Fake implements AIService {
  int processCalls = 0;

  @override
  Future<Map<String, dynamic>> process(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  }) async {
    processCalls++;
    return {
      'needsMoreContent': false,
      'title': 'Gemini Fallback Pasta',
      'description': 'Parsed via Gemini',
      'servings': 2,
      'originalLanguage': 'en',
      'ingredients': [
        {'name': 'pasta', 'quantity': 200, 'unit': 'g'},
      ],
      'steps': [
        {
          'instruction': 'Boil pasta for 10 minutes.',
          'timers': [600],
        },
      ],
    };
  }
}

class _StubWebRecipeExtractor extends WebRecipeExtractor {
  _StubWebRecipeExtractor(this._handler) : super(Dio());
  final Future<WebRecipeExtraction?> Function(String url) _handler;

  @override
  Future<WebRecipeExtraction?> extract(String url) => _handler(url);
}

class _FakeRecipeImportService with Fake implements RecipeImportService {
  final List<RecipeModel> importedRecipes = [];
  RecipeImportStatus? lastStatus;

  @override
  Stream<RecipeImportJob?> watchLatestJob(String userId) =>
      Stream<RecipeImportJob?>.value(null);

  @override
  Future<String> createJob({
    required String userId,
    required String input,
    String? sourceUrl,
  }) async => 'job_test_1';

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
    lastStatus = status;
  }

  @override
  Future<String> importParsedRecipe(
    Recipe recipe, {
    String? sourceJobId,
    String? region,
    String? currency,
    List<GeneratedIngredientPriceEstimate> nationalPriceEstimates = const [],
    int multiRecipeCount = 1,
  }) async {
    if (recipe is RecipeModel) {
      importedRecipes.add(recipe);
    }
    return 'rec_${importedRecipes.length}';
  }

  @override
  Future<Map<String, dynamic>> scrapeVideoMetadata(
    String url, {
    String? sharedText,
    String? creditLedgerId,
    String? creditAccountId,
    String? creditPeriodId,
  }) async {
    return const {'needsMoreContent': true};
  }
}

void main() {
  group('WebRecipeExtractor deterministic Schema.org classification', () {
    final extractor = WebRecipeExtractor(Dio());

    test('marks JSON-LD Recipe as isDeterministicSchemaOrg == true', () {
      const html = '''
        <html>
          <head>
            <script type="application/ld+json">
              {
                "@context": "https://schema.org",
                "@type": "Recipe",
                "name": "Schema Noodles",
                "recipeIngredient": ["200 g rice noodles", "1 tbsp soy sauce"],
                "recipeInstructions": [
                  {"@type": "HowToStep", "text": "Soak noodles for 10 minutes."}
                ]
              }
            </script>
          </head>
          <body><h1>Schema Noodles</h1></body>
        </html>
      ''';

      final extraction = extractor.extractFromHtml(
        'https://food.example.com/noodles',
        html,
      );
      expect(extraction, isNotNull);
      expect(extraction!.isDeterministicSchemaOrg, isTrue);
      expect(extraction.recipeJson, isNotNull);
    });

    test('marks heuristic heading-only HTML as isDeterministicSchemaOrg == false', () {
      const html = '''
        <html>
          <head><title>Plain Blog</title></head>
          <body>
            <h1>Garlic Bread</h1>
            <h2>Ingredients</h2>
            <ul>
              <li>1 loaf bread</li>
              <li>3 tbsp butter</li>
            </ul>
            <h2>Instructions</h2>
            <ol>
              <li>Toast for 8 minutes.</li>
            </ol>
          </body>
        </html>
      ''';

      final extraction = extractor.extractFromHtml(
        'https://blog.example.com/garlic-bread',
        html,
      );
      expect(extraction, isNotNull);
      expect(extraction!.isDeterministicSchemaOrg, isFalse);
    });
  });

  group('RecipeParserController Schema.org 0-Spark bypass', () {
    const testUser = AppUser(
      id: 'user_free',
      email: 'free@slera.app',
      subscriptionTier: SubscriptionTier.free,
    );

    test('imports client Schema.org web recipe with 0 spendaicredit and 0 Gemini calls', () async {
      final spyCredit = _SpyAiCreditService();
      final spyAi = _SpyAiService();
      final fakeImport = _FakeRecipeImportService();
      var schemaBackendCalled = false;

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _TestAuthNotifier(testUser)),
          aiCreditServiceProvider.overrideWithValue(spyCredit),
          aiServiceProvider.overrideWithValue(spyAi),
          recipeImportServiceProvider.overrideWithValue(fakeImport),
          findRecipeByUrlProvider.overrideWithValue(_NullFindRecipeByUrl()),
          personalizationProvider.overrideWith(
            _TestPersonalizationNotifier.new,
          ),
          webRecipeExtractorProvider.overrideWithValue(
            _StubWebRecipeExtractor((url) async {
              return const WebRecipeExtraction(
                sourceUrl: 'https://recipes.example.com/toast',
                title: 'Avocado Toast',
                isDeterministicSchemaOrg: true,
                recipeJson: {
                  'name': 'Avocado Toast',
                  'recipeIngredient': ['2 slices bread', '1 avocado'],
                  'recipeInstructions': ['Toast bread and mash avocado.'],
                },
              );
            }),
          ),
          schemaOnlyLookupProvider.overrideWithValue((url) async {
            schemaBackendCalled = true;
            return null;
          }),
        ],
      );
      addTearDown(container.dispose);
      await container.read(recipeParserControllerProvider.future);

      await container
          .read(recipeParserControllerProvider.notifier)
          .parse('https://recipes.example.com/toast', locale: 'en');

      expect(spyCredit.spendCalls, 0);
      expect(spyAi.processCalls, 0);
      expect(schemaBackendCalled, isFalse);
      expect(fakeImport.importedRecipes, hasLength(1));
      expect(fakeImport.importedRecipes.first.title, 'Avocado Toast');
      expect(fakeImport.lastStatus, RecipeImportStatus.imported);
    });

    test('falls back to schemaOnly backend on CORS block with 0 spendaicredit and 0 Gemini calls', () async {
      final spyCredit = _SpyAiCreditService();
      final spyAi = _SpyAiService();
      final fakeImport = _FakeRecipeImportService();
      String? lookupUrl;

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _TestAuthNotifier(testUser)),
          aiCreditServiceProvider.overrideWithValue(spyCredit),
          aiServiceProvider.overrideWithValue(spyAi),
          recipeImportServiceProvider.overrideWithValue(fakeImport),
          findRecipeByUrlProvider.overrideWithValue(_NullFindRecipeByUrl()),
          personalizationProvider.overrideWith(
            _TestPersonalizationNotifier.new,
          ),
          webRecipeExtractorProvider.overrideWithValue(
            _StubWebRecipeExtractor((url) async => null),
          ),
          schemaOnlyLookupProvider.overrideWithValue((url) async {
            lookupUrl = url;
            return {
              'needsMoreContent': false,
              'canonicalUrl': url,
              'title': 'Server Schema Soup',
              'servings': 2,
              'ingredients': [
                {'name': 'broth', 'quantity': 2, 'unit': 'cups'},
              ],
              'steps': [
                {
                  'instruction': 'Simmer broth for 10 minutes.',
                  'timers': [600],
                },
              ],
            };
          }),
        ],
      );
      addTearDown(container.dispose);
      await container.read(recipeParserControllerProvider.future);

      await container
          .read(recipeParserControllerProvider.notifier)
          .parse('https://cors-blocked.example.com/soup', locale: 'en');

      expect(lookupUrl, 'https://cors-blocked.example.com/soup');
      expect(spyCredit.spendCalls, 0);
      expect(spyAi.processCalls, 0);
      expect(fakeImport.importedRecipes, hasLength(1));
      expect(fakeImport.importedRecipes.first.title, 'Server Schema Soup');
    });

    test('spends 1 Spark only when neither client nor backend Schema.org matches', () async {
      final spyCredit = _SpyAiCreditService();
      final spyAi = _SpyAiService();
      final fakeImport = _FakeRecipeImportService();

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _TestAuthNotifier(testUser)),
          aiCreditServiceProvider.overrideWithValue(spyCredit),
          aiServiceProvider.overrideWithValue(spyAi),
          recipeImportServiceProvider.overrideWithValue(fakeImport),
          findRecipeByUrlProvider.overrideWithValue(_NullFindRecipeByUrl()),
          personalizationProvider.overrideWith(
            _TestPersonalizationNotifier.new,
          ),
          webRecipeExtractorProvider.overrideWithValue(
            _StubWebRecipeExtractor((url) async {
              return const WebRecipeExtraction(
                sourceUrl: 'https://unstructured.example.com/post',
                title: 'Plain Post',
                pageText:
                    'Cook 200g pasta for 10 minutes and toss with olive oil and garlic.',
                isDeterministicSchemaOrg: false,
              );
            }),
          ),
          schemaOnlyLookupProvider.overrideWithValue(
            (url) async => {
              'needsMoreContent': true,
              'schemaOnly': true,
              'reason': 'No deterministic Schema.org recipe found.',
            },
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(recipeParserControllerProvider.future);

      await container
          .read(recipeParserControllerProvider.notifier)
          .parse('https://unstructured.example.com/post', locale: 'en');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(spyCredit.spendCalls, 1);
      expect(spyCredit.actionsSpent, [AiCreditAction.recipeWebImport]);
      expect(spyAi.processCalls, 1);
      expect(fakeImport.importedRecipes, hasLength(1));
      expect(fakeImport.importedRecipes.first.title, 'Gemini Fallback Pasta');
    });
  });
}
