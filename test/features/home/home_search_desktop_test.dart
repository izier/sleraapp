import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/activity/presentation/providers/notification_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/collections/domain/entities/slera_collection.dart';
import 'package:slera/features/collections/presentation/providers/collections_provider.dart';
import 'package:slera/features/home/presentation/pages/home_page.dart';
import 'package:slera/features/home/presentation/widgets/recipe_card.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/shared/widgets/inputs/app_search_bar.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

class _MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _MockRecipeParserController extends RecipeParserController {
  @override
  Future<RecipeImportJob?> build() async => null;
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _sampleUser = AppUser(
  id: 'user_1',
  email: 'chef@slera.app',
  username: 'chef_slera',
  displayName: 'Chef Slera',
  subscriptionTier: SubscriptionTier.free,
);

Recipe _makeRecipe(
  String id, {
  String title = 'Nasi Goreng Kampung Spesial',
  List<Ingredient> ingredients = const [
    Ingredient(
      id: 'i1',
      name: 'Eggs',
      displayName: '2 Eggs',
      quantity: 2,
      unit: 'pcs',
    ),
  ],
  List<String> tags = const ['Quick', 'Budget', 'Halal'],
}) {
  return Recipe(
    id: id,
    title: title,
    description: 'Comforting homemade Indonesian classic',
    ingredients: ingredients,
    steps: const [
      recipe_step.Step(
        index: 0,
        instruction: 'Stir-fry over high heat.',
        timers: [300],
      ),
    ],
    authorId: 'chef_1',
    sourceAuthor: 'Chef Raka',
    createdAt: DateTime(2026, 2, 1),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
    visibility: 'public',
    ratingAverage: 4.9,
    ratingCount: 18,
    tags: tags,
  );
}

List<dynamic> _sharedOverrides({
  List<PantryLine> pantryLines = const [],
  List<PantryRecipeMatch> pantryMatches = const [],
  List<PlatePost> publicPlates = const [],
  List<SleraCollection> collections = const [],
  List<UserProfile> users = const [],
  List<Recipe> searchRecipes = const [],
}) {
  return [
    authStateProvider.overrideWith((ref) => _MockAuthNotifier(_sampleUser)),
    personalizationProvider.overrideWith(() => _MockPersonalizationNotifier()),
    recipeParserControllerProvider.overrideWith(
      () => _MockRecipeParserController(),
    ),
    pantryLinesProvider.overrideWith((ref) => Stream.value(pantryLines)),
    pantryMatchedRecipesProvider.overrideWithValue(pantryMatches),
    publicPlatesProvider.overrideWith((ref) async => publicPlates),
    followingPlatesProvider.overrideWith((ref) async => const <PlatePost>[]),
    followingRecipesProvider.overrideWith((ref) async => const <Recipe>[]),
    followingUserIdsProvider.overrideWith((ref) => Stream.value(const [])),
    isFeatureEnabledProvider(AppFeature.ads).overrideWithValue(false),
    blockedUsersProvider.overrideWith((ref) => Stream.value(const <String>{})),
    userSavedRecipeIdsProvider.overrideWith(
      (ref) => Stream.value(const <String>{}),
    ),
    isItemRepostedProvider.overrideWith((ref, id) => Stream.value(false)),
    userProfileProvider.overrideWith((ref, id) => Future.value(null)),
    followersCountProvider.overrideWith((ref, id) => Stream.value(42)),
    notificationsProvider.overrideWith((ref) => Stream.value(const [])),
    chatNotificationsProvider.overrideWith((ref) => Stream.value(const [])),
    unreadNotificationsCountProvider.overrideWithValue(0),
    unreadChatsCountProvider.overrideWithValue(0),
    allPublicCollectionsProvider.overrideWith(
      (ref) => Stream.value(collections),
    ),
    userProfilesProvider.overrideWith((ref) => users),
    searchRecipesLoaderProvider.overrideWithValue(
      ({required String query, required Set<String> selectedTags}) async =>
          searchRecipes,
    ),
  ];
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  group('RecipeCard gridLayout', () {
    testWidgets(
      'renders vertical grid card without overflow in EN and ID at narrow 3-col width',
      (tester) async {
        final recipe = _makeRecipe(
          'grid_1',
          title: 'Very Long Crispy Honey Garlic Chicken Rice Bowl Recipe',
        );

        for (final locale in const [Locale('en'), Locale('id')]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: _sharedOverrides().cast(),
              child: MaterialApp(
                locale: locale,
                theme: appLightTheme.copyWith(
                  extensions: [AppThemeExtension.light],
                ),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [Locale('en'), Locale('id')],
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 220,
                      child: RecipeCard(
                        recipe: recipe,
                        gridLayout: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.text('Very Long Crispy Honey Garlic Chicken Rice Bowl Recipe'),
            findsOneWidget,
          );
          expect(find.byType(AspectRatio), findsOneWidget);
          final aspectRatio = tester.widget<AspectRatio>(
            find.byType(AspectRatio),
          );
          expect(aspectRatio.aspectRatio, closeTo(16 / 10, 0.01));
          expect(find.text('4.9'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'standard RecipeCard adapts cleanly without overflow at 232px width inside 840px viewport',
      (tester) async {
        tester.view.physicalSize = const Size(840, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final recipe = _makeRecipe(
          'narrow_1',
          title: 'Spicy Honey Garlic Chicken Thighs with Sesame Glaze',
          tags: const ['Quick', 'Budget', 'Halal'],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _sharedOverrides().cast(),
            child: MaterialApp(
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en')],
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 232,
                    child: RecipeCard(recipe: recipe),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('4.9'), findsOneWidget);
        expect(
          find.text('Spicy Honey Garlic Chicken Thighs with Sesame Glaze'),
          findsOneWidget,
        );
      },
    );
  });

  group('HomePage desktop & mobile layouts', () {
    late List<PantryLine> pantryLines;
    late List<PantryRecipeMatch> pantryMatches;

    setUp(() {
      final now = DateTime.now();
      pantryLines = [
        PantryLine(
          id: 'p1',
          householdId: 'h1',
          ingredientId: 'eggs',
          displayName: 'Eggs',
          quantityValue: 6,
          quantityUnit: 'pcs',
          unitFamily: UnitFamily.count,
          quantityConfidence: 1.0,
          identityConfidence: 1.0,
          lastEventAt: now,
          lastUpdatedAt: now,
        ),
      ];
      final readyRecipe = _makeRecipe(
        'r_ready',
        title: 'Omelette Express',
        ingredients: const [
          Ingredient(
            id: 'i1',
            name: 'Eggs',
            displayName: '2 Eggs',
            quantity: 2,
            unit: 'pcs',
          ),
        ],
      );
      final nearMatchRecipe = _makeRecipe(
        'r_near',
        title: 'Truffle Scramble',
        ingredients: const [
          Ingredient(
            id: 'i1',
            name: 'Eggs',
            displayName: '2 Eggs',
            quantity: 2,
            unit: 'pcs',
          ),
          Ingredient(
            id: 'i2',
            name: 'Truffle Oil',
            displayName: '1 tsp Truffle Oil',
            quantity: 1,
            unit: 'tsp',
          ),
        ],
      );
      pantryMatches = [
        PantryRecipeMatch(
          recipe: readyRecipe,
          matchPercentage: 1.0,
          missingIngredients: const [],
          rescuedIngredients: const [],
        ),
        PantryRecipeMatch(
          recipe: nearMatchRecipe,
          matchPercentage: 0.5,
          missingIngredients: [nearMatchRecipe.ingredients[1]],
          rescuedIngredients: const [],
        ),
      ];
    });

    Future<GoRouter> pumpHomeAtSize(
      WidgetTester tester,
      Size size,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: RouteNames.home,
        routes: [
          GoRoute(
            path: RouteNames.home,
            builder: (context, state) => const HomePage(),
          ),
          GoRoute(
            path: RouteNames.kitchen,
            builder: (context, state) =>
                const Scaffold(body: Text('Kitchen Target')),
          ),
          GoRoute(
            path: RouteNames.search,
            builder: (context, state) => Scaffold(
              body: Text('Search Target: ${state.uri.queryParameters['tag']}'),
            ),
          ),
          GoRoute(
            path: RouteNames.recipeEditor,
            builder: (context, state) =>
                const Scaffold(body: Text('Recipe Editor Target')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _sharedOverrides(
            pantryLines: pantryLines,
            pantryMatches: pantryMatches,
          ).cast(),
          child: MaterialApp.router(
            routerConfig: router,
            theme: appLightTheme.copyWith(
              extensions: [AppThemeExtension.light],
            ),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('id')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets(
      'at 1440x900 renders 600px feed + 300px right sidebar, filters & navigates',
      (tester) async {
        await pumpHomeAtSize(tester, const Size(1440, 900));
        expect(tester.takeException(), isNull);

        // Unified pill SleraFloatingPillBar is present on desktop without mobile action buttons
        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.byTooltip('Create'), findsNothing);
        expect(find.byTooltip('Notifications'), findsNothing);
        expect(find.byTooltip('Chat'), findsNothing);

        // Compact desktop tabs + 600px feed column
        expect(find.text('For You'), findsOneWidget);
        expect(find.text('Following'), findsOneWidget);
        final feedScrollView = tester.getRect(find.byType(CustomScrollView));
        expect(
          feedScrollView.width,
          lessThanOrEqualTo(SleraBreakpoints.feedColumnMaxWidth + 0.1),
        );

        // Sticky Right Sidebar cards
        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Import Recipe'), findsOneWidget);
        expect(find.text('Create Recipe'), findsOneWidget);
        expect(find.text('New Post'), findsOneWidget);
        expect(find.text('Pantry Ready'), findsOneWidget);
        expect(find.text('Explore Tags'), findsOneWidget);

        // Live Pantry Ready counts (both filter strip and sidebar show Ready to Cook (1))
        expect(find.text('Ready to Cook (1)'), findsNWidgets(2));
        expect(find.text('Pantry Match (2)'), findsNWidgets(2));

        // Clicking Ready to Cook in the sidebar filters feed to ready-only
        final sidebarReady = find.text('Ready to Cook (1)').last;
        await tester.tap(sidebarReady);
        await tester.pumpAndSettle();
        expect(find.text('Omelette Express'), findsOneWidget);
        expect(find.text('Truffle Scramble'), findsNothing);

        // Clicking again restores all items
        await tester.tap(find.text('Ready to Cook (1)').last);
        await tester.pumpAndSettle();
        expect(find.text('Omelette Express'), findsOneWidget);
        expect(find.text('Truffle Scramble'), findsOneWidget);

        // Clicking an Explore Tag navigates to /search?tag=Quick
        await tester.tap(find.text('Quick').last);
        await tester.pumpAndSettle();
        expect(find.text('Search Target: Quick'), findsOneWidget);
      },
    );

    testWidgets(
      'at 900x800 renders centered 600px feed without right sidebar or mobile SliverAppBar',
      (tester) async {
        await pumpHomeAtSize(tester, const Size(900, 800));
        expect(tester.takeException(), isNull);

        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.text('Quick Actions'), findsNothing);
        expect(find.text('Explore Tags'), findsNothing);
        expect(find.text('For You'), findsOneWidget);
        expect(find.text('Following'), findsOneWidget);
        expect(find.text('Omelette Express'), findsOneWidget);

        final cardWidth = tester.getSize(find.byType(RecipeCard).first).width;
        expect(cardWidth, lessThanOrEqualTo(SleraBreakpoints.feedColumnMaxWidth));
      },
    );

    testWidgets(
      'at 390x844 preserves mobile SliverAppBar actions and hides desktop sidebar',
      (tester) async {
        await pumpHomeAtSize(tester, const Size(390, 844));
        expect(tester.takeException(), isNull);

        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.byTooltip('Create'), findsOneWidget);
        expect(find.byTooltip('Notifications'), findsOneWidget);
        expect(find.byTooltip('Chat'), findsOneWidget);
        expect(find.text('Quick Actions'), findsNothing);
        expect(find.text('Explore Tags'), findsNothing);
      },
    );
  });

  group('SearchPage desktop & mobile layouts', () {
    late List<Recipe> recipes;
    late List<SleraCollection> collections;
    late List<UserProfile> users;

    setUp(() {
      recipes = List.generate(
        4,
        (i) => _makeRecipe('sr_$i', title: 'Search Recipe ${i + 1}'),
      );
      collections = const [
        SleraCollection(
          id: 'c1',
          userId: 'u1',
          title: 'Weeknight Favorites',
          recipeIds: ['sr_0', 'sr_1'],
          visibility: 'public',
        ),
        SleraCollection(
          id: 'c2',
          userId: 'u1',
          title: 'Sunday Meal Prep',
          recipeIds: ['sr_2'],
          visibility: 'public',
        ),
        SleraCollection(
          id: 'c3',
          userId: 'u1',
          title: 'Indonesian Classics',
          recipeIds: ['sr_3'],
          visibility: 'public',
        ),
      ];
      users = const [
        UserProfile(
          id: 'u1',
          username: 'chef_andi',
          displayName: 'Chef Andi',
        ),
        UserProfile(
          id: 'u2',
          username: 'chef_budi',
          displayName: 'Chef Budi',
        ),
        UserProfile(
          id: 'u3',
          username: 'chef_citra',
          displayName: 'Chef Citra',
        ),
      ];
    });

    Future<void> pumpSearchAtSize(
      WidgetTester tester,
      Size size,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _sharedOverrides(
            searchRecipes: recipes,
            collections: collections,
            users: users,
          ).cast(),
          child: MaterialApp(
            theme: appLightTheme.copyWith(
              extensions: [AppThemeExtension.light],
            ),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('id')],
            home: const SearchPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'at 1440x900 renders desktop explore header, 560px search bar, 3-col recipes, 2-col collections and people',
      (tester) async {
        await pumpSearchAtSize(tester, const Size(1440, 900));
        expect(tester.takeException(), isNull);

        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.byType(AppSearchBar), findsOneWidget);
        expect(find.text('Search'), findsOneWidget);
        expect(find.text('Recipes'), findsAtLeastNWidgets(1));
        expect(find.text('Lists'), findsOneWidget);
        expect(find.text('People'), findsOneWidget);
        expect(find.text('Creators'), findsNothing);

        final searchBarWidth = tester.getSize(find.byType(AppSearchBar)).width;
        expect(
          searchBarWidth,
          lessThanOrEqualTo(SleraBreakpoints.searchBarMaxWidth + 0.1),
        );

        // 3-column RecipeCard(gridLayout: true)
        final recipeCards = find.byType(RecipeCard);
        expect(recipeCards, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          expect(tester.widget<RecipeCard>(recipeCards.at(i)).gridLayout, isTrue);
        }
        final top0 = tester.getTopLeft(recipeCards.at(0)).dy;
        final top1 = tester.getTopLeft(recipeCards.at(1)).dy;
        final top2 = tester.getTopLeft(recipeCards.at(2)).dy;
        final top3 = tester.getTopLeft(recipeCards.at(3)).dy;
        expect(top1, closeTo(top0, 1.0));
        expect(top2, closeTo(top0, 1.0));
        expect(top3, greaterThan(top0 + 40));

        // Switch to Lists (Collections) tab -> 2-column grid
        await tester.tap(find.text('Lists'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final col0Top = tester.getTopLeft(find.text('Weeknight Favorites')).dy;
        final col1Top = tester.getTopLeft(find.text('Sunday Meal Prep')).dy;
        final col2Top = tester.getTopLeft(find.text('Indonesian Classics')).dy;
        expect(col1Top, closeTo(col0Top, 1.0));
        expect(col2Top, greaterThan(col0Top + 40));

        // Enter query and switch to People tab -> 2-column grid
        await tester.enterText(find.byType(TextField), 'chef');
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        await tester.tap(find.text('People'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final user0Top = tester.getTopLeft(find.text('Chef Andi')).dy;
        final user1Top = tester.getTopLeft(find.text('Chef Budi')).dy;
        final user2Top = tester.getTopLeft(find.text('Chef Citra')).dy;
        expect(user1Top, closeTo(user0Top, 1.0));
        expect(user2Top, greaterThan(user0Top + 20));
      },
    );

    testWidgets(
      'at 840x800 renders 3-column RecipeCard(gridLayout: true) without overflow',
      (tester) async {
        await pumpSearchAtSize(tester, const Size(840, 800));
        expect(tester.takeException(), isNull);

        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.byType(AppSearchBar), findsOneWidget);
        expect(find.byType(SleraTabBar<int>), findsOneWidget);

        final recipeCards = find.byType(RecipeCard);
        expect(recipeCards, findsNWidgets(4));
        final top0 = tester.getTopLeft(recipeCards.at(0)).dy;
        final top1 = tester.getTopLeft(recipeCards.at(1)).dy;
        final top2 = tester.getTopLeft(recipeCards.at(2)).dy;
        final top3 = tester.getTopLeft(recipeCards.at(3)).dy;
        expect(top1, closeTo(top0, 1.0));
        expect(top2, closeTo(top0, 1.0));
        expect(top3, greaterThan(top0 + 40));
      },
    );

    testWidgets(
      'at 390x844 preserves mobile SliverAppBar.large, Creators tab, and 1-col horizontal RecipeCards',
      (tester) async {
        await pumpSearchAtSize(tester, const Size(390, 844));
        expect(tester.takeException(), isNull);

        expect(find.byType(SleraFloatingPillBar), findsOneWidget);
        expect(find.byType(AppSearchBar), findsOneWidget);
        expect(find.text('Creators'), findsOneWidget);
        expect(find.text('People'), findsNothing);

        final recipeCards = find.byType(RecipeCard);
        expect(recipeCards, findsAtLeastNWidgets(2));
        expect(
          tester.widget<RecipeCard>(recipeCards.first).gridLayout,
          isFalse,
        );
        final top0 = tester.getTopLeft(recipeCards.at(0)).dy;
        final top1 = tester.getTopLeft(recipeCards.at(1)).dy;
        expect(top1, greaterThan(top0 + 40));

        // Scroll down and confirm the single search bar remains pinned.
        await tester.drag(
          find.byType(NestedScrollView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AppSearchBar), findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(AppSearchBar)).dy,
          greaterThanOrEqualTo(0.0),
        );
      },
    );
  });
}
