import 'package:material_ui/material_ui.dart' hide Step;
import 'package:slera/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/presentation/widgets/meal_prep_scheduler_sheet.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';

void main() {
  final now = DateTime(2026, 8, 15);

  final testRecipeA = Recipe(
    id: 'rec_a',
    title: 'Chicken Curry',
    description: 'Aromatic curry',
    authorId: 'chef_1',
    servings: 2,
    createdAt: now,
    originalLanguage: 'en',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'i1',
        name: 'chicken',
        displayName: '300g Chicken',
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
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Marinate chicken with spices',
      ),
      Step(
        index: 1,
        instruction: 'Simmer curry for 20 minutes',
        timers: [1200],
      ),
    ],
  );

  final testRecipeB = Recipe(
    id: 'rec_b',
    title: 'Steamed Rice',
    description: 'Fluffy white rice',
    authorId: 'chef_1',
    servings: 2,
    createdAt: now,
    originalLanguage: 'en',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'r1',
        name: 'rice',
        displayName: '200g Rice',
        quantity: 200,
        unit: 'g',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Rinse rice and cook in rice cooker',
        timers: [1500],
      ),
    ],
  );

  testWidgets('MealPrepSchedulerSheet renders timeline with 5 phases and multi-recipe header', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: MealPrepSchedulerSheet(
              initialRecipes: [testRecipeA, testRecipeB],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify header summary
    expect(find.textContaining('Recipes Batching'), findsOneWidget);
    expect(find.text('Chicken Curry'), findsWidgets);
    expect(find.text('Steamed Rice'), findsWidgets);

    // Verify tabs
    expect(find.text('Prep Timeline'), findsOneWidget);
    expect(find.text('Combined Grocery'), findsOneWidget);
    expect(find.text('Storage & Reheat'), findsOneWidget);

    // Verify phases rendered
    expect(find.text('Phase 1: Chopping & Mise en Place'), findsOneWidget);
    expect(find.text('Phase 2: Marinating & Protein Prep'), findsOneWidget);
  });

  testWidgets('MealPrepSchedulerSheet switches to Combined Grocery and Storage tabs', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: MealPrepSchedulerSheet(
              initialRecipes: [testRecipeA, testRecipeB],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap Combined Grocery tab
    await tester.tap(find.text('Combined Grocery'));
    await tester.pumpAndSettle();

    expect(find.text('chicken'), findsOneWidget);
    expect(find.text('garlic'), findsOneWidget);
    expect(find.text('rice'), findsOneWidget);

    // Tap Storage & Reheat tab
    await tester.tap(find.text('Storage & Reheat'));
    await tester.pumpAndSettle();

    expect(find.text('Fridge: 5 days'), findsOneWidget);
    expect(find.text('Fridge: 4 days'), findsOneWidget);
  });
}
