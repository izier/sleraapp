import 'package:cloud_firestore/cloud_firestore.dart';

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
    final doc = firestore.collection('recipes').doc();

    final data = recipe.toMap();
    data['id'] = doc.id;

    await doc.set(data);

    return doc.id; // ✅ REQUIRED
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
