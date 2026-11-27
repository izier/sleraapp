import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../recipe_parser/data/services/recipe_library_export_service.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';

enum HomeFilter { all, recipes, posts, zeroSpend, pantryOnly }

enum HomeFeedTab { forYou, following }

final homeFilterProvider = StateProvider<HomeFilter>((ref) => HomeFilter.all);

final homeFeedTabProvider = StateProvider<HomeFeedTab>(
  (ref) => HomeFeedTab.forYou,
);

/// Streams private/public recipes imported by [userId] (`sourceType == 'imported'`),
/// matching `firestore.indexes.json` `(authorId, sourceType, createdAt DESC)`.
final userImportedRecipesProvider = StreamProvider.autoDispose
    .family<List<Recipe>, String>((ref, userId) {
      final cleanId = userId.trim();
      if (cleanId.isEmpty) return Stream.value(const <Recipe>[]);

      return FirebaseFirestore.instance
          .collection('recipes')
          .where('authorId', isEqualTo: cleanId)
          .where('sourceType', isEqualTo: 'imported')
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => RecipeModel.fromMap(
                    doc.id,
                    doc.data(),
                    currentUserId: cleanId,
                  ),
                )
                .toList(growable: false),
          );
    });

/// Deduplicated personal Recipe Box combining saved bookmarks, authored
/// recipes, and privately imported recipes for the Home shelf and 1-tap backup.
final homeSavedAndImportedRecipesProvider =
    Provider.autoDispose<AsyncValue<List<Recipe>>>((ref) {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null || userId.isEmpty) {
        return const AsyncData(<Recipe>[]);
      }

      final savedAsync = ref.watch(savedRecipesProvider);
      final authoredAsync = ref.watch(userRecipesProvider(userId));
      final importedAsync = ref.watch(userImportedRecipesProvider(userId));

      final hasData =
          savedAsync.hasValue ||
          authoredAsync.hasValue ||
          importedAsync.hasValue;
      if (!hasData) {
        if (savedAsync.isLoading ||
            authoredAsync.isLoading ||
            importedAsync.isLoading) {
          return const AsyncLoading();
        }
        final error =
            savedAsync.error ?? authoredAsync.error ?? importedAsync.error;
        if (error != null) {
          return AsyncError(error, StackTrace.current);
        }
      }

      final merged = RecipeLibraryExportService.deduplicateRecipes([
        importedAsync.asData?.value ?? const <Recipe>[],
        authoredAsync.asData?.value ?? const <Recipe>[],
        savedAsync.asData?.value ?? const <Recipe>[],
      ]);
      if (merged.isEmpty &&
          (savedAsync.isLoading ||
              authoredAsync.isLoading ||
              importedAsync.isLoading)) {
        return const AsyncLoading();
      }
      merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return AsyncData(merged);
    });
