import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
import '../../domain/usecases/create_recipe.dart';
import '../../domain/usecases/get_recipe.dart';
import '../../domain/usecases/update_recipe.dart';
import '../../domain/usecases/delete_recipe.dart';
import '../../domain/usecases/find_recipe_by_url.dart';
import '../../data/repositories/recipe_repository_impl.dart';
import '../../data/datasources/recipe_remote_datasource.dart';
import '../../data/models/recipe_model.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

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
      try {
        return await ref.read(getRecipeProvider)(id);
      } catch (e, st) {
        if (kDebugMode) {
          print('FIRESTORE ERROR: $e');
          print('STACKTRACE: $st');
        }
        rethrow;
      }
    });
  }

  Future<String?> create(Recipe recipe) async {
    state = const AsyncLoading();
    String? createdId;
    state = await AsyncValue.guard(() async {
      try {
        final uploadedRecipe = await _uploadMedia(recipe);
        final id = await ref.read(createRecipeProvider)(uploadedRecipe);
        createdId = id;
        return uploadedRecipe.copyWith(id: id);
      } catch (e, st) {
        if (kDebugMode) {
          print('UPLOAD/CREATE ERROR: $e');
          print(st);
        }
        rethrow;
      }
    });
    return createdId;
  }

  Future<void> updateRecipe(Recipe recipe) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        final uploadedRecipe = await _uploadMedia(recipe);
        await ref.read(updateRecipeProvider)(uploadedRecipe);
        return uploadedRecipe;
      } catch (e, st) {
        if (kDebugMode) {
          print('UPLOAD/UPDATE ERROR: $e');
          print(st);
        }
        rethrow;
      }
    });
  }

  Future<Recipe> _uploadMedia(Recipe recipe) async {
    final storage = ref.read(storageServiceProvider);
    final user = ref.read(authStateProvider).value;
    if (user == null) return recipe;

    // 1. Upload main imageUrls
    final nextImageUrls = <String>[];
    for (final url in recipe.imageUrls) {
      if (_isLocalPath(url)) {
        final uploaded = await storage.uploadRecipeImage(
          userId: user.id,
          filePath: url,
        );
        nextImageUrls.add(uploaded);
      } else {
        nextImageUrls.add(url);
      }
    }

    // 2. Upload step images
    final nextSteps = <Step>[];
    for (final step in recipe.steps) {
      if (step.imageUrl != null && _isLocalPath(step.imageUrl!)) {
        final uploaded = await storage.uploadRecipeImage(
          userId: user.id,
          filePath: step.imageUrl!,
        );
        nextSteps.add(Step(
          index: step.index,
          instruction: step.instruction,
          duration: step.duration,
          videoTimestamp: step.videoTimestamp,
          imageUrl: uploaded,
          videoUrl: step.videoUrl,
        ));
      } else {
        nextSteps.add(step);
      }
    }

    return recipe.copyWith(
      imageUrls: nextImageUrls,
      steps: nextSteps,
      // Handle mainImageUrl if it's local (though it's usually just the first of imageUrls)
      mainImageUrl: recipe.mainImageUrl != null && _isLocalPath(recipe.mainImageUrl!)
          ? await storage.uploadRecipeImage(userId: user.id, filePath: recipe.mainImageUrl!)
          : recipe.mainImageUrl,
    );
  }

  bool _isLocalPath(String path) {
    return !path.startsWith('http') && !path.startsWith('gs://');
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