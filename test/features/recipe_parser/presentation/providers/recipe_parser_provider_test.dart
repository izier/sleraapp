import 'package:slera/features/recipe_parser/domain/services/recipe_import_input.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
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
