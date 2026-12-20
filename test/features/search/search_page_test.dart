import 'dart:io';
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:flutter_riverpod/legacy.dart';

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  testWidgets('SearchPage renders with Recipes, Lists, and Creators tabs', (
    tester,
  ) async {
    const mockUser = AppUser(
      id: 'user_1',
      email: 'user@slera.app',
      username: 'chef_slera',
      displayName: 'Chef Slera',
      subscriptionTier: SubscriptionTier.free,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(mockUser)),
          pantryLinesProvider.overrideWith((ref) => Stream.value([])),
          userProfilesProvider.overrideWith((ref) => <UserProfile>[]),
          personalizationProvider.overrideWith(
            () => MockPersonalizationNotifier(),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: SearchPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Search title and Tabs
    expect(find.text('Recipes'), findsAtLeast(1));
    expect(find.text('Lists'), findsOneWidget);
    expect(find.text('Creators'), findsOneWidget);

    // Verify advanced filter Settings button is present
    final filterButton = find.byTooltip('Filters');
    expect(filterButton, findsOneWidget);

    // Tap the filter button to open the filter bottom sheet
    await tester.tap(filterButton);
    await tester.pumpAndSettle();

    // Verify filter categories inside the Bottom Sheet
    expect(find.text('Filter Recipes'), findsOneWidget);
    expect(find.text('Difficulty'), findsOneWidget);
    expect(find.text('Max Cooking Time'), findsOneWidget);
    expect(find.text('Pantry Inventory Match'), findsOneWidget);
    expect(find.text('Hide recipes containing my allergens'), findsOneWidget);
  });

  testWidgets('SearchPage matches tokenized ingredient and hardware queries', (
    tester,
  ) async {
    const mockUser = AppUser(
      id: 'user_1',
      email: 'user@slera.app',
      username: 'chef_slera',
      displayName: 'Chef Slera',
      subscriptionTier: SubscriptionTier.free,
    );
    final recipes = [
      Recipe(
        id: 'r_airfryer',
        title: 'Crispy Chicken',
        description: 'Juicy weeknight dinner',
        authorId: 'u1',
        servings: 2,
        createdAt: DateTime(2026, 1, 2),
        originalLanguage: 'en',
        sourceType: 'manual',
        hardware: const ['Air Fryer'],
        ingredients: const [
          Ingredient(
            id: 'i1',
            name: 'Smoked Paprika',
            displayName: '1 tsp Smoked Paprika',
            quantity: 1,
            unit: 'tsp',
          ),
        ],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Cook in air fryer', timers: [600]),
        ],
      ),
      Recipe(
        id: 'r_notimer',
        title: 'Mystery Stew',
        description: 'No timer metadata',
        authorId: 'u1',
        servings: 2,
        createdAt: DateTime(2026, 1, 3),
        originalLanguage: 'en',
        sourceType: 'manual',
        ingredients: const [],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Simmer until done'),
        ],
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(mockUser)),
          pantryLinesProvider.overrideWith((ref) => Stream.value([])),
          userProfilesProvider.overrideWith((ref) => <UserProfile>[]),
          personalizationProvider.overrideWith(
            () => MockPersonalizationNotifier(),
          ),
          searchRecipesLoaderProvider.overrideWithValue(
            ({required String query, required Set<String> selectedTags}) async =>
                recipes,
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: SearchPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'paprika fryer');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Crispy Chicken'), findsOneWidget);
    expect(find.text('Mystery Stew'), findsNothing);
  });

  testWidgets('SearchPage shows error state before empty initial state', (
    tester,
  ) async {
    const mockUser = AppUser(
      id: 'user_1',
      email: 'user@slera.app',
      username: 'chef_slera',
      displayName: 'Chef Slera',
      subscriptionTier: SubscriptionTier.free,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => MockAuthNotifier(mockUser)),
          pantryLinesProvider.overrideWith((ref) => Stream.value([])),
          userProfilesProvider.overrideWith((ref) => <UserProfile>[]),
          personalizationProvider.overrideWith(
            () => MockPersonalizationNotifier(),
          ),
          searchRecipesLoaderProvider.overrideWithValue(
            ({required String query, required Set<String> selectedTags}) async =>
                throw Exception('boom'),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: SearchPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
  });
}
