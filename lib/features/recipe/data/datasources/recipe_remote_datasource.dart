import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/recipe_model.dart';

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
    final allowedKeys = {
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
    };

    data.removeWhere((key, value) => !allowedKeys.contains(key));

    await doc.set(data);

    return doc.id;
  }

  @override
  Future<void> updateRecipe(RecipeModel recipe) async {
    await firestore.collection('recipes').doc(recipe.id).update(recipe.toMap());
  }

  @override
  Future<RecipeModel> getRecipe(String id) async {
    final parentId = id.contains('_var_') ? id.split('_var_').first : id;
    final doc = await firestore.collection('recipes').doc(parentId).get();

    if (!doc.exists) {
      throw Exception('Recipe not found');
    }

    final parent = RecipeModel.fromMap(doc.id, doc.data());

    if (id.contains('_var_')) {
      final varKey = id.split('_var_').last;
      if (parent.variations.containsKey(varKey)) {
        return parent.variations[varKey]! as RecipeModel;
      }
      // Fallback to parent if variation not found, or throw?
      // Let's throw for consistency with original behavior of doc fetch.
      throw Exception('Recipe variation not found');
    }

    return parent;
  }

  @override
  Future<RecipeModel?> findByUrl(String url) async {
    final snapshot = await firestore
        .collection('recipes')
        .where('sourceUrl', isEqualTo: url)
        .where('visibility', isEqualTo: 'public')
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final doc = snapshot.docs.first;
    return RecipeModel.fromMap(doc.id, doc.data());
  }

  @override
  Future<void> deleteRecipe(String id) async {
    await firestore.collection('recipes').doc(id).delete();
  }
}
