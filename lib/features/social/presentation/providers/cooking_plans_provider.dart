import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../meal_planning/data/models/meal_plan_entry_model.dart';
import '../../../meal_planning/domain/entities/meal_plan_entry.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';

class PlannedRecipe {
  PlannedRecipe({required this.recipe, required this.plan});
  final Recipe recipe;
  final MealPlanEntry plan;

  String get type => plan.type;
  DateTime get plannedAt => plan.plannedAt;
  int get servings => plan.servings;
  DateTime? get plannedFor => plan.plannedFor;
  bool get leftoversPlanned => plan.leftoversPlanned;
  int get leftoverServings => plan.leftoverServings;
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
          final plan = MealPlanEntryModel.fromMap(doc.id, data);

          final recipeDoc = await FirebaseFirestore.instance
              .collection('recipes')
              .doc(plan.recipeId)
              .get();
          if (recipeDoc.exists) {
            final recipe = await RecipeSocialStateHydrator.hydrate(
              recipe: RecipeModel.fromMap(
                recipeDoc.id,
                recipeDoc.data()!,
                currentUserId: user.id,
              ),
              userId: user.id,
            );
            plans.add(
              PlannedRecipe(
                recipe: recipe.copyWith(isPlanned: true),
                plan: plan,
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
            final recipe = await RecipeSocialStateHydrator.hydrate(
              recipe: RecipeModel.fromMap(
                recipeDoc.id,
                recipeDoc.data()!,
                currentUserId: user.id,
              ),
              userId: user.id,
            );
            recipes.add(recipe.copyWith(isSavedByMe: true));
          }
        }
        return recipes;
      });
});
