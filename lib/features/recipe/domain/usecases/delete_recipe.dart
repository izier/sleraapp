import '../repositories/recipe_repository.dart';

class DeleteRecipe {
  final RecipeRepository repository;

  DeleteRecipe(this.repository);

  Future<void> execute(String id) async {
    return await repository.deleteRecipe(id);
  }
}
