import '../entities/recipe.dart';
import '../repositories/recipe_repository.dart';

class CreateRecipe {
  CreateRecipe(this.repository);
  final RecipeRepository repository;

  Future<String> call(Recipe recipe) async {
    return await repository.createRecipe(recipe);
  }
}
