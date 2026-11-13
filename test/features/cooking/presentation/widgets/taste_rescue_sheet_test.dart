import 'package:material_ui/material_ui.dart' hide Step;
import 'package:slera/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/domain/entities/taste_rescue_item.dart';
import 'package:slera/features/cooking/presentation/widgets/taste_rescue_sheet.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';

void main() {
  final now = DateTime(2026, 8, 15);
  final testRecipe = Recipe(
    id: 'test_recipe_1',
    title: 'Beef Rendang',
    description: 'Slow-cooked rich beef rendang',
    authorId: 'user_1',
    servings: 4,
    createdAt: now,
    originalLanguage: 'id',
    sourceType: 'manual',
    ingredients: const [
      Ingredient(
        id: 'i1',
        name: 'beef',
        displayName: '500g Beef',
        quantity: 500,
        unit: 'g',
      ),
      Ingredient(
        id: 'i2',
        name: 'coconut milk',
        displayName: '400ml Coconut Milk',
        quantity: 400,
        unit: 'ml',
      ),
    ],
    steps: const [
      Step(
        index: 0,
        instruction: 'Sear the beef and aromatics until fragrant',
      ),
      Step(
        index: 1,
        instruction: 'Pour in coconut milk and simmer for 2 hours',
      ),
    ],
  );

  final testPantryLines = [
    PantryLine(
      id: 'line_lemon',
      householdId: 'h1',
      displayName: 'Fresh Lemon',
      quantityValue: 2,
      quantityUnit: 'pcs',
      unitFamily: UnitFamily.count,
      quantityConfidence: 0.9,
      identityConfidence: 0.9,
      ingredientId: 'lemon',
      lastEventAt: DateTime.now(),
      lastUpdatedAt: DateTime.now(),
    ),
    PantryLine(
      id: 'line_butter',
      householdId: 'h1',
      displayName: 'Unsalted Butter',
      quantityValue: 200,
      quantityUnit: 'g',
      unitFamily: UnitFamily.mass,
      quantityConfidence: 0.85,
      identityConfidence: 0.85,
      ingredientId: 'butter',
      lastEventAt: DateTime.now(),
      lastUpdatedAt: DateTime.now(),
    ),
  ];

  testWidgets('TasteRescueSheet renders category chips and instant solutions', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify header mode selector
    expect(find.text('Instant Fixes'), findsOneWidget);
    expect(find.text('Ask AI Chef'), findsOneWidget);

    // Verify chips
    expect(find.text('Too Salty'), findsOneWidget);
    expect(find.text('Too Spicy / Hot'), findsOneWidget);

    // Verify solutions for Too Salty
    expect(find.text('Add Fresh Acid (Lemon or Vinegar)'), findsOneWidget);
    expect(find.text('Quickest Fix'), findsOneWidget);

    // Verify pantry matching badge appears for lemon
    expect(find.text('In Your Pantry: Fresh Lemon'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet switches category when chip is tapped', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap 'Too Spicy / Hot' chip
    await tester.tap(find.text('Too Spicy / Hot'));
    await tester.pumpAndSettle();

    // Verify solutions for Too Spicy
    expect(find.text('Add Dairy or Casein Proteins'), findsOneWidget);
    expect(find.text('Balance with Sugar or Honey'), findsOneWidget);
  });

  testWidgets('TasteRescueSheet switches to AI Chef tab and renders input form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pantryLinesProvider.overrideWith((ref) => Stream.value(testPantryLines)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TasteRescueSheet(
              recipe: testRecipe,
              currentStepIndex: 0,
              initialProblem: TasteRescueProblem.tooSalty,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap Ask AI Chef
    await tester.tap(find.text('Ask AI Chef'));
    await tester.pumpAndSettle();

    // Verify text field and submit button
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Get AI Rescue Solution'), findsOneWidget);
  });
}
