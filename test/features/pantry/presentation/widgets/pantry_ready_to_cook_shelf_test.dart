import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/widgets/subwidgets/pantry_ready_to_cook_shelf.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

void main() {
  group('PantryReadyToCookShelf Widget Tests', () {
    final now = DateTime.now();

    final testRecipe1 = Recipe(
      id: 'r1',
      title: 'Ayam Goreng Mentega',
      description: 'Lezat dan gurih',
      authorId: 'u1',
      sourceType: 'manual',
      originalLanguage: 'id',
      servings: 4,
      ingredients: const [
        Ingredient(id: 'i1', name: 'Ayam', displayName: 'Ayam', quantity: 500, unit: 'g'),
        Ingredient(id: 'i2', name: 'Mentega', displayName: 'Mentega', quantity: 2, unit: 'sdm'),
      ],
      steps: const [],
      createdAt: now,
    );

    final testRecipe2 = Recipe(
      id: 'r2',
      title: 'Sup Bayam Tahu',
      description: 'Segar bernutrisi',
      authorId: 'u1',
      sourceType: 'manual',
      originalLanguage: 'id',
      servings: 2,
      ingredients: const [
        Ingredient(id: 'i3', name: 'Bayam', displayName: 'Bayam', quantity: 1, unit: 'ikat'),
        Ingredient(id: 'i4', name: 'Tahu Putih', displayName: 'Tahu Putih', quantity: 2, unit: 'pcs'),
        Ingredient(id: 'i5', name: 'Bawang Putih', displayName: 'Bawang Putih', quantity: 2, unit: 'siung'),
      ],
      steps: const [],
      createdAt: now,
    );

    final decayingPantryLine = PantryLine(
      id: 'p_spinach',
      householdId: 'h1',
      ingredientId: 'spinach',
      displayName: 'Bayam',
      quantityValue: 1,
      quantityUnit: 'ikat',
      unitFamily: UnitFamily.count,
      quantityConfidence: 0.5,
      identityConfidence: 1.0,
      lastEventAt: now,
      lastUpdatedAt: now,
    );

    testWidgets('renders PantryReadyToCookShelf with 100% match, missing item, and zero-waste badges', (tester) async {
      final mockMatches = [
        PantryRecipeMatch(
          recipe: testRecipe1,
          matchPercentage: 100.0,
          missingIngredients: const [],
          rescuedIngredients: const [],
        ),
        PantryRecipeMatch(
          recipe: testRecipe2,
          matchPercentage: 66.6,
          missingIngredients: const [
            Ingredient(id: 'i5', name: 'Bawang Putih', displayName: 'Bawang Putih', quantity: 2, unit: 'siung'),
          ],
          rescuedIngredients: [decayingPantryLine],
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pantryMatchedRecipesProvider.overrideWithValue(mockMatches),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            theme: ThemeData.light().copyWith(
              extensions: const [AppThemeExtension.light],
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: PantryReadyToCookShelf(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Shelf Header
      expect(find.text('Siap Masak Hari Ini'), findsOneWidget);
      expect(find.text('2 Resep'), findsOneWidget);

      // Verify Card 1 (100% Match)
      expect(find.text('Ayam Goreng Mentega'), findsOneWidget);
      expect(find.text('100% Siap Masak'), findsOneWidget);
      expect(find.text('4 porsi'), findsOneWidget);

      // Verify Card 2 (Missing 1 ingredient + Zero-Waste Rescue)
      expect(find.text('Sup Bayam Tahu'), findsOneWidget);
      expect(find.text('Kurang 1'), findsOneWidget);
      expect(find.text('Selamatkan Bayam'), findsOneWidget);
      expect(find.text('+ Belanja Bawang Putih'), findsOneWidget);
      expect(find.text('2 porsi'), findsOneWidget);

      // Verify Cook Now button
      expect(find.text('Mulai Masak'), findsNWidgets(2));
    });

    testWidgets('hides PantryReadyToCookShelf when no recipes match', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pantryMatchedRecipesProvider.overrideWithValue(const []),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            theme: ThemeData.light().copyWith(
              extensions: const [AppThemeExtension.light],
            ),
            home: const Scaffold(
              body: PantryReadyToCookShelf(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Shelf should return SizedBox.shrink()
      expect(find.text('Siap Masak Hari Ini'), findsNothing);
    });
  });
}
