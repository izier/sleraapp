import '../entities/recipe.dart';
import '../repositories/recipe_repository.dart';

class GetRecipe {
  GetRecipe(this.repository);
  final RecipeRepository repository;

  Future<Recipe> call(String id) async {
    return repository.getRecipe(id);
  }
}
