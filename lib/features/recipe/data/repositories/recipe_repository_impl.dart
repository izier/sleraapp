import '../../domain/entities/recipe.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../datasources/recipe_remote_datasource.dart';
import '../models/recipe_model.dart';

class RecipeRepositoryImpl implements RecipeRepository {
  RecipeRepositoryImpl(this.remote);
  final RecipeRemoteDataSource remote;

  @override
  Future<String> createRecipe(Recipe recipe) async {
    final id = await remote.createRecipe(RecipeModel.fromRecipe(recipe));
    return id;
  }

  @override
  Future<void> updateRecipe(Recipe recipe) async {
    await remote.updateRecipe(RecipeModel.fromRecipe(recipe));
  }

  @override
  Future<Recipe> getRecipe(String id) async {
    return await remote.getRecipe(id);
  }

  @override
  Future<Recipe?> findByUrl(String url) async {
    return await remote.findByUrl(url);
  }

  @override
  Future<void> deleteRecipe(String id) async {
    await remote.deleteRecipe(id);
  }
}
