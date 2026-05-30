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
import 'package:bumbu/shared/utils/ingredient_analyzer.dart';
import 'package:bumbu/features/pantry/domain/services/pantry_ingredient.dart';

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

final recipeStreamProvider = StreamProvider.family<Recipe?, String>((ref, id) {
  final user = ref.watch(authStateProvider).value;
  return FirebaseFirestore.instance
      .collection('recipes')
      .doc(id)
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists) return null;
        return RecipeModel.fromMap(
          snapshot.id,
          snapshot.data()!,
          currentUserId: user?.id,
        );
      });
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
        final recipe = await ref.read(getRecipeProvider)(id);
        final user = ref.read(authStateProvider).value;
        if (recipe is RecipeModel) {
          return RecipeModel.fromMap(
            recipe.id,
            recipe.toMap(),
            currentUserId: user?.id,
          );
        }
        return recipe;
      } catch (e, st) {
        throw _sanitizeError(e, st, 'FIRESTORE LOAD ERROR');
      }
    });
  }

  Future<String?> create(Recipe recipe) async {
    state = const AsyncLoading();
    String? createdId;
    state = await AsyncValue.guard(() async {
      try {
        // 1. Dynamically seed missing ingredients to the global `/ingredients` database
        // Move to background and catch errors silently to avoid blocking the main create flow
        unawaited(() async {
          for (final ing in recipe.ingredients) {
            try {
              final cleanSlug = PantryIngredientIds.localFromDisplayName(
                ing.name,
              );
              final docRef = FirebaseFirestore.instance
                  .collection('ingredients')
                  .doc(cleanSlug);
              final doc = await docRef.get();
              if (!doc.exists) {
                // Check if it matches an alias
                final snapshot = await FirebaseFirestore.instance
                    .collection('ingredients')
                    .where(
                      'aliases',
                      arrayContains: ing.name.toLowerCase().trim(),
                    )
                    .limit(1)
                    .get();
                if (snapshot.docs.isEmpty) {
                  // Create a brand new generic ingredient entry dynamically!
                  final analysis = IngredientAnalyzer.analyze(ing.name);
                  await docRef.set({
                    'name': ing.name,
                    'localizedNames': {'en': ing.name},
                    'aliases': [ing.name.toLowerCase().trim()],
                    'category': analysis.category,
                    'storageType': analysis.storageType,
                    'shelfLifeDays': analysis.shelfLifeDays,
                    'defaultUnit': ing.unit.isNotEmpty ? ing.unit : 'pcs',
                    'allergenTags': [],
                    'dietaryTags': [],
                  });
                }
              }
            } catch (e) {
              if (kDebugMode) {
                print('RecipeController: Silent seeding error: $e');
              }
            }
          }
        }());

        // 2. Upload media and create the recipe document
        final uploadedRecipe = await _uploadMedia(recipe);
        final id = await ref.read(createRecipeProvider)(uploadedRecipe);
        createdId = id;
        return uploadedRecipe.copyWith(id: id);
      } catch (e, st) {
        throw _sanitizeError(e, st, 'UPLOAD/CREATE ERROR');
      }
    });
    return createdId;
  }

  Future<void> updateRecipe(Recipe recipe) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        final existing = await ref.read(getRecipeProvider)(recipe.id);
        final uploadedRecipe = await _uploadMedia(recipe);

        // Storage Cleanup: Delete removed images
        final storage = ref.read(storageServiceProvider);
        final deletedUrls = _findDeletedUrls(existing, uploadedRecipe);
        if (deletedUrls.isNotEmpty) {
          unawaited(storage.deleteFiles(deletedUrls));
        }

        await ref.read(updateRecipeProvider)(uploadedRecipe);
        return uploadedRecipe;
      } catch (e, st) {
        throw _sanitizeError(e, st, 'UPLOAD/UPDATE ERROR');
      }
    });
  }

  List<String> _findDeletedUrls(Recipe oldR, Recipe newR) {
    final oldUrls = {
      ...oldR.imageUrls,
      if (oldR.mainImageUrl != null) oldR.mainImageUrl!,
      ...oldR.steps.expand((s) => s.imageUrls),
    };
    final newUrls = {
      ...newR.imageUrls,
      if (newR.mainImageUrl != null) newR.mainImageUrl!,
      ...newR.steps.expand((s) => s.imageUrls),
    };

    return oldUrls
        .where(
          (url) =>
              !newUrls.contains(url) &&
              url.startsWith('https://firebasestorage'),
        )
        .toList();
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
      } else if (url.trim().isNotEmpty) {
        nextImageUrls.add(url);
      }
    }

    // 2. Upload step images
    final nextSteps = <Step>[];
    for (final step in recipe.steps) {
      final nextStepImageUrls = <String>[];
      for (final url in step.imageUrls) {
        if (_isLocalPath(url)) {
          final uploaded = await storage.uploadRecipeImage(
            userId: user.id,
            filePath: url,
          );
          nextStepImageUrls.add(uploaded);
        } else {
          nextStepImageUrls.add(url);
        }
      }

      nextSteps.add(
        Step(
          index: step.index,
          instruction: step.instruction,
          timers: step.timers,
          videoTimestamp: step.videoTimestamp,
          imageUrls: nextStepImageUrls,
          videoUrl: step.videoUrl,
        ),
      );
    }

    // 3. Handle mainImageUrl (avoid duplicate upload if it's already in nextImageUrls)
    String? finalMainImageUrl = recipe.mainImageUrl;
    if (finalMainImageUrl != null && _isLocalPath(finalMainImageUrl)) {
      final indexInOriginal = recipe.imageUrls.indexOf(finalMainImageUrl);
      if (indexInOriginal != -1 && indexInOriginal < nextImageUrls.length) {
        finalMainImageUrl = nextImageUrls[indexInOriginal];
      } else {
        finalMainImageUrl = await storage.uploadRecipeImage(
          userId: user.id,
          filePath: finalMainImageUrl,
        );
      }
    }

    return recipe.copyWith(
      imageUrls: nextImageUrls,
      steps: nextSteps,
      mainImageUrl: finalMainImageUrl,
    );
  }

  bool _isLocalPath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    return !trimmed.startsWith('http') && !trimmed.startsWith('gs://');
  }

  /// Converts raw exceptions (including JS LegacyJavaScriptObject) into clean Dart strings.
  Exception _sanitizeError(Object e, StackTrace st, String context) {
    final message = e.toString();
    if (kDebugMode) {
      print('$context: $message');
      print(st);
    }
    return Exception(message);
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        final existing = await ref.read(getRecipeProvider)(id);

        // 1. Storage Cleanup: Delete all associated images
        final storage = ref.read(storageServiceProvider);
        final urls = {
          ...existing.imageUrls,
          if (existing.mainImageUrl != null) existing.mainImageUrl!,
          ...existing.steps.expand((s) => s.imageUrls),
        }.where((url) => url.startsWith('https://firebasestorage')).toList();

        if (urls.isNotEmpty) {
          unawaited(storage.deleteFiles(urls));
        }

        // 2. Firestore Cleanup
        await ref.read(deleteRecipeProvider)(id);
        return null;
      } catch (e, st) {
        throw _sanitizeError(e, st, 'FIRESTORE DELETE ERROR');
      }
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
      .where('sourceType', isNotEqualTo: 'imported') // ✅ Filter out imported recipes from personal list
      .orderBy('sourceType') // REQUIRED for isNotEqualTo queries in Firestore
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs
            .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
            .toList();
      });
});
