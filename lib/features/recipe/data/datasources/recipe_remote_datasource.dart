import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/canonical_recipe_url.dart';
import '../models/recipe_model.dart';
import '../services/legacy_recipe_variation_id.dart';

abstract class RecipeRemoteDataSource {
  Future<String> createRecipe(RecipeModel recipe);
  Future<void> updateRecipe(RecipeModel recipe);
  Future<RecipeModel> getRecipe(String id);
  Future<RecipeModel?> findByUrl(String url);
  Future<void> deleteRecipe(String id);
}

class RecipeRemoteDataSourceImpl implements RecipeRemoteDataSource {
  RecipeRemoteDataSourceImpl(this.firestore);
  final FirebaseFirestore firestore;

  @override
  Future<String> createRecipe(RecipeModel recipe) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final doc = firestore.collection('recipes').doc();
    final data = recipe.toMap();

    // FORCE rule-compliant values for sensitive identity fields
    data['authorId'] = user.uid;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['id'] = doc.id;
    data['sourceType'] = recipe.sourceType == 'imported'
        ? 'imported'
        : 'manual';
    data['visibility'] = recipe.visibility;

    // Strict whitelist matching firestore.rules validRecipeCreate hasOnly list
    final filtered = filterCreatePayload(data);

    await doc.set(filtered);

    return doc.id;
  }

  @visibleForTesting
  static Map<String, dynamic> filterCreatePayload(Map<String, dynamic> data) {
    const allowedKeys = {
      'id',
      'title',
      'description',
      'ingredients',
      'steps',
      'authorId',
      'createdAt',
      'servings',
      'sourceType',
      'sourceUrl',
      'sourceAuthor',
      'originalLanguage',
      'tags',
      'imageUrls',
      'videoUrl',
      'mainImageUrl',
      'thumbnailUrl',
      'notes',
      'portionSize',
      'hardware',
      'originRegion',
      'translations',
      'variations',
      'titleLower',
      'searchTokens',
      'tagSlugs',
      'hardwareSlugs',
      'language',
      'visibility',
      'parentRecipeId',
      'variationKind',
      'goalKey',
      'generatedGoalSummary',
      'relationshipGrade',
      'relationshipReason',
      'inspiredByRecipeId',
      'inspiredByVariationRequest',
      'nutrition',
    };

    return Map<String, dynamic>.from(data)
      ..removeWhere((key, value) => !allowedKeys.contains(key));
  }

  @visibleForTesting
  static Map<String, dynamic> filterUpdatePayload(Map<String, dynamic> data) {
    const allowedKeys = {
      'id',
      'title',
      'description',
      'ingredients',
      'steps',
      'authorId',
      'servings',
      'sourceType',
      'sourceUrl',
      'sourceAuthor',
      'originalLanguage',
      'tags',
      'imageUrls',
      'videoUrl',
      'mainImageUrl',
      'thumbnailUrl',
      'notes',
      'portionSize',
      'hardware',
      'originRegion',
      'translations',
      'variations',
      'titleLower',
      'searchTokens',
      'tagSlugs',
      'hardwareSlugs',
      'language',
      'visibility',
      'parentRecipeId',
      'variationKind',
      'goalKey',
      'generatedGoalSummary',
      'relationshipGrade',
      'relationshipReason',
      'inspiredByRecipeId',
      'inspiredByVariationRequest',
      'nutrition',
    };

    return Map<String, dynamic>.from(data)
      ..removeWhere((key, value) => !allowedKeys.contains(key));
  }

  @visibleForTesting
  static Map<String, dynamic> buildUpdatePayload(RecipeModel recipe) {
    final filtered = filterUpdatePayload(recipe.toMap());
    if (recipe.nutrition == null) {
      filtered['nutrition'] = null;
    }
    return filtered;
  }

  @override
  Future<void> updateRecipe(RecipeModel recipe) async {
    final filtered = buildUpdatePayload(recipe);
    await firestore.collection('recipes').doc(recipe.id).update(filtered);
  }

  @override
  Future<RecipeModel> getRecipe(String id) async {
    final doc = await firestore.collection('recipes').doc(id).get();

    if (doc.exists) {
      return RecipeModel.fromMap(doc.id, doc.data());
    }

    final legacyVariationId = LegacyRecipeVariationId.parse(id);
    if (legacyVariationId == null) {
      throw Exception('Recipe not found');
    }

    final parentDoc = await firestore
        .collection('recipes')
        .doc(legacyVariationId.parentId)
        .get();

    if (!parentDoc.exists) {
      throw Exception('Recipe not found');
    }

    final parent = RecipeModel.fromMap(parentDoc.id, parentDoc.data());
    final variation = legacyRecipeVariationFromParent(
      parent: parent,
      variationId: legacyVariationId,
    );
    if (variation == null) {
      throw Exception('Recipe variation not found');
    }

    return variation;
  }

  @override
  Future<RecipeModel?> findByUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;

    final canonical = canonicalizeRecipeUrl(trimmed);
    final candidates = <String>[
      if (canonical != null && canonical.canonicalUrl.isNotEmpty)
        canonical.canonicalUrl,
      trimmed,
    ];
    final seen = <String>{};

    for (final candidate in candidates) {
      if (!seen.add(candidate)) continue;
      final snapshot = await firestore
          .collection('recipes')
          .where('sourceUrl', isEqualTo: candidate)
          .where('visibility', isEqualTo: 'public')
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        return RecipeModel.fromMap(doc.id, doc.data());
      }
    }

    return null;
  }

  @override
  Future<void> deleteRecipe(String id) async {
    await firestore.collection('recipes').doc(id).delete();
  }
}
