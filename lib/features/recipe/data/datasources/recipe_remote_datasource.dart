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
    final doc = await firestore.collection('recipes').doc(id).get();

    if (!doc.exists) {
      throw Exception('Recipe not found');
    }

    return RecipeModel.fromMap(doc.id, doc.data()!);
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
