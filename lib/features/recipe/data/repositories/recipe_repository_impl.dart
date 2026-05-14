import '../../domain/entities/recipe.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../datasources/recipe_remote_datasource.dart';
import '../models/recipe_model.dart';

class RecipeRepositoryImpl implements RecipeRepository {
  RecipeRepositoryImpl(this.remote);
  final RecipeRemoteDataSource remote;

  @override
  Future<String> createRecipe(Recipe recipe) async {
    final model = RecipeModel(
      id: recipe.id,
      title: recipe.title,
      description: recipe.description,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
      authorId: recipe.authorId,
      createdAt: recipe.createdAt,
      servings: recipe.servings,
      sourceType: recipe.sourceType,
      sourceUrl: recipe.sourceUrl,
      sourceAuthor: recipe.sourceAuthor,
      originalLanguage: recipe.originalLanguage,
      tags: recipe.tags,
      imageUrls: recipe.imageUrls,
      videoUrl: recipe.videoUrl,
      mainImageUrl: recipe.mainImageUrl,
      thumbnailUrl: recipe.thumbnailUrl,
    );

    final id = await remote.createRecipe(model);
    return id;
  }

  @override
  Future<void> updateRecipe(Recipe recipe) async {
    final model = RecipeModel(
      id: recipe.id,
      title: recipe.title,
      description: recipe.description,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
      authorId: recipe.authorId,
      createdAt: recipe.createdAt,
      servings: recipe.servings,
      sourceType: recipe.sourceType,
      sourceUrl: recipe.sourceUrl,
      sourceAuthor: recipe.sourceAuthor,
      originalLanguage: recipe.originalLanguage,
      tags: recipe.tags,
      imageUrls: recipe.imageUrls,
      videoUrl: recipe.videoUrl,
      mainImageUrl: recipe.mainImageUrl,
      thumbnailUrl: recipe.thumbnailUrl,
    );

    await remote.updateRecipe(model);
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
