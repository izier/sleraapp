import '../../domain/entities/recipe.dart';
import '../models/recipe_model.dart';

class LegacyRecipeVariationId {
  const LegacyRecipeVariationId({required this.parentId, required this.key});

  static const marker = '_var_';

  final String parentId;
  final String key;

  String get recipeId => '$parentId$marker$key';

  static LegacyRecipeVariationId? parse(String recipeId) {
    final index = recipeId.lastIndexOf(marker);
    if (index <= 0 || index + marker.length >= recipeId.length) {
      return null;
    }

    return LegacyRecipeVariationId(
      parentId: recipeId.substring(0, index),
      key: recipeId.substring(index + marker.length),
    );
  }
}

RecipeModel? legacyRecipeVariationFromParent({
  required Recipe parent,
  required LegacyRecipeVariationId variationId,
}) {
  final variation = parent.variations[variationId.key];
  if (variation == null) return null;

  final model = variation is RecipeModel
      ? variation
      : RecipeModel.fromRecipe(variation);
  if (model.id == variationId.recipeId) return model;

  return model.copyWith(id: variationId.recipeId);
}
