import '../repositories/recipe_repository.dart';

class DeleteRecipe {
  DeleteRecipe(this.repository);
  final RecipeRepository repository;

  Future<void> call(String id) async {
    return await repository.deleteRecipe(id);
  }
}
