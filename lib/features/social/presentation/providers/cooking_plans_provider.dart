import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';

final cookingPlansProvider = StreamProvider<List<Recipe>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
      .collection('cooking_plans')
      .orderBy('plannedAt', descending: true)
      .snapshots()
      .asyncMap((snapshot) async {
        final recipes = <Recipe>[];
        for (final doc in snapshot.docs) {
          final recipeId = doc.data()['recipeId'] as String;
          final recipeDoc = await FirebaseFirestore.instance.collection('recipes').doc(recipeId).get();
          if (recipeDoc.exists) {
            final recipe = RecipeModel.fromMap(recipeDoc.id, recipeDoc.data()!, currentUserId: user.id);
            // We could wrap the recipe with the plan type metadata if needed, 
            // but for now we just use a custom property or filtering
            recipes.add(recipe.copyWith(isPlanned: true));
          }
        }
        return recipes;
      });
});

final savedRecipesProvider = StreamProvider<List<Recipe>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
      .collection('saved_recipes')
      .orderBy('savedAt', descending: true)
      .snapshots()
      .asyncMap((snapshot) async {
        final recipes = <Recipe>[];
        for (final doc in snapshot.docs) {
          final recipeId = doc.data()['recipeId'] as String;
          final recipeDoc = await FirebaseFirestore.instance.collection('recipes').doc(recipeId).get();
          if (recipeDoc.exists) {
            recipes.add(RecipeModel.fromMap(recipeDoc.id, recipeDoc.data()!, currentUserId: user.id));
          }
        }
        return recipes;
      });
});
