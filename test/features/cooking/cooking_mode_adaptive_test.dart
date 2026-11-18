import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';

Recipe _buildSampleRecipe() {
  return Recipe(
    id: 'recipe-sheet-1',
    title: '#834 Oreo Goreng',
    description: 'Crispy fried snack',
    ingredients: const [
      Ingredient(
        id: 'ing-1',
        name: 'oreo',
        displayName: 'Oreo',
        quantity: 4,
        unit: 'pcs',
        ingredientId: 'oreo',
      ),
      Ingredient(
        id: 'ing-2',
        name: 'flour',
        displayName: 'Flour',
        quantity: 100,
        unit: 'g',
        ingredientId: 'flour',
      ),
    ],
    steps: const [
      recipe_step.Step(
        index: 0,
        instruction: 'Mix batter and fry',
        timers: [1800],
      ),
    ],
    authorId: 'user-1',
    createdAt: DateTime(2026, 1, 1),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
    visibility: 'public',
  );
}

UserPersonalization _buildPersonalization() {
  return const UserPersonalization(
    userId: 'user-1',
    region: 'Indonesia',
    unitSystem: 'Metric',
    quantityDisplayStyle: QuantityDisplayStyle.decimal,
    currency: 'IDR',
    householdSize: 1,
    householdAudience: [],
    appliances: [],
    shoppingHabits: [],
    preferredStores: [],
    dietaryPreferences: [],
    foodProhibitions: [],
    allergies: [],
    cuisinePreferences: [],
    primaryGoals: [],
    mealFocus: [],
    customTags: [],
    isComplete: true,
    wasSkipped: false,
    wasSeen: true,
  );
}

void main() {
  group('cookingUsesWideStationForWidth', () {
    test('keeps phone and medium widths in the sheet-based layout', () {
      expect(cookingUsesWideStationForWidth(320), isFalse);
      expect(cookingUsesWideStationForWidth(599), isFalse);
      expect(cookingUsesWideStationForWidth(839), isFalse);
    });

    test('uses the wide cooking station on expanded widths and above', () {
      expect(cookingUsesWideStationForWidth(840), isTrue);
      expect(cookingUsesWideStationForWidth(1200), isTrue);
    });
  });

  group('cookingCollapsedSheetFractionForHeight', () {
    test('keeps collapsed height >= 72px on typical and compact viewports', () {
      final standardFraction = cookingCollapsedSheetFractionForHeight(796);
      expect(standardFraction * 796, greaterThanOrEqualTo(71.5));

      final compactFraction = cookingCollapsedSheetFractionForHeight(560);
      expect(compactFraction * 560, closeTo(72.0, 0.5));

      expect(cookingCollapsedSheetFractionForHeight(0), equals(0.09));
    });
  });

  group('CookingIngredientsSheet', () {
    Future<void> pumpSheetAtSize(
      WidgetTester tester, {
      required Size size,
      TextScaler textScaler = TextScaler.noScaling,
    }) async {
      final recipe = _buildSampleRecipe();
      final session = RecipeCookingState(
        recipe: recipe,
        currentStepIndex: 0,
        updatedAt: DateTime(2026, 1, 1),
      );
      final scrollController = ScrollController();
      final sheetController = DraggableScrollableController();
      addTearDown(scrollController.dispose);
      addTearDown(sheetController.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appLightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MediaQuery(
              data: MediaQueryData(textScaler: textScaler),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: CookingIngredientsSheet(
                      recipeId: recipe.id,
                      session: session,
                      personalization: _buildPersonalization(),
                      languageCode: 'en',
                      scrollController: scrollController,
                      sheetController: sheetController,
                      onClose: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('does not overflow at collapsed 63.7px or 72px heights', (
      tester,
    ) async {
      await pumpSheetAtSize(tester, size: const Size(393, 63.7));
      expect(tester.takeException(), isNull);
      expect(find.text('Ingredients'), findsOneWidget);

      await pumpSheetAtSize(tester, size: const Size(393, 72));
      expect(tester.takeException(), isNull);
      expect(find.text('Ingredients'), findsOneWidget);
    });

    testWidgets('does not overflow under large text scaling or expanded size', (
      tester,
    ) async {
      await pumpSheetAtSize(
        tester,
        size: const Size(393, 72),
        textScaler: const TextScaler.linear(1.8),
      );
      expect(tester.takeException(), isNull);

      await pumpSheetAtSize(tester, size: const Size(393, 360));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Oreo'), findsOneWidget);
    });

    testWidgets('triggers onToggle when header chevron icon is tapped', (
      tester,
    ) async {
      final recipe = _buildSampleRecipe();
      final session = RecipeCookingState(
        recipe: recipe,
        currentStepIndex: 0,
        updatedAt: DateTime(2026, 1, 1),
      );
      final scrollController = ScrollController();
      final sheetController = DraggableScrollableController();
      addTearDown(scrollController.dispose);
      addTearDown(sheetController.dispose);
      var toggledCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: appLightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 393,
                  height: 72,
                  child: CookingIngredientsSheet(
                    recipeId: recipe.id,
                    session: session,
                    personalization: _buildPersonalization(),
                    languageCode: 'en',
                    scrollController: scrollController,
                    sheetController: sheetController,
                    onClose: () {},
                    onToggle: () => toggledCount++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final upChevron = find.byWidgetPredicate(
        (w) => w is AppIcon && w.iconPair == AppIcons.chevronUp,
      );
      expect(upChevron, findsOneWidget);
      await tester.tap(upChevron);
      await tester.pump();
      expect(toggledCount, 1);
    });
  });
}
