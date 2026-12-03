import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../domain/entities/step.dart';
import '../../domain/usecases/create_recipe.dart';
import '../../domain/usecases/get_recipe.dart';
import '../../domain/usecases/update_recipe.dart';
import '../../domain/usecases/delete_recipe.dart';
import '../../domain/usecases/find_recipe_by_url.dart';
import '../../data/repositories/recipe_repository_impl.dart';
import '../../data/datasources/recipe_remote_datasource.dart';
import '../../data/models/recipe_model.dart';
import '../../data/services/legacy_recipe_variation_id.dart';
import '../../data/services/recipe_social_state_hydrator.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../services/offline/offline_recipe_cache_service.dart';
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

final recipeStreamProvider = StreamProvider.family<Recipe?, String>((ref, id) {
  final userId = ref.watch(currentUserIdProvider);
  final legacyVariationId = LegacyRecipeVariationId.parse(id);
  final offlineCache = ref.watch(offlineRecipeCacheServiceProvider);

  return FirebaseFirestore.instance
      .collection('recipes')
      .doc(id)
      .snapshots()
      .asyncMap((snapshot) async {
        RecipeModel? recipe;
        if (snapshot.exists) {
          recipe = RecipeModel.fromMap(
            snapshot.id,
            snapshot.data()!,
            currentUserId: userId,
          );
        } else if (legacyVariationId != null) {
          final parentSnapshot = await FirebaseFirestore.instance
              .collection('recipes')
              .doc(legacyVariationId.parentId)
              .get();
          final parentData = parentSnapshot.data();
          if (parentSnapshot.exists && parentData != null) {
            final parent = RecipeModel.fromMap(
              parentSnapshot.id,
              parentData,
              currentUserId: userId,
            );
            recipe = legacyRecipeVariationFromParent(
              parent: parent,
              variationId: legacyVariationId,
            );
          }
        }

        if (recipe == null) {
          return await offlineCache.getCachedRecipe(id);
        }

        final hydrated = await RecipeSocialStateHydrator.hydrate(
          recipe: recipe,
          userId: userId,
        );

        unawaited(offlineCache.cacheRecipe(hydrated));
        return hydrated;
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
        final parsed = recipe is RecipeModel
            ? RecipeModel.fromMap(
                recipe.id,
                recipe.toMap(),
                currentUserId: user?.id,
              )
            : recipe;
        return await RecipeSocialStateHydrator.hydrate(
          recipe: parsed,
          userId: user?.id,
        );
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
        final user = ref.read(authStateProvider).value;
        if (user == null) throw Exception('User not authenticated');

        // Ensure authorId is set to current user for new recipes
        final recipeWithAuthor =
            recipe.authorId.isEmpty || recipe.authorId == 'external_source'
            ? recipe.copyWith(authorId: user.id)
            : recipe;

        // 2. Upload media and create the recipe document
        final uploadedRecipe = await _uploadMedia(recipeWithAuthor);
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
        final results = await Future.wait<Object>([
          ref.read(getRecipeProvider)(recipe.id),
          _uploadMedia(recipe),
        ]);
        final existing = results[0] as Recipe;
        final uploadedRecipe = results[1] as Recipe;
        final deletedUrls = _findDeletedUrls(existing, uploadedRecipe);

        await ref.read(updateRecipeProvider)(uploadedRecipe);

        // Storage Cleanup: Delete removed images only after Firestore update succeeds
        if (deletedUrls.isNotEmpty) {
          final storage = ref.read(storageServiceProvider);
          unawaited(storage.deleteFiles(deletedUrls));
        }

        final offlineCache = ref.read(offlineRecipeCacheServiceProvider);
        if (await offlineCache.isCached(uploadedRecipe.id)) {
          unawaited(offlineCache.cacheRecipe(uploadedRecipe));
        }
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

    final rawMainImage = recipe.mainImageUrl;
    final mainMatchesOriginalIndex =
        rawMainImage != null && _isLocalPath(rawMainImage)
        ? recipe.imageUrls.indexOf(rawMainImage)
        : -1;
    final needsSeparateMainUpload =
        rawMainImage != null &&
        _isLocalPath(rawMainImage) &&
        mainMatchesOriginalIndex == -1;

    // Upload headline images, step images, and standalone main image concurrently
    final isPublicRecipe = recipe.visibility.trim().toLowerCase() == 'public';
    final headlineFuture = Future.wait(
      recipe.imageUrls.map((url) async {
        if (_isLocalPath(url)) {
          return storage.uploadRecipeImage(
            userId: user.id,
            filePath: url,
            isPublic: isPublicRecipe,
          );
        }
        return url.trim().isNotEmpty ? url : null;
      }),
    );

    final stepsFuture = Future.wait(
      recipe.steps.map((step) async {
        final nextStepImageUrls = await Future.wait(
          step.imageUrls.map((url) async {
            if (_isLocalPath(url)) {
              return storage.uploadRecipeImage(
                userId: user.id,
                filePath: url,
                isPublic: isPublicRecipe,
              );
            }
            return url;
          }),
        );
        return Step(
          index: step.index,
          instruction: step.instruction,
          timers: step.timers,
          videoTimestamp: step.videoTimestamp,
          videoEndTimestamp: step.videoEndTimestamp,
          imageUrls: nextStepImageUrls,
          videoUrls: step.videoUrls,
        );
      }),
    );

    final standaloneMainFuture = needsSeparateMainUpload
        ? storage.uploadRecipeImage(
            userId: user.id,
            filePath: rawMainImage,
            isPublic: isPublicRecipe,
          )
        : Future<String?>.value(rawMainImage);

    final results = await Future.wait<Object?>([
      headlineFuture,
      stepsFuture,
      standaloneMainFuture,
    ]);

    final uploadedHeadlines = results[0]! as List<String?>;
    final nextImageUrls = uploadedHeadlines.whereType<String>().toList();
    final nextSteps = results[1]! as List<Step>;
    String? finalMainImageUrl = results[2] as String?;

    if (mainMatchesOriginalIndex != -1 &&
        mainMatchesOriginalIndex < uploadedHeadlines.length) {
      finalMainImageUrl = uploadedHeadlines[mainMatchesOriginalIndex];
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
    Logger.error(context, e, st);
    return Exception(message);
  }

  Future<void> delete(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        final existing = await ref.read(getRecipeProvider)(id);
        final urls = {
          ...existing.imageUrls,
          if (existing.mainImageUrl != null) existing.mainImageUrl!,
          ...existing.steps.expand((s) => s.imageUrls),
        }.where((url) => url.startsWith('https://firebasestorage')).toList();

        // 1. Firestore Cleanup
        await ref.read(deleteRecipeProvider)(id);

        // 2. Evict from offline cache & clean up Storage after Firestore succeeds
        unawaited(
          ref.read(offlineRecipeCacheServiceProvider).removeCachedRecipe(id),
        );
        if (urls.isNotEmpty) {
          final storage = ref.read(storageServiceProvider);
          unawaited(storage.deleteFiles(urls));
        }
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
  final currentUserId = ref.watch(currentUserIdProvider);
  var query = FirebaseFirestore.instance
      .collection('recipes')
      .where('authorId', isEqualTo: userId)
      .where(
        'sourceType',
        isNotEqualTo: 'imported',
      ) // ✅ Filter out imported recipes from personal list
      .orderBy('sourceType'); // REQUIRED for isNotEqualTo queries in Firestore

  if (currentUserId != userId) {
    query = query.where('visibility', isEqualTo: 'public');
  }

  return query
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .asyncMap((snapshot) {
        final recipes = snapshot.docs
            .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
            .toList();
        return RecipeSocialStateHydrator.hydrateAll(
          recipes: recipes,
          userId: currentUserId,
        );
      });
});

final allSearchableRecipesProvider = StreamProvider<List<Recipe>>((ref) {
  final currentUserId = ref.watch(currentUserIdProvider);

  return FirebaseFirestore.instance
      .collection('recipes')
      .where('visibility', isEqualTo: 'public')
      .limit(60)
      .snapshots()
      .asyncMap((snapshot) async {
        final recipes = <Recipe>[];
        for (final doc in snapshot.docs) {
          final data = doc.data();
          recipes.add(RecipeModel.fromMap(doc.id, data));
        }
        return RecipeSocialStateHydrator.hydrateAll(
          recipes: recipes,
          userId: currentUserId,
        );
      });
});

/// Shared live stream of ratings for a recipe, sorted newest-first.
/// Avoids creating duplicate Firestore listeners on every widget rebuild.
final recipeRatingsProvider = StreamProvider.autoDispose
    .family<List<RecipeRating>, String>((ref, recipeId) {
      final cleanId = recipeId.trim();
      if (cleanId.isEmpty) return Stream.value(const <RecipeRating>[]);

      return FirebaseFirestore.instance
          .collection('recipe_ratings')
          .where('recipeId', isEqualTo: cleanId)
          .snapshots()
          .map((snapshot) {
            final ratings = snapshot.docs
                .map((doc) => RecipeRating.fromMap(doc.id, doc.data()))
                .toList();
            ratings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return ratings;
          });
    });
