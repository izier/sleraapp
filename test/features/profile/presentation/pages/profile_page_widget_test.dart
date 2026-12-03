import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/activity/presentation/providers/activity_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_economy_provider.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/profile/presentation/pages/profile_page.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/profile/presentation/widgets/kitchen_savings_card.dart';
import 'package:slera/features/profile/presentation/widgets/profile_header.dart';
import 'package:slera/features/profile/presentation/widgets/profile_reposts_tab.dart';
import 'package:slera/features/profile/presentation/widgets/profile_user_recipes_tab.dart';
import 'package:slera/features/collections/presentation/providers/collections_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';

class MockAppSettingsNotifier extends AppSettingsNotifier {
  @override
  AppSettingsState build() {
    return const AppSettingsState(
      themeMode: ThemeMode.light,
      locale: Locale('en'),
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: 'en',
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
}

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPersonalizationNotifier extends PersonalizationNotifier {
  MockPersonalizationNotifier([this.value]);
  final UserPersonalization? value;

  @override
  Future<UserPersonalization> build() async =>
      value ?? UserPersonalization.empty();
}

void main() {
  const sampleUser = AppUser(
    id: 'user-1',
    email: 'chef@slera.app',
    displayName: 'Chef Mario',
    username: 'chefmario',
    subscriptionTier: SubscriptionTier.pro,
    avatarUrl: 'https://example.com/avatar.jpg',
    bio: 'Passionate Italian chef in Jakarta',
    location: 'Jakarta, Indonesia',
    website: 'https://slera.app',
  );

  final sampleRecipes = [
    Recipe(
      id: 'rec-1',
      title: 'Spaghetti Carbonara',
      description: 'Classic Roman pasta dish',
      ingredients: const [],
      steps: const [],
      authorId: 'user-1',
      createdAt: DateTime.now(),
      servings: 2,
      sourceType: 'original',
      originalLanguage: 'en',
    ),
    Recipe(
      id: 'rec-2',
      title: 'Nasi Goreng Spesial',
      description: 'Indonesian fried rice with egg',
      ingredients: const [],
      steps: const [],
      authorId: 'user-1',
      createdAt: DateTime.now(),
      servings: 2,
      sourceType: 'original',
      originalLanguage: 'en',
    ),
  ];

  Widget createTestWidget({
    required AsyncValue<AppUser?> authState,
    List<Map<String, dynamic>> cookingHistory = const [],
    HouseholdPantryEconomy? pantryEconomy,
    UserPersonalization? personalization,
    Widget? home,
  }) {
    return ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => MockAppSettingsNotifier()),
        authStateProvider.overrideWith((ref) => MockAuthNotifier(authState)),
        personalizationProvider.overrideWith(
          () => MockPersonalizationNotifier(personalization),
        ),
        cookingHistoryProvider.overrideWith(
          (ref) => Stream.value(cookingHistory),
        ),
        pantryEconomyProvider.overrideWithValue(
          pantryEconomy ?? HouseholdPantryEconomy.empty(currency: 'USD'),
        ),
        userRecipesProvider(
          'user-1',
        ).overrideWith((ref) => Stream.value(sampleRecipes)),
        userPlatesProvider(
          (userId: 'user-1', includePrivate: true),
        ).overrideWith((ref) => Stream.value(const [])),
        savedRecipesProvider.overrideWith(
          (ref) => Stream.value([sampleRecipes.first]),
        ),
        userCollectionsProvider.overrideWith((ref) => Stream.value([])),
        userRepostsProvider('user-1').overrideWith((ref) => Stream.value([])),
        followersCountProvider(
          'user-1',
        ).overrideWith((ref) => Stream.value(128)),
        followingCountProvider(
          'user-1',
        ).overrideWith((ref) => Stream.value(42)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: home ?? const ProfilePage(),
      ),
    );
  }

  group('ProfilePage Widget Tests', () {
    testWidgets('renders guest sign-in prompt when user is null', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestWidget(authState: const AsyncValue.data(null)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsAtLeast(1));
      expect(find.text('Your Cooking Profile'), findsOneWidget);
      expect(find.text('Sign In / Create Account'), findsOneWidget);
    });

    testWidgets(
      'renders ProfileHeader, stats, and Recipes tab for authenticated user',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestWidget(authState: const AsyncValue.data(sampleUser)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProfileHeader), findsOneWidget);
        expect(find.byType(KitchenSavingsCard), findsNothing);
        expect(find.text('Edit profile'), findsOneWidget);
        final editButtonBox = tester.getSize(
          find.ancestor(
            of: find.text('Edit profile'),
            matching: find.byType(SleraButton),
          ).first,
        );
        expect(editButtonBox.width, greaterThan(400));
        expect(find.text('Chef Mario'), findsOneWidget);
        expect(find.text('@chefmario'), findsOneWidget);
        expect(find.text('Passionate Italian chef in Jakarta'), findsOneWidget);
        expect(find.text('128'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);

        expect(find.text('Recipes'), findsAtLeast(1));
        expect(find.text('Posts'), findsAtLeast(1));
        expect(find.text('Reposts'), findsAtLeast(1));
        expect(find.byTooltip('Saved'), findsOneWidget);

        expect(find.byType(UserRecipeListTab), findsOneWidget);
        expect(find.text('Spaghetti Carbonara'), findsOneWidget);
        expect(find.text('Nasi Goreng Spesial'), findsOneWidget);
      },
    );

    testWidgets(
      'KitchenSavingsCard shows estimated delivery savings when priced cooking history exists',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime.now();
        final economyWithRescues = HouseholdPantryEconomy(
          totalEstimatedValue: 40,
          totalItemCount: 3,
          rescuedValue: 12,
          rescuedServingsCount: 3,
          currency: 'USD',
          riceStaple: HouseholdPantryEconomy.empty().riceStaple,
          eggStaple: HouseholdPantryEconomy.empty().eggStaple,
          oilStaple: HouseholdPantryEconomy.empty().oilStaple,
        );

        await tester.pumpWidget(
          createTestWidget(
            home: const Scaffold(body: KitchenSavingsCard()),
            authState: const AsyncValue.data(sampleUser),
            personalization: UserPersonalization.empty().copyWith(
              region: 'USA',
              currency: 'USD',
            ),
            pantryEconomy: economyWithRescues,
            cookingHistory: [
              {
                'completedAt': now,
                'costTotal': 12.0,
                'costCurrency': 'USD',
                'costServings': 2,
              },
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Estimate'), findsOneWidget);
        expect(
          find.text(
            'This month: 1 meals cooked · 3 items rescued · Est. \$24.00 saved vs. delivery',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'KitchenSavingsCard degrades honestly without "\$0 saved" when no price data exists',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final now = DateTime.now();
        final economyWithRescues = HouseholdPantryEconomy(
          totalEstimatedValue: 0,
          totalItemCount: 2,
          rescuedValue: 0,
          rescuedServingsCount: 2,
          currency: 'USD',
          riceStaple: HouseholdPantryEconomy.empty().riceStaple,
          eggStaple: HouseholdPantryEconomy.empty().eggStaple,
          oilStaple: HouseholdPantryEconomy.empty().oilStaple,
        );

        await tester.pumpWidget(
          createTestWidget(
            home: const Scaffold(body: KitchenSavingsCard()),
            authState: const AsyncValue.data(sampleUser),
            personalization: UserPersonalization.empty().copyWith(
              region: 'USA',
              currency: 'USD',
            ),
            pantryEconomy: economyWithRescues,
            cookingHistory: [
              {'completedAt': now, 'costTotal': 0.0, 'costServings': 2},
              {'completedAt': now, 'costTotal': 0.0, 'costServings': 1},
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('\$0 saved'), findsNothing);
        expect(find.textContaining('0 saved'), findsNothing);
        expect(
          find.text('This month: 2 meals cooked · 2 items rescued'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Tap prices while shopping to estimate delivery savings.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('switches between Recipes and Reposts tabs', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        createTestWidget(authState: const AsyncValue.data(sampleUser)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recipes'), findsAtLeast(1));
      expect(find.text('Reposts'), findsAtLeast(1));

      await tester.tap(find.text('Reposts'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileRepostsTab), findsOneWidget);
    });

    testWidgets(
      'authenticated Profile AppBar shows create add button opening New Post / Import Recipe / Create Recipe sheet',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          createTestWidget(authState: const AsyncValue.data(sampleUser)),
        );
        await tester.pumpAndSettle();

        final addIcon = find.byWidgetPredicate(
          (w) => w is AppIcon && w.iconPair == AppIcons.add,
        );
        expect(addIcon, findsOneWidget);

        await tester.tap(addIcon);
        await tester.pumpAndSettle();

        expect(find.text('New Post'), findsOneWidget);
        expect(find.text('Import Recipe'), findsOneWidget);
        expect(find.text('Create Recipe'), findsOneWidget);
      },
    );
  });
}
