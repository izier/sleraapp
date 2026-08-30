import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/domain/entities/meal_prep_session.dart';
import 'package:slera/features/cooking/domain/services/meal_prep_order_synthesizer.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';

void main() {
  final now = DateTime(2026, 8, 15);

  final recipeChickenCurry = Recipe(
    id: 'rec_chicken_curry',
    title: 'Chicken Curry',
    description: 'Aromatic chicken curry',
    authorId: 'chef_1',
    servings: 2,
    createdAt: now,
    originalLanguage: 'en',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'i1',
        name: 'chicken breast',
        displayName: '300g Chicken Breast',
        quantity: 300,
        unit: 'g',
      ),
      Ingredient(
        id: 'i2',
        name: 'garlic',
        displayName: '4 cloves Garlic',
        quantity: 4,
        unit: 'cloves',
      ),
      Ingredient(
        id: 'i3',
        name: 'onion',
        displayName: '1 Onion',
        quantity: 1,
        unit: 'pcs',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Marinate the chicken with turmeric and salt',
      ),
      Step(
        index: 1,
        instruction: 'Sauté chopped garlic and onion until golden',
      ),
      Step(
        index: 2,
        instruction: 'Add coconut milk and simmer for 25 minutes',
        timers: [1500], // 25 min -> long cook
      ),
    ],
  );

  final recipeRoastedVeggies = Recipe(
    id: 'rec_roasted_veggies',
    title: 'Roasted Vegetables',
    description: 'Crispy oven roasted vegetables',
    authorId: 'chef_1',
    servings: 2,
    createdAt: now,
    originalLanguage: 'en',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'v1',
        name: 'garlic',
        displayName: '6 cloves Garlic',
        quantity: 6,
        unit: 'cloves',
      ),
      Ingredient(
        id: 'v2',
        name: 'broccoli',
        displayName: '200g Broccoli',
        quantity: 200,
        unit: 'g',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Preheat oven to 200C and bake vegetables for 20 minutes',
        timers: [1200], // 20 min -> long cook
      ),
      Step(
        index: 1,
        instruction: 'Toss roasted veggies with olive oil and serve',
      ),
    ],
  );

  group('MealPrepOrderSynthesizer Tests', () {
    test('synthesizes multi-recipe batch session with scaled ingredients', () {
      final session = MealPrepOrderSynthesizer.synthesize(
        recipes: [recipeChickenCurry, recipeRoastedVeggies],
        customTargetServings: {
          'rec_chicken_curry': 4, // 2x multiplier
          'rec_roasted_veggies': 6, // 3x multiplier
        },
        isIndonesian: false,
      );

      expect(session.recipes.length, equals(2));

      final curryBatch = session.recipes.firstWhere((r) => r.recipe.id == 'rec_chicken_curry');
      expect(curryBatch.multiplier, equals(2.0));
      expect(curryBatch.targetServings, equals(4));

      final scaledChicken = curryBatch.scaledIngredients.firstWhere((i) => i.name == 'chicken breast');
      expect(scaledChicken.quantity, equals(600.0)); // 300g * 2 = 600g

      final veggiesBatch = session.recipes.firstWhere((r) => r.recipe.id == 'rec_roasted_veggies');
      expect(veggiesBatch.multiplier, equals(3.0));
    });

    test('consolidates shared aromatics in Phase 1 (Mise en Place)', () {
      final session = MealPrepOrderSynthesizer.synthesize(
        recipes: [recipeChickenCurry, recipeRoastedVeggies],
        customTargetServings: {
          'rec_chicken_curry': 4, // 4 cloves * 2x = 8 cloves
          'rec_roasted_veggies': 4, // 6 cloves * 2x = 12 cloves
        },
        isIndonesian: false,
      );

      final miseEnPlaceTasks = session.getTasksForPhase(MealPrepPhaseType.miseEnPlace);
      expect(miseEnPlaceTasks.isNotEmpty, isTrue);

      final sharedAromatics = miseEnPlaceTasks.firstWhere(
        (t) => t.title.contains('Consolidated Aromatics'),
      );
      expect(sharedAromatics.instruction, contains('Garlic'));
      expect(sharedAromatics.sourceRecipeTitles, containsAll(['Chicken Curry', 'Roasted Vegetables']));
    });

    test('assigns steps into correct parallel phases (Marinate, Long Cook, Active, Portion)', () {
      final session = MealPrepOrderSynthesizer.synthesize(
        recipes: [recipeChickenCurry, recipeRoastedVeggies],
        isIndonesian: false,
      );

      // Phase 2: Marinate
      final marinateTasks = session.getTasksForPhase(MealPrepPhaseType.marinateAndSeason);
      expect(marinateTasks.any((t) => t.instruction.contains('Marinate the chicken')), isTrue);

      // Phase 3: Long Cook / Oven
      final longCookTasks = session.getTasksForPhase(MealPrepPhaseType.longCookKickoff);
      expect(longCookTasks.any((t) => t.instruction.contains('Preheat oven') || t.instruction.contains('simmer for')), isTrue);

      // Phase 5: Portion & Storage
      final portionTasks = session.getTasksForPhase(MealPrepPhaseType.portionAndStore);
      expect(portionTasks.any((t) => t.instruction.contains('cool to room temperature')), isTrue);
      expect(portionTasks.any((t) => t.title.contains('Divide into') || t.instruction.contains('distribute')), isTrue);
    });

    test('generates recipe-specific storage guidelines', () {
      final session = MealPrepOrderSynthesizer.synthesize(
        recipes: [recipeChickenCurry, recipeRoastedVeggies],
        isIndonesian: false,
      );

      expect(session.storageGuidelines.length, equals(2));

      final curryGuide = session.storageGuidelines.firstWhere((g) => g.recipeTitle == 'Chicken Curry');
      expect(curryGuide.fridgeShelfLifeDays, equals(5)); // Curry / Stew = 5 days
      expect(curryGuide.freezerShelfLifeMonths, equals(4));
    });
  });
}
