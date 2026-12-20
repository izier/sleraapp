// ignore_for_file: subtype_of_sealed_class

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/activity/presentation/pages/activity_page.dart';
import 'package:slera/features/activity/presentation/providers/activity_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/home/presentation/widgets/recipe_card.dart';
import 'package:slera/features/meal_planning/domain/entities/meal_plan_entry.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/social/presentation/providers/cooking_plans_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCookingNotifier extends StateNotifier<CookingState>
    with Fake
    implements CookingNotifier {
  _FakeCookingNotifier() : super(const CookingState());
}

class _FakeSocialActionsNotifier extends SocialActionsNotifier {
  int togglePlanCalls = 0;

  @override
  Future<void> togglePlan(
    String recipeId,
    bool currentlyPlanned, {
    String? type,
    DateTime? plannedFor,
    int servings = 1,
    bool leftoversPlanned = false,
    int leftoverServings = 0,
    List<String> assigneeIds = const [],
    double? budgetTarget,
    String? generatedShoppingGroupId,
    String shoppingGroupStatus = 'not_generated',
    String source = 'manual',
    Map<String, dynamic> trustSummary = const {},
  }) async {
    togglePlanCalls++;
  }
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => const UserPersonalization(
    userId: 'user-1',
    region: 'Indonesia',
    unitSystem: 'Metric',
    quantityDisplayStyle: QuantityDisplayStyle.decimal,
    currency: 'IDR',
    householdSize: 2,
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

const _sampleUser = AppUser(
  id: 'chef-1',
  email: 'chef@slera.app',
  displayName: 'Chef Slera',
  username: 'chefslera',
);

Recipe _sampleRecipe() => Recipe(
  id: 'act-recipe-1',
  title: 'Soto Ayam Lamongan',
  description: 'Turmeric chicken soup',
  ingredients: const [],
  steps: const [],
  authorId: 'chef-1',
  createdAt: DateTime(2026, 1, 1),
  servings: 2,
  sourceType: 'manual',
  originalLanguage: 'id',
  visibility: 'public',
  tags: const [],
);

Widget _buildActivityApp({
  required Locale locale,
  required ThemeData theme,
  AppUser? user = _sampleUser,
}) {
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => _FakeAuthNotifier(user)),
      shoppingHistoryProvider.overrideWith(
        (ref) => Stream.value(const <Map<String, dynamic>>[]),
      ),
      cookingHistoryProvider.overrideWith(
        (ref) => Stream.value(const <Map<String, dynamic>>[]),
      ),
      cookingPlansProvider.overrideWith(
        (ref) => Stream.value([
          PlannedRecipe(
            recipe: _sampleRecipe(),
            plan: MealPlanEntry(
              recipeId: 'act-recipe-1',
              type: 'dinner',
              plannedAt: DateTime(2026, 1, 1),
            ),
          ),
        ]),
      ),
      cookingProvider.overrideWith((ref) => _FakeCookingNotifier()),
      personalizationProvider.overrideWith(_FakePersonalizationNotifier.new),
    ],
    child: MaterialApp(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ActivityPage(),
    ),
  );
}

void main() {
  group('activityUsesSplitWorkspaceForWidth', () {
    test('keeps phone and medium widths in the tabbed activity layout', () {
      expect(activityUsesSplitWorkspaceForWidth(320), isFalse);
      expect(activityUsesSplitWorkspaceForWidth(599), isFalse);
      expect(activityUsesSplitWorkspaceForWidth(839), isFalse);
    });

    test('uses split activity workspace on expanded widths and above', () {
      expect(activityUsesSplitWorkspaceForWidth(840), isTrue);
      expect(activityUsesSplitWorkspaceForWidth(1200), isTrue);
    });
  });

  group('ActivityPage desktop split workspace & mobile preservation', () {
    final configs = [
      (
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'EN-Light',
      ),
      (
        locale: const Locale('en'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'EN-Dark',
      ),
      (
        locale: const Locale('id'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        label: 'ID-Light',
      ),
      (
        locale: const Locale('id'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        label: 'ID-Dark',
      ),
    ];

    for (final vp in const [
      (size: Size(840, 768), label: '840x768'),
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'renders bounded split workspace cards at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              _buildActivityApp(locale: cfg.locale, theme: cfg.theme),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final t = AppLocalizations.of(
              tester.element(find.byType(ActivityPage)),
            )!;
            expect(tester.takeException(), isNull);

            expect(find.text(t.unscheduledShelf), findsOneWidget);
            final shelfHeader = find.text(t.unscheduledShelf);
            final shelfCard = find
                .ancestor(of: shelfHeader, matching: find.byType(SleraCard))
                .first;
            final shelfRect = tester.getRect(shelfCard);

            if (vp.size.width >= 1024) {
              expect(shelfRect.width, closeTo(360.0, 1.0));
            } else {
              expect(shelfRect.width, lessThanOrEqualTo(360.0));
              expect(shelfRect.width, greaterThan(220.0));
            }

            final calendarCard = find
                .ancestor(
                  of: find.text(t.activity),
                  matching: find.byType(SleraCard),
                )
                .first;
            final calendarRect = tester.getRect(calendarCard);
            expect(calendarRect.right, lessThan(shelfRect.left));
            expect(
              shelfRect.right - calendarRect.left,
              lessThanOrEqualTo(SleraBreakpoints.workspaceMaxWidth),
            );
          },
        );
      }
    }

    testWidgets('preserves single-column layout on phone 390x844', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildActivityApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final t = AppLocalizations.of(
        tester.element(find.byType(ActivityPage)),
      )!;
      expect(tester.takeException(), isNull);
      expect(find.text(t.unscheduledShelf), findsNothing);
      expect(find.byType(SleraSliverAppBar), findsOneWidget);
    });

    testWidgets(
      'renders rated unscheduled recipe inside AppShell at 840x768 without overflow and dismisses modal from nested branch navigator',
      (tester) async {
        tester.view.physicalSize = const Size(840, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ratedRecipe = Recipe(
          id: 'rated-act-1',
          title: 'Soto Ayam Lamongan Spesial Kuah Kuning',
          description: 'Rich spiced chicken soup with koya',
          ingredients: const [],
          steps: const [],
          authorId: 'chef-1',
          createdAt: DateTime(2026, 1, 1),
          servings: 2,
          sourceType: 'manual',
          originalLanguage: 'id',
          visibility: 'public',
          ratingAverage: 4.9,
          ratingCount: 42,
          tags: const ['Dinner', 'Indonesian'],
        );
        final fakeSocial = _FakeSocialActionsNotifier();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(
                (ref) => _FakeAuthNotifier(_sampleUser),
              ),
              shoppingHistoryProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              cookingHistoryProvider.overrideWith(
                (ref) => Stream.value(const <Map<String, dynamic>>[]),
              ),
              cookingPlansProvider.overrideWith(
                (ref) => Stream.value([
                  PlannedRecipe(
                    recipe: ratedRecipe,
                    plan: MealPlanEntry(
                      recipeId: ratedRecipe.id,
                      type: 'dinner',
                      plannedAt: DateTime(2026, 1, 1),
                    ),
                  ),
                ]),
              ),
              cookingProvider.overrideWith((ref) => _FakeCookingNotifier()),
              personalizationProvider.overrideWith(
                _FakePersonalizationNotifier.new,
              ),
              pantryLinesProvider.overrideWith(
                (ref) => Stream.value(const <PantryLine>[]),
              ),
              pantryMatchIndexProvider.overrideWithValue(
                PantryMatchIndex.fromPantry(const []),
              ),
              userProfileProvider('chef-1').overrideWith(
                (ref) async => const UserProfile(
                  id: 'chef-1',
                  username: 'chefslera',
                  displayName: 'Chef Slera',
                ),
              ),
              userSavedRecipeIdsProvider.overrideWith(
                (ref) => Stream.value(const <String>{}),
              ),
              socialActionsProvider.overrideWith(() => fakeSocial),
            ],
            child: MaterialApp(
              theme: appLightTheme.copyWith(
                extensions: [AppThemeExtension.light],
              ),
              locale: const Locale('id'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) {
                  final t = AppLocalizations.of(context)!;
                  return AppShellNavigationFrame(
                    currentIndex: 2,
                    onTap: (_) {},
                    items: appShellNavigationItems(t: t, notificationCount: 0),
                    // Nested Navigator simulates StatefulShellBranch navigator
                    body: Navigator(
                      onGenerateRoute: (_) => MaterialPageRoute<void>(
                        builder: (_) => const ActivityPage(),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        final cardFinder = find.byType(RecipeCard);
        expect(cardFinder, findsOneWidget);
        expect(tester.getSize(cardFinder).width, lessThan(300.0));

        final moreBtn = find.descendant(
          of: cardFinder,
          matching: find.byType(SleraIconButton),
        );
        expect(moreBtn, findsOneWidget);
        await tester.tap(moreBtn);
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        final t = AppLocalizations.of(
          tester.element(find.byType(ActivityPage)),
        )!;
        await tester.tap(find.text(t.remove));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(fakeSocial.togglePlanCalls, 1);
        expect(find.byType(Dialog), findsNothing);
      },
    );
  });
}
