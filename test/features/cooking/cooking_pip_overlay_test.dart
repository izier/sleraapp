// ignore_for_file: subtype_of_sealed_class

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:slera/features/cooking/presentation/widgets/cooking_pip_overlay.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/media/web_embed_pointer_guard.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';

class _FakeCookingNotifier extends StateNotifier<CookingState>
    with Fake
    implements CookingNotifier {
  _FakeCookingNotifier(super.initialState);
}

void main() {
  testWidgets(
    'CookingPipOverlay renders above Navigator without an Overlay ancestor',
    (tester) async {
      final recipe = Recipe(
        id: 'recipe-pip-1',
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
        ],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Dip in batter and fry',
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

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 1800, remaining: 1800),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cookingProvider.overrideWith(
              (ref) => _FakeCookingNotifier(initialState),
            ),
            cookingPipVisibleProvider.overrideWith((ref) => true),
            isCookingPageActiveProvider.overrideWith((ref) => false),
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
            locale: const Locale('en'),
            // Mount in builder Stack exactly like SleraApp (above Navigator/Overlay)
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('#834 Oreo Goreng'), findsOneWidget);
      expect(find.text('30:00'), findsOneWidget);
    },
  );

  testWidgets(
    'expanded CookingPipOverlay avoids duplicate fullscreen icons and does not crop Indonesian button labels',
    (tester) async {
      final recipe = Recipe(
        id: 'recipe-pip-2',
        title: 'Lebanese-Style Baba Ghanoush Recipe',
        description: 'Roasted eggplant dip',
        ingredients: const [],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Roast the whole eggplant.',
            timers: [510],
          ),
          recipe_step.Step(index: 1, instruction: 'Peel and mash.'),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'id',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 510, remaining: 510),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cookingProvider.overrideWith(
              (ref) => _FakeCookingNotifier(initialState),
            ),
            cookingPipVisibleProvider.overrideWith((ref) => true),
            cookingPipExpandedProvider.overrideWith((ref) => true),
            isCookingPageActiveProvider.overrideWith((ref) => false),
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
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
      final fullscreenIcons = find.byWidgetPredicate(
        (w) => w is AppIcon && w.iconPair == AppIcons.fullscreen,
      );
      expect(fullscreenIcons, findsOneWidget);

      final t = AppLocalizations.of(
        tester.element(find.byType(CookingPipOverlay)),
      )!;
      expect(find.text(t.prevStepAction), findsOneWidget);
      expect(find.text(t.nextStep), findsOneWidget);
      for (final label in [t.prevStepAction, t.nextStep]) {
        final textWidget = tester.widget<Text>(find.text(label));
        expect(textWidget.softWrap, isFalse);
      }
    },
  );

  testWidgets(
    'CookingPipOverlay docks to left/right edge after drag and anchors bottom edge toward top-left on expand/shrink',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final recipe = Recipe(
        id: 'recipe-pip-dock',
        title: 'Quick Eggs',
        description: 'Fast meal',
        ingredients: const [],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Cook eggs.', timers: [120]),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 120, remaining: 120),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      final container = ProviderContainer(
        overrides: [
          cookingProvider.overrideWith(
            (ref) => _FakeCookingNotifier(initialState),
          ),
          cookingPipVisibleProvider.overrideWith((ref) => true),
          isCookingPageActiveProvider.overrideWith((ref) => false),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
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
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final initialPositioned = tester.widget<AnimatedPositioned>(
        find.byType(AnimatedPositioned),
      );
      final initialLeft = initialPositioned.left!;
      final initialTop = initialPositioned.top!;

      // Expand from bottom-right dock: expands upward and leftward toward top-left
      final expandIcon = find.byWidgetPredicate(
        (w) => w is AppIcon && w.semanticLabel == 'Expand',
      );
      await tester.tap(expandIcon);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final expandedPositioned = tester.widget<AnimatedPositioned>(
        find.byType(AnimatedPositioned),
      );
      expect(expandedPositioned.left!, lessThan(initialLeft));
      expect(expandedPositioned.top!, lessThan(initialTop));

      // Collapse back: shrinks from top-left back toward bottom-right dock
      final collapseIcon = find.byWidgetPredicate(
        (w) => w is AppIcon && w.semanticLabel == 'Collapse',
      );
      await tester.tap(collapseIcon);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final collapsedPositioned = tester.widget<AnimatedPositioned>(
        find.byType(AnimatedPositioned),
      );
      expect(collapsedPositioned.left!, equals(initialLeft));
      expect(collapsedPositioned.top!, closeTo(initialTop, 30));

      // Drag toward left half and verify snap to left edge (AppSpacing.md = 16)
      await tester.drag(find.text('Quick Eggs'), const Offset(-180, -40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      final leftDocked = tester.widget<AnimatedPositioned>(
        find.byType(AnimatedPositioned),
      );
      expect(leftDocked.left!, equals(16.0));
    },
  );

  testWidgets(
    'CookingPipOverlay handles Size.zero web boot frame and recovers on real viewport size',
    (tester) async {
      final recipe = Recipe(
        id: 'recipe-pip-zero',
        title: 'Web Boot Toast',
        description: 'Fast meal',
        ingredients: const [],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Toast bread.', timers: [60]),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 60, remaining: 60),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      Widget buildAppWithViewport(Size size) {
        return ProviderScope(
          overrides: [
            cookingProvider.overrideWith(
              (ref) => _FakeCookingNotifier(initialState),
            ),
            cookingPipVisibleProvider.overrideWith((ref) => true),
            isCookingPageActiveProvider.overrideWith((ref) => false),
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
            locale: const Locale('en'),
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(size: size),
                child: Stack(
                  children: [
                    child ?? const SizedBox(),
                    const CookingPipOverlay(),
                  ],
                ),
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        );
      }

      await tester.pumpWidget(buildAppWithViewport(Size.zero));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Web Boot Toast'), findsNothing);

      await tester.pumpWidget(buildAppWithViewport(const Size(400, 800)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Web Boot Toast'), findsOneWidget);
    },
  );

  testWidgets(
    'CookingPipOverlay does not throw on tiny viewport smaller than margin bounds',
    (tester) async {
      final recipe = Recipe(
        id: 'recipe-pip-tiny',
        title: 'Tiny Frame Eggs',
        description: 'Fast meal',
        ingredients: const [],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Cook eggs.', timers: [60]),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 60, remaining: 60),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cookingProvider.overrideWith(
              (ref) => _FakeCookingNotifier(initialState),
            ),
            cookingPipVisibleProvider.overrideWith((ref) => true),
            isCookingPageActiveProvider.overrideWith((ref) => false),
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
            locale: const Locale('en'),
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(size: const Size(10, 10)),
                child: Stack(
                  children: [
                    child ?? const SizedBox(),
                    const CookingPipOverlay(),
                  ],
                ),
              );
            },
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );

      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Tiny Frame Eggs'), findsOneWidget);

      final expandIcon = find.byWidgetPredicate(
        (w) => w is AppIcon && w.semanticLabel == 'Expand',
      );
      await tester.tap(expandIcon);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CookingPipOverlay hides while modal bottom sheet is open on 390x844, clears cookingPipRectProvider, allows modal taps, and reappears on pop',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        WebEmbedPointerGuard.resetForTest();
      });

      final recipe = Recipe(
        id: 'recipe-pip-modal',
        title: 'Sayap Ayam',
        description: 'Savory wings',
        ingredients: const [],
        steps: const [
          recipe_step.Step(index: 0, instruction: 'Sear.', timers: [60]),
          recipe_step.Step(index: 1, instruction: 'Glaze.'),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(id: 'timer-1', duration: 60, remaining: 60),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      final container = ProviderContainer(
        overrides: [
          cookingProvider.overrideWith(
            (ref) => _FakeCookingNotifier(initialState),
          ),
          cookingPipVisibleProvider.overrideWith((ref) => true),
          isCookingPageActiveProvider.overrideWith((ref) => false),
        ],
      );
      addTearDown(container.dispose);

      var attachTapped = false;
      late BuildContext pageContext;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            navigatorObservers: [WebModalRouteObserver()],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  pageContext = context;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      expect(find.text('Sayap Ayam'), findsOneWidget);
      expect(container.read(cookingPipRectProvider), isNotNull);

      // Open modal bottom sheet with an action placed in the PiP's overlap region
      AppBottomSheet.show<void>(
        context: pageContext,
        title: 'Share Plate',
        child: SizedBox(
          height: 280,
          child: Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16, bottom: 24),
              child: ElevatedButton(
                onPressed: () {
                  attachTapped = true;
                  Navigator.of(pageContext).pop();
                },
                child: const Text('Attach recipe'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(WebEmbedPointerGuard.modalOpen.value, isTrue);
      expect(find.text('Sayap Ayam'), findsNothing);
      expect(container.read(cookingPipRectProvider), isNull);

      await tester.tap(find.text('Attach recipe'));
      await tester.pumpAndSettle();

      expect(attachTapped, isTrue);
      expect(WebEmbedPointerGuard.modalOpen.value, isFalse);
      expect(find.text('Sayap Ayam'), findsOneWidget);
    },
  );

  group('CookingPipOverlay 320x568 (isMini) and 1440x900 (isLarge) bounds', () {
    const viewports = [
      (size: Size(320, 568), label: '320x568-isMini'),
      (size: Size(1440, 900), label: '1440x900-isLarge'),
    ];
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

    for (final vp in viewports) {
      for (final cfg in configs) {
        for (final expanded in [false, true]) {
          testWidgets(
            'renders ${expanded ? 'expanded' : 'collapsed'} PiP within bounds at ${vp.label} (${cfg.label})',
            (tester) async {
              tester.view.physicalSize = vp.size;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(() {
                tester.view.resetPhysicalSize();
                tester.view.resetDevicePixelRatio();
              });

              final screenClass = SleraBreakpoints.classifyWidth(vp.size.width);
              if (vp.size.width == 320) {
                expect(screenClass.isMini, isTrue);
              } else {
                expect(screenClass.isLarge, isTrue);
              }

              final recipe = Recipe(
                id: 'recipe-pip-matrix',
                title: 'Nasi Goreng Kampung Special',
                description: 'Savory wok-fried rice',
                ingredients: const [],
                steps: const [
                  recipe_step.Step(
                    index: 0,
                    instruction: 'Stir fry aromatics until fragrant.',
                    timers: [180],
                  ),
                  recipe_step.Step(
                    index: 1,
                    instruction: 'Toss rice over high heat.',
                  ),
                ],
                authorId: 'user-1',
                createdAt: DateTime(2026, 1, 1),
                servings: 2,
                sourceType: 'manual',
                originalLanguage: cfg.locale.languageCode,
                visibility: 'public',
              );

              final initialState = CookingState(
                activeRecipeId: recipe.id,
                sessions: {
                  recipe.id: RecipeCookingState(
                    recipe: recipe,
                    currentStepIndex: 0,
                    timers: const [
                      StepTimer(id: 'timer-1', duration: 180, remaining: 150),
                    ],
                    updatedAt: DateTime(2026, 1, 1),
                  ),
                },
              );

              final container = ProviderContainer(
                overrides: [
                  cookingProvider.overrideWith(
                    (ref) => _FakeCookingNotifier(initialState),
                  ),
                  cookingPipVisibleProvider.overrideWith((ref) => true),
                  cookingPipExpandedProvider.overrideWith((ref) => expanded),
                  isCookingPageActiveProvider.overrideWith((ref) => false),
                ],
              );
              addTearDown(container.dispose);

              await tester.pumpWidget(
                UncontrolledProviderScope(
                  container: container,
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
                    builder: (context, child) {
                      return Stack(
                        children: [
                          child ?? const SizedBox(),
                          const CookingPipOverlay(),
                        ],
                      );
                    },
                    home: const Scaffold(body: SizedBox.shrink()),
                  ),
                ),
              );

              await tester.pump();
              await tester.pump(const Duration(milliseconds: 260));

              expect(tester.takeException(), isNull);

              final pipCardFinder = find
                  .descendant(
                    of: find.byType(CookingPipOverlay),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first;
              expect(pipCardFinder, findsOneWidget);

              final cardRect = tester.getRect(pipCardFinder);
              expect(cardRect.width, lessThanOrEqualTo(328.0));
              expect(cardRect.width, lessThanOrEqualTo(vp.size.width - 24.0));
              if (!expanded) {
                expect(cardRect.width, lessThanOrEqualTo(196.0));
              }
              expect(cardRect.left, greaterThanOrEqualTo(0.0));
              expect(cardRect.top, greaterThanOrEqualTo(0.0));
              expect(cardRect.right, lessThanOrEqualTo(vp.size.width));
              expect(cardRect.bottom, lessThanOrEqualTo(vp.size.height));
            },
          );
        }
      }
    }
  });

  testWidgets(
    'initially-expanded CookingPipOverlay with active displayTimer clears FloatingNavBar at 320x568 (ID) with width <= 296',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final recipe = Recipe(
        id: 'recipe-pip-320-expanded-timer',
        title: 'Rendang Daging Padang Spesial Lebaran',
        description: 'Slow-cooked coconut beef',
        ingredients: const [],
        steps: const [
          recipe_step.Step(
            index: 0,
            instruction: 'Tumis bumbu halus hingga harum dan matang sempurna.',
            timers: [300],
          ),
          recipe_step.Step(
            index: 1,
            instruction: 'Tuang santan kental sambil diaduk perlahan.',
          ),
        ],
        authorId: 'user-1',
        createdAt: DateTime(2026, 1, 1),
        servings: 4,
        sourceType: 'manual',
        originalLanguage: 'id',
        visibility: 'public',
      );

      final initialState = CookingState(
        activeRecipeId: recipe.id,
        sessions: {
          recipe.id: RecipeCookingState(
            recipe: recipe,
            currentStepIndex: 0,
            timers: const [
              StepTimer(
                id: 'timer-active',
                duration: 300,
                remaining: 150,
                isRunning: true,
              ),
            ],
            updatedAt: DateTime(2026, 1, 1),
          ),
        },
      );

      final container = ProviderContainer(
        overrides: [
          cookingProvider.overrideWith(
            (ref) => _FakeCookingNotifier(initialState),
          ),
          cookingPipVisibleProvider.overrideWith((ref) => true),
          cookingPipExpandedProvider.overrideWith((ref) => true),
          isCookingPageActiveProvider.overrideWith((ref) => false),
        ],
      );
      addTearDown(container.dispose);

      late BuildContext hostContext;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox(),
                  const CookingPipOverlay(),
                ],
              );
            },
            home: Scaffold(
              extendBody: true,
              body: Builder(
                builder: (context) {
                  hostContext = context;
                  return const SizedBox.shrink();
                },
              ),
              bottomNavigationBar: FloatingNavBar(
                currentIndex: 0,
                onTap: (_) {},
                onSearchTap: () {},
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.house),
                    label: 'Beranda',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.archivebox),
                    label: 'Dapur',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.bell),
                    label: 'Aktivitas',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.person),
                    label: 'Profil',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('02:30'), findsOneWidget);

      final t = AppLocalizations.of(
        tester.element(find.byType(CookingPipOverlay)),
      )!;
      expect(find.text(t.prevStepAction), findsOneWidget);
      expect(find.text(t.nextStep), findsOneWidget);

      final pipCardFinder = find
          .descendant(
            of: find.byType(CookingPipOverlay),
            matching: find.byType(AnimatedContainer),
          )
          .first;
      final cardRect = tester.getRect(pipCardFinder);
      final navTotalHeight = FloatingNavBar.totalHeight(hostContext);
      expect(navTotalHeight, greaterThan(0));
      expect(cardRect.width, lessThanOrEqualTo(296.0));
      expect(cardRect.left, greaterThanOrEqualTo(0.0));
      expect(cardRect.top, greaterThanOrEqualTo(0.0));
      expect(cardRect.right, lessThanOrEqualTo(320.0));
      expect(cardRect.bottom, lessThanOrEqualTo(568.0 - navTotalHeight));
    },
  );
}
