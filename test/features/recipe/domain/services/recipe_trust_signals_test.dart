import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/services/recipe_trust_signals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('manual public recipes expose creator and public signals', () {
    final signals = RecipeTrustSignals.forRecipe(_recipe());

    expect(
      signals,
      containsAllInOrder([
        RecipeTrustSignal.creator,
        RecipeTrustSignal.publicRecipe,
      ]),
    );
  });

  test('imported recipes expose source linked and imported signals', () {
    final signals = RecipeTrustSignals.forRecipe(
      _recipe(
        sourceType: 'imported',
        sourceUrl: 'https://example.com/recipe',
        sourceAuthor: 'Example Kitchen',
      ),
    );

    expect(
      signals,
      containsAllInOrder([
        RecipeTrustSignal.sourceLinked,
        RecipeTrustSignal.imported,
      ]),
    );
  });

  test('variation recipes expose AI variation first', () {
    final signals = RecipeTrustSignals.forRecipe(
      _recipe(sourceType: 'variation', generatedGoalSummary: 'Make it spicy'),
    );

    expect(signals.first, RecipeTrustSignal.aiVariation);
  });
}

Recipe _recipe({
  String sourceType = 'manual',
  String? sourceUrl,
  String? sourceAuthor,
  String? generatedGoalSummary,
}) {
  return Recipe(
    id: 'recipe-1',
    title: 'Recipe',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'user-1',
    createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    servings: 1,
    sourceType: sourceType,
    sourceUrl: sourceUrl,
    sourceAuthor: sourceAuthor,
    originalLanguage: 'en',
    generatedGoalSummary: generatedGoalSummary,
  );
}
