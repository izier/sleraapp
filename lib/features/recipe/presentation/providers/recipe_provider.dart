import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/recipe.dart';
import '../../domain/usecases/create_recipe.dart';
import '../../domain/usecases/get_recipe.dart';
import '../../domain/usecases/update_recipe.dart';
import '../../domain/usecases/delete_recipe.dart';
import '../../domain/usecases/find_recipe_by_url.dart';
import '../../data/repositories/recipe_repository_impl.dart';
import '../../data/datasources/recipe_remote_datasource.dart';
import '../../data/models/recipe_model.dart';

final recipeRepositoryProvider = Provider((ref) {
  return RecipeRepositoryImpl(
    RecipeRemoteDataSourceImpl(FirebaseFirestore.instance),
  );
});

final createRecipeProvider = Provider((ref) {
  return CreateRecipe(ref.read(recipeRepositoryProvider));
});

final updateRecipeProvider = Provider((ref) {
  return UpdateRecipe(ref.read(recipeRepositoryProvider));
});

final getRecipeProvider = Provider((ref) {
  return GetRecipe(ref.read(recipeRepositoryProvider));
});

final deleteRecipeProvider = Provider((ref) {
  return DeleteRecipe(ref.read(recipeRepositoryProvider));
});

final findRecipeByUrlProvider = Provider((ref) {
  return FindRecipeByUrl(ref.read(recipeRepositoryProvider));
});

final recipeControllerProvider =
AsyncNotifierProvider<RecipeController, Recipe?>(() {
  return RecipeController();
});

class RecipeController extends AsyncNotifier<Recipe?> {
  @override
  FutureOr<Recipe?> build() {
    return null;
  }

  Future<void> load(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      return await ref.read(getRecipeProvider)(id);
    });
  }

  Future<String?> create(Recipe recipe) async {
    state = const AsyncLoading();
    String? createdId;
    state = await AsyncValue.guard(() async {
      final id = await ref.read(createRecipeProvider)(recipe);
      createdId = id;
      return recipe.copyWith(id: id);
    });
    return createdId;
  }

  Future<void> updateRecipe(Recipe cb) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(updateRecipeProvider)(cb);
      return cb;
    });
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(deleteRecipeProvider)(id);
      return null;
    });
  }
}

final userRecipesProvider = StreamProvider.family<List<Recipe>, String>((
    ref,
    userId,
    ) {
  return FirebaseFirestore.instance
      .collection('recipes')
      .where('authorId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs
        .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
        .toList();
  });
});