import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';

class PlannedRecipe {
  PlannedRecipe({
    required this.recipe,
    required this.type,
    required this.plannedAt,
  });
  final Recipe recipe;
  final String type; // 'cooking', 'active', 'asap', 'planned'
  final DateTime plannedAt;
}

final cookingPlansProvider = StreamProvider<List<PlannedRecipe>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
      .collection('cooking_plans')
      .orderBy('plannedAt', descending: true)
      .snapshots()
      .asyncMap((snapshot) async {
        final plans = <PlannedRecipe>[];
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final recipeId = data['recipeId'] as String;
          final type = data['type'] as String? ?? 'planned';
          final plannedAt =
              (data['plannedAt'] as Timestamp?)?.toDate() ?? DateTime.now();

          final recipeDoc = await FirebaseFirestore.instance
              .collection('recipes')
              .doc(recipeId)
              .get();
          if (recipeDoc.exists) {
            final recipe = RecipeModel.fromMap(
              recipeDoc.id,
              recipeDoc.data()!,
              currentUserId: user.id,
            );
            plans.add(
              PlannedRecipe(
                recipe: recipe.copyWith(isPlanned: true),
                type: type,
                plannedAt: plannedAt,
              ),
            );
          }
        }
        return plans;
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
          final recipeDoc = await FirebaseFirestore.instance
              .collection('recipes')
              .doc(recipeId)
              .get();
          if (recipeDoc.exists) {
            recipes.add(
              RecipeModel.fromMap(
                recipeDoc.id,
                recipeDoc.data()!,
                currentUserId: user.id,
              ),
            );
          }
        }
        return recipes;
      });
});
