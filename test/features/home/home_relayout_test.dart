import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/features/home/presentation/providers/home_filter_provider.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/features/home/presentation/widgets/home_daily_focus_card.dart';
import 'package:slera/features/home/presentation/widgets/home_kitchen_pulse_strip.dart';
import 'package:slera/features/home/presentation/widgets/home_quick_action_bar.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

Widget _wrapTestWidget(Widget child, {List<dynamic> overrides = const []}) {
  return ProviderScope(
    overrides: overrides.cast(),
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('HomeQuickActionBar', () {
    testWidgets('renders all 4 culinary quick actions', (tester) async {
      var callbackCalled = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          HomeQuickActionBar(onReadyToCookTap: () => callbackCalled = true),
          overrides: [
            isFeatureGloballyEnabledProvider(
              AppFeature.bitesVideoFeed,
            ).overrideWithValue(true),
            isFeatureGloballyEnabledProvider(
              AppFeature.marketRadarTrends,
            ).overrideWithValue(true),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ready to Cook'), findsOneWidget);
      expect(find.text('AI Recipe'), findsOneWidget);
      expect(find.text('Meal Plan'), findsOneWidget);
      expect(find.text('Slera Bites'), findsOneWidget);
      expect(find.text('Slera Market Radar'), findsOneWidget);

      // Tap Ready to Cook
      await tester.tap(find.text('Ready to Cook'));
      await tester.pumpAndSettle();

      expect(callbackCalled, isTrue);
    });

    testWidgets(
      'hides Bites and Market Radar quick actions when globally disabled via Remote Config',
      (tester) async {
        await tester.pumpWidget(
          _wrapTestWidget(
            const HomeQuickActionBar(),
            overrides: [
              isFeatureGloballyEnabledProvider(
                AppFeature.bitesVideoFeed,
              ).overrideWithValue(false),
              isFeatureGloballyEnabledProvider(
                AppFeature.marketRadarTrends,
              ).overrideWithValue(false),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ready to Cook'), findsOneWidget);
        expect(find.text('AI Recipe'), findsOneWidget);
        expect(find.text('Meal Plan'), findsOneWidget);
        expect(find.text('Slera Bites'), findsNothing);
        expect(find.text('Slera Market Radar'), findsNothing);
      },
    );

    testWidgets('toggles filter state when tapping Ready to Cook', (
      tester,
    ) async {
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  capturedRef = ref;
                  return const HomeQuickActionBar();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedRef.read(homeFilterProvider), HomeFilter.all);

      await tester.tap(find.text('Ready to Cook'));
      await tester.pumpAndSettle();

      expect(capturedRef.read(homeFilterProvider), HomeFilter.zeroSpend);

      // Tapping again toggles back to all
      await tester.tap(find.text('Ready to Cook'));
      await tester.pumpAndSettle();

      expect(capturedRef.read(homeFilterProvider), HomeFilter.all);
    });
  });

  group('HomeKitchenPulseStrip', () {
    testWidgets('renders in-stock and to-buy counts accurately', (
      tester,
    ) async {
      final mockPantryLines = <PantryLine>[
        PantryLine(
          id: 'p1',
          householdId: 'h1',
          ingredientId: 'ing_1',
          displayName: 'Eggs',
          quantityValue: 6,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
        PantryLine(
          id: 'p2',
          householdId: 'h1',
          ingredientId: 'ing_2',
          displayName: 'Milk',
          quantityValue: 1,
          quantityUnit: 'L',
          unitFamily: UnitFamily.volume,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          expirationExpected: DateTime.now().add(const Duration(days: 1)),
          lastEventAt: DateTime.now(),
          lastUpdatedAt: DateTime.now(),
        ),
      ];

      final mockShoppingItems = <ShoppingListItem>[
        ShoppingListItem(
          id: 's1',
          name: 'Butter',
          quantity: '1 bar',
          category: 'Dairy',
          isChecked: false,
          pantrySynced: false,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      ];

      await tester.pumpWidget(
        _wrapTestWidget(
          const HomeKitchenPulseStrip(),
          overrides: [
            pantryLinesProvider.overrideWith(
              (ref) => Stream.value(mockPantryLines),
            ),
            shoppingListProvider.overrideWith(
              (ref) => Stream.value(mockShoppingItems),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 in pantry'), findsOneWidget);
      expect(find.text('1 to buy'), findsOneWidget);
      // Milk expires in 1 day, so expiring chip must appear
      expect(find.text('1 expiring soon'), findsOneWidget);
    });
  });

  group('HomeDailyFocusCard', () {
    testWidgets('renders nothing when no plans and no matches', (tester) async {
      await tester.pumpWidget(
        _wrapTestWidget(
          HomeDailyFocusCard(onExploreRecipes: () {}),
          overrides: [
            cookingPlansProvider.overrideWith((ref) => Stream.value([])),
            pantryLinesProvider.overrideWith((ref) => Stream.value([])),
            pantryMatchedRecipesProvider.overrideWithValue([]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("What's cooking today?"), findsNothing);
      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('renders ready-to-cook hero when ready recipe match exists', (
      tester,
    ) async {
      final sampleRecipe = Recipe(
        id: 'r1',
        title: 'Nasi Goreng Kampung',
        description: 'Traditional fried rice',
        authorId: 'chef_1',
        sourceType: 'manual',
        originalLanguage: 'en',
        servings: 2,
        ingredients: const [],
        steps: const [],
        createdAt: DateTime.now(),
      );

      final match = PantryRecipeMatch(
        recipe: sampleRecipe,
        matchPercentage: 1.0,
        missingIngredients: const [],
        rescuedIngredients: const [],
      );

      await tester.pumpWidget(
        _wrapTestWidget(
          HomeDailyFocusCard(onExploreRecipes: () {}),
          overrides: [
            cookingPlansProvider.overrideWith((ref) => Stream.value([])),
            pantryLinesProvider.overrideWith((ref) => Stream.value([])),
            pantryMatchedRecipesProvider.overrideWithValue([match]),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ready to Cook Tonight'), findsOneWidget);
      expect(find.text('All ingredients in stock'), findsOneWidget);
      expect(find.text('Nasi Goreng Kampung'), findsOneWidget);
      expect(find.text('Cook Now'), findsOneWidget);
    });
  });
}
