import 'package:slera/features/recipe_parser/domain/services/recipe_import_input.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/shopping/domain/entities/generated_ingredient_price_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('recipeImportUrlFromInput', () {
    test('accepts exactly one http or https URL', () {
      expect(
        recipeImportUrlFromInput(' https://example.com/recipe '),
        'https://example.com/recipe',
      );
      expect(
        recipeImportUrlFromInput('http://example.com/recipe.'),
        'http://example.com/recipe',
      );
    });

    test('rejects text-only and mixed text plus URL input', () {
      expect(recipeImportUrlFromInput('2 eggs and flour'), isNull);
      expect(
        recipeImportUrlFromInput('Recipe: https://example.com/recipe'),
        isNull,
      );
      expect(
        recipeImportUrlFromInput('https://example.com/recipe ingredients'),
        isNull,
      );
    });

    test('rejects unsupported URL schemes', () {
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
  });

  group('parsedRecipePriceTargets', () {
    test('includes user region and distinct recipe origin region', () {
      final targets = parsedRecipePriceTargets(
        recipe: _recipeModel(originRegion: 'Japan'),
        personalization: UserPersonalization.empty(
          userId: 'alice',
        ).copyWith(region: 'Indonesia', currency: 'IDR'),
      );

      expect(targets.map((target) => target.region), ['Indonesia', 'Japan']);
      expect(targets.map((target) => target.currency), ['IDR', 'JPY']);
    });

    test('deduplicates matching user and recipe regions', () {
      final targets = parsedRecipePriceTargets(
        recipe: _recipeModel(originRegion: 'Indonesia'),
        personalization: UserPersonalization.empty(
          userId: 'alice',
        ).copyWith(region: 'Indonesia', currency: 'IDR'),
      );

      expect(targets, hasLength(1));
      expect(targets.single.region, 'Indonesia');
      expect(targets.single.currency, 'IDR');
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
  );
}
