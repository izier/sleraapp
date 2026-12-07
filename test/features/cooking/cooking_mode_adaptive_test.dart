import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';
import 'package:slera/features/cooking/presentation/widgets/step_youtube_embed.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';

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
      expect(cookingUsesWideStationForWidth(390), isFalse);
      expect(cookingUsesWideStationForWidth(599), isFalse);
      expect(cookingUsesWideStationForWidth(768), isFalse);
      expect(cookingUsesWideStationForWidth(839), isFalse);
    });

    test('uses the wide cooking station on expanded widths and above', () {
      expect(cookingUsesWideStationForWidth(840), isTrue);
      expect(cookingUsesWideStationForWidth(1024), isTrue);
      expect(cookingUsesWideStationForWidth(1200), isTrue);
      expect(cookingUsesWideStationForWidth(1440), isTrue);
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
            localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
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
            localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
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

  group('CookingModePage pinned singular video, alarm interaction, and navigation', () {
    testWidgets(
      'keeps singular video pinned outside SingleChildScrollView, leaves Stop Alarm & scroll interactive during alarm, and does not crop Back button',
      (tester) async {
        tester.view.physicalSize = const Size(393, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final recipe = Recipe(
          id: 'recipe-video-alarm',
          title: 'Eggs & Rice',
          description: 'Quick bowl',
          ingredients: _buildSampleRecipe().ingredients,
          steps: const [
            recipe_step.Step(
              index: 0,
              instruction: 'Heat pan with oil.',
              timers: [60],
            ),
            recipe_step.Step(
              index: 1,
              instruction:
                  'Fry the eggs gently while stirring the sauce over medium low heat until glossy and thickened completely.',
              timers: [180],
            ),
          ],
          authorId: 'user-1',
          createdAt: DateTime(2026, 1, 1),
          servings: 1,
          sourceType: 'manual',
          videoUrl: 'https://www.instagram.com/reel/demoReelId/',
          originalLanguage: 'id',
          visibility: 'public',
        );

        final notifier = _FakeTestCookingNotifier(
          CookingState(
            activeRecipeId: recipe.id,
            sessions: {
              recipe.id: RecipeCookingState(
                recipe: recipe,
                currentStepIndex: 1,
                timers: const [
                  StepTimer(
                    id: 'timer-1',
                    duration: 180,
                    remaining: 0,
                    isRunning: false,
                  ),
                ],
                alarmActive: true,
                updatedAt: DateTime(2026, 1, 1),
              ),
            },
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
              cookingProvider.overrideWith((ref) => notifier),
              personalizationProvider.overrideWith(
                () => _FakePersonalizationNotifier(_buildPersonalization()),
              ),
            ],
            child: MaterialApp(
              theme: appLightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('id'),
              home: CookingPage(recipe: recipe),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);

        // 1. Pinned singular video lives outside the step SingleChildScrollView.
        expect(find.byType(StepVideoSync), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(StepVideoSync),
          ),
          findsNothing,
        );

        // 2. Back button ("Kembali" in Indonesian) renders without wrapping/cropping.
        final t = AppLocalizations.of(
          tester.element(find.byType(CookingPage)),
        )!;
        final backTextFinder = find.text(t.back);
        expect(backTextFinder, findsOneWidget);
        expect(tester.widget<Text>(backTextFinder).softWrap, isFalse);

        // 3. Alarm border does not swallow scroll gestures or Dismiss Alarm taps.
        final stepScrollFinder = find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView &&
              w.scrollDirection == Axis.vertical &&
              find
                  .descendant(
                    of: find.byWidget(w),
                    matching: find.textContaining('Fry the eggs'),
                  )
                  .evaluate()
                  .isNotEmpty,
        );
        expect(stepScrollFinder, findsOneWidget);
        await tester.drag(stepScrollFinder, const Offset(0, -80));
        await tester.pump();

        final stopAlarmFinder = find.text(t.dismissAlarm);
        expect(stopAlarmFinder, findsOneWidget);
        await tester.tap(stopAlarmFinder);
        await tester.pump();
        expect(notifier.dismissAlarmCount, 1);
      },
    );

    testWidgets(
      'preserves singular StepYouTubeEmbed element identity when toggling larger video',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final recipe = Recipe(
          id: 'recipe-video-state-1',
          title: 'Baba Ghanoush',
          description: 'Smoky roasted eggplant dip',
          ingredients: const [
            Ingredient(
              id: 'ing-1',
              name: 'eggplant',
              displayName: 'Eggplant',
              quantity: 2,
              unit: 'pcs',
              ingredientId: 'eggplant',
            ),
          ],
          steps: const [
            recipe_step.Step(
              index: 0,
              instruction: 'Roast the eggplants until soft.',
              timers: [60],
              videoTimestamp: 19,
            ),
          ],
          authorId: 'user-1',
          createdAt: DateTime(2026, 1, 1),
          servings: 2,
          sourceType: 'youtube',
          videoUrl: 'https://www.youtube.com/shorts/Pap9qlLcweI',
          originalLanguage: 'en',
          visibility: 'public',
        );

        final notifier = _FakeTestCookingNotifier(
          CookingState(
            activeRecipeId: recipe.id,
            sessions: {
              recipe.id: RecipeCookingState(
                recipe: recipe,
                currentStepIndex: 0,
                timers: const [],
                updatedAt: DateTime(2026, 1, 1),
              ),
            },
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
              cookingProvider.overrideWith((ref) => notifier),
              personalizationProvider.overrideWith(
                () => _FakePersonalizationNotifier(_buildPersonalization()),
              ),
            ],
            child: MaterialApp(
              theme: appLightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: CookingPage(recipe: recipe),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        final initialEmbedElement =
            tester.element(find.byType(StepYouTubeEmbed));
        final initialSyncState = tester.state<StepVideoSyncState>(
          find.byType(StepVideoSync),
        );
        final initialSize = tester.getSize(find.byType(StepYouTubeEmbed));

        final t = AppLocalizations.of(
          tester.element(find.byType(CookingPage)),
        )!;
        await tester.tap(find.text(t.cookingVideoExpandTooltip));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
        expect(
          tester.state<StepVideoSyncState>(find.byType(StepVideoSync)),
          same(initialSyncState),
        );
        expect(
          tester.getSize(find.byType(StepYouTubeEmbed)).height,
          greaterThan(initialSize.height),
        );

        await tester.tap(find.text(t.cookingVideoCollapseTooltip));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          tester.element(find.byType(StepYouTubeEmbed)),
          same(initialEmbedElement),
        );
        expect(
          tester.state<StepVideoSyncState>(find.byType(StepVideoSync)),
          same(initialSyncState),
        );
      },
    );
  });

  group('CookingPage mini (320x568) and large (1440x900) adaptive rendering', () {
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

    for (final cfg in configs) {
      testWidgets(
        'renders 320x568 isMini layout cleanly with overflow menu (${cfg.label})',
        (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          expect(SleraBreakpoints.classifyWidth(320).isMini, isTrue);

          final recipe = Recipe(
            id: 'recipe-mini-320',
            title: 'Caramelized Garlic Butter Salmon',
            description: 'Quick pan seared dinner',
            ingredients: _buildSampleRecipe().ingredients,
            steps: const [
              recipe_step.Step(
                index: 0,
                instruction: 'Pat salmon fillets dry and season generously.',
                timers: [120],
              ),
              recipe_step.Step(
                index: 1,
                instruction: 'Sear skin-side down until crisp and golden.',
                timers: [240],
              ),
            ],
            authorId: 'user-1',
            createdAt: DateTime(2026, 1, 1),
            servings: 2,
            sourceType: 'manual',
            originalLanguage: cfg.locale.languageCode,
            visibility: 'public',
          );

          final notifier = _FakeTestCookingNotifier(
            CookingState(
              activeRecipeId: recipe.id,
              sessions: {
                recipe.id: RecipeCookingState(
                  recipe: recipe,
                  currentStepIndex: 0,
                  timers: const [
                    StepTimer(
                      id: 'timer-1',
                      duration: 120,
                      remaining: 90,
                      isRunning: false,
                    ),
                  ],
                  alarmActive: true,
                  updatedAt: DateTime(2026, 1, 1),
                ),
              },
            ),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
                cookingProvider.overrideWith((ref) => notifier),
                personalizationProvider.overrideWith(
                  () => _FakePersonalizationNotifier(_buildPersonalization()),
                ),
              ],
              child: MaterialApp(
                theme: cfg.theme,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                locale: cfg.locale,
                home: CookingPage(recipe: recipe),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);
          expect(
            find.byType(SleraHeaderPopupButton<String>),
            findsOneWidget,
          );
          expect(find.byType(CookingIngredientsSheet), findsOneWidget);
        },
      );

      testWidgets(
        'renders 1440x900 isLarge wide two-pane cooking station cleanly (${cfg.label})',
        (tester) async {
          tester.view.physicalSize = const Size(1440, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          expect(SleraBreakpoints.classifyWidth(1440).isLarge, isTrue);

          final recipe = _buildSampleRecipe();
          final notifier = _FakeTestCookingNotifier(
            CookingState(
              activeRecipeId: recipe.id,
              sessions: {
                recipe.id: RecipeCookingState(
                  recipe: recipe,
                  currentStepIndex: 0,
                  timers: const [
                    StepTimer(
                      id: 'timer-1',
                      duration: 1800,
                      remaining: 1800,
                    ),
                  ],
                  updatedAt: DateTime(2026, 1, 1),
                ),
              },
            ),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authStateProvider.overrideWith((ref) => _FakeAuthNotifier()),
                cookingProvider.overrideWith((ref) => notifier),
                personalizationProvider.overrideWith(
                  () => _FakePersonalizationNotifier(_buildPersonalization()),
                ),
              ],
              child: MaterialApp(
                theme: cfg.theme,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                locale: cfg.locale,
                home: CookingPage(recipe: recipe),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);

          final t = AppLocalizations.of(
            tester.element(find.byType(CookingPage)),
          )!;
          // Wide station shows both step instruction and side ingredients list simultaneously without bottom sheet.
          expect(find.byType(CookingIngredientsSheet), findsNothing);
          expect(find.text(t.ingredients), findsOneWidget);
          expect(find.textContaining('Mix batter'), findsOneWidget);
          expect(find.textContaining('Flour'), findsOneWidget);
          expect(find.textContaining('Oreo'), findsAtLeastNWidgets(2));
        },
      );
    }
  });
}

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _FakeAuthNotifier() : super(const AsyncData(null));
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  _FakePersonalizationNotifier(this._value);

  final UserPersonalization _value;

  @override
  Future<UserPersonalization> build() async => _value;
}

class _FakeTestCookingNotifier extends StateNotifier<CookingState>
    with Fake
    implements CookingNotifier {
  _FakeTestCookingNotifier(super.initialState);

  int dismissAlarmCount = 0;

  @override
  void startCooking(Recipe recipe, {bool resetIfCompleted = false}) {}

  @override
  void dismissAlarm(String recipeId) {
    dismissAlarmCount++;
  }
}
