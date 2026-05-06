import '../entities/recipe.dart';
import '../repositories/recipe_repository.dart';

class UpdateRecipe {
  UpdateRecipe(this.repository);
  final RecipeRepository repository;

  Future<void> call(Recipe recipe) async {
    return repository.updateRecipe(recipe);
  }
}
