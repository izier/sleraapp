import '../entities/recipe.dart';

enum RecipeTrustSignal {
  creator,
  imported,
  aiVariation,
  sourceLinked,
  publicRecipe,
}

class RecipeTrustSignals {
  const RecipeTrustSignals._();

  static List<RecipeTrustSignal> forRecipe(Recipe recipe) {
    final signals = <RecipeTrustSignal>[];
    final sourceType = recipe.sourceType.trim().toLowerCase();
    final hasSourceUrl = recipe.sourceUrl?.trim().isNotEmpty == true;
    final isExternal = recipe.authorId == 'external_source';
    final isVariation =
        sourceType == 'variation' ||
        recipe.parentRecipeId?.trim().isNotEmpty == true ||
        recipe.inspiredByRecipeId?.trim().isNotEmpty == true ||
        recipe.variationKind?.trim().isNotEmpty == true ||
        recipe.generatedGoalSummary?.trim().isNotEmpty == true;

    if (isVariation) signals.add(RecipeTrustSignal.aiVariation);
    if (hasSourceUrl) signals.add(RecipeTrustSignal.sourceLinked);

    if (sourceType == 'imported' || recipe.sourceAuthor != null || isExternal) {
      signals.add(RecipeTrustSignal.imported);
    } else {
      signals.add(RecipeTrustSignal.creator);
    }

    if (recipe.visibility == 'public') {
      signals.add(RecipeTrustSignal.publicRecipe);
    }

    return signals;
  }
}
