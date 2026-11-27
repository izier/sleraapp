import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/home/presentation/providers/home_filter_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/l10n/app_localizations_en.dart';
import 'package:slera/l10n/app_localizations_id.dart';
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
    testWidgets('renders core culinary quick actions', (tester) async {
      var callbackCalled = false;

      await tester.pumpWidget(
        _wrapTestWidget(
          HomeQuickActionBar(onReadyToCookTap: () => callbackCalled = true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ready to Cook'), findsOneWidget);
      expect(find.text('AI Recipe'), findsOneWidget);
      expect(find.text('Meal Plan'), findsOneWidget);
      expect(find.text('Slera Bites'), findsNothing);
      expect(find.text('Slera Market Radar'), findsNothing);

      // Tap Ready to Cook
      await tester.tap(find.text('Ready to Cook'));
      await tester.pumpAndSettle();

      expect(callbackCalled, isTrue);
    });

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

  group('Home positioning & Recipe Box shelf', () {
    test('localizes Kitchen OS & Your Cook Log / Friends Plates copy in EN and ID', () {
      final en = AppLocalizationsEn();
      final id = AppLocalizationsId();

      expect(en.homeSocialSectionTitle, "Your Cook Log & Friends' Plates");
      expect(en.homeFeedForYou, 'Cook Log');
      expect(en.homeFeedFollowing, "Friends' Plates");
      expect(en.homeSavedLibraryTitle, 'Your Recipe Box');

      expect(id.homeSocialSectionTitle, 'Jurnal Masak & Sajian Teman');
      expect(id.homeFeedForYou, 'Jurnal Masak');
      expect(id.homeFeedFollowing, 'Sajian Teman');
      expect(id.homeSavedLibraryTitle, 'Kotak Resep Anda');
    });

    test('homeSavedAndImportedRecipesProvider deduplicates saved, authored, and imported recipes', () async {
      Recipe makeRecipe(String id, DateTime createdAt, {String sourceType = 'user'}) {
        return Recipe(
          id: id,
          title: 'Recipe $id',
          description: '',
          authorId: 'u1',
          sourceType: sourceType,
          originalLanguage: 'en',
          servings: 2,
          ingredients: const [],
          steps: const [],
          createdAt: createdAt,
        );
      }

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => _StaticAuthNotifier(
              const AppUser(id: 'u1', email: 'u1@slera.app'),
            ),
          ),
          userImportedRecipesProvider('u1').overrideWith(
            (ref) => Stream.value([
              makeRecipe(
                'rec_imp',
                DateTime.utc(2026, 11, 25),
                sourceType: 'imported',
              ),
            ]),
          ),
          userRecipesProvider('u1').overrideWith(
            (ref) => Stream.value([
              makeRecipe('rec_auth', DateTime.utc(2026, 11, 24)),
            ]),
          ),
          savedRecipesProvider.overrideWith(
            (ref) => Stream.value([
              makeRecipe('rec_auth', DateTime.utc(2026, 11, 24)),
              makeRecipe('rec_saved', DateTime.utc(2026, 11, 26)),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(homeSavedAndImportedRecipesProvider, (_, _) {});
      addTearDown(sub.close);

      await Future.wait([
        container.read(userImportedRecipesProvider('u1').future),
        container.read(userRecipesProvider('u1').future),
        container.read(savedRecipesProvider.future),
      ]);
      await Future<void>.delayed(Duration.zero);

      final state = container.read(homeSavedAndImportedRecipesProvider);
      final list = state.asData!.value;
      expect(list.map((r) => r.id).toList(), [
        'rec_saved',
        'rec_imp',
        'rec_auth',
      ]);
    });

    test('homeSavedAndImportedRecipesProvider stays AsyncLoading when streams are partially loaded and empty', () async {
      final savedController = StreamController<List<Recipe>>();
      final authoredController = StreamController<List<Recipe>>();
      final importedController = StreamController<List<Recipe>>();
      addTearDown(() async {
        await savedController.close();
        await authoredController.close();
        await importedController.close();
      });

      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => _StaticAuthNotifier(
              const AppUser(id: 'u1', email: 'u1@slera.app'),
            ),
          ),
          savedRecipesProvider.overrideWith((ref) => savedController.stream),
          userRecipesProvider('u1').overrideWith(
            (ref) => authoredController.stream,
          ),
          userImportedRecipesProvider('u1').overrideWith(
            (ref) => importedController.stream,
          ),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(homeSavedAndImportedRecipesProvider, (_, _) {});
      addTearDown(sub.close);

      // Saved stream resolves empty while authored & imported are still loading
      savedController.add(const []);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(homeSavedAndImportedRecipesProvider).isLoading,
        isTrue,
      );

      // Authored resolves empty while imported is still loading
      authoredController.add(const []);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(homeSavedAndImportedRecipesProvider).isLoading,
        isTrue,
      );

      // All resolved -> transitions to AsyncData([])
      importedController.add(const []);
      await Future<void>.delayed(Duration.zero);
      final finalState = container.read(homeSavedAndImportedRecipesProvider);
      expect(finalState.isLoading, isFalse);
      expect(finalState.asData?.value, isEmpty);
    });
  });
}

class _StaticAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _StaticAuthNotifier(AppUser user) : super(AsyncData(user));
}
