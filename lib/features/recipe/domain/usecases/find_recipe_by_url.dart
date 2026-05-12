import '../entities/recipe.dart';
import '../repositories/recipe_repository.dart';

class FindRecipeByUrl {
  FindRecipeByUrl(this.repository);
  final RecipeRepository repository;

  Future<Recipe?> call(String url) async {
    return await repository.findByUrl(url);
  }
}
