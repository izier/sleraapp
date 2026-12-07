// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/slera_icons.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/plates/domain/entities/plate_post.dart';
import 'package:slera/features/plates/presentation/providers/plate_providers.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/recipe_rating.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/domain/services/recipe_pantry_matcher.dart';
import 'package:slera/features/recipe/data/services/public_variation_service.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_editor_page.dart';
import 'package:slera/features/recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_cost_provider.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_provider.dart';
import 'package:slera/features/recipe/presentation/widgets/recipe_editor_body.dart';
import 'package:slera/features/social/presentation/providers/repost_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/culinary_quantity_formatter.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/adaptive_content_width.dart';
import 'package:slera/shared/widgets/layout/slera_bottom_action_bar.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier(AppUser? user) : super(AsyncData(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRecipeController extends RecipeController {
  @override
  FutureOr<Recipe?> build() => null;

  @override
  Future<void> load(String id) async {}
}

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => const UserPersonalization(
    userId: 'chef-1',
    region: 'Indonesia',
    unitSystem: 'Metric',
    quantityDisplayStyle: QuantityDisplayStyle.decimal,
    currency: 'IDR',
    householdSize: 4,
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

class _FakeRecipeCostController extends StateNotifier<RecipeCostState>
    with Fake
    implements RecipeCostController {
  _FakeRecipeCostController() : super(const RecipeCostState());
}

void main() {
  group('recipeDetailUsesTwoPaneForWidth', () {
    test('keeps phone and medium widths in the single-column detail flow', () {
      expect(recipeDetailUsesTwoPaneForWidth(320), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(390), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(599), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(768), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(839), isFalse);
    });

    test('uses two-pane detail affordance on expanded widths and above', () {
      expect(recipeDetailUsesTwoPaneForWidth(840), isTrue);
      expect(recipeDetailUsesTwoPaneForWidth(1024), isTrue);
      expect(recipeDetailUsesTwoPaneForWidth(1200), isTrue);
      expect(recipeDetailUsesTwoPaneForWidth(1440), isTrue);
    });
  });

  group('recipeEditorUsesBoundedContentForWidth', () {
    test('bounds editor content from medium widths upward', () {
      expect(recipeEditorUsesBoundedContentForWidth(320), isFalse);
      expect(recipeEditorUsesBoundedContentForWidth(390), isFalse);
      expect(recipeEditorUsesBoundedContentForWidth(600), isTrue);
      expect(recipeEditorUsesBoundedContentForWidth(768), isTrue);
      expect(recipeEditorUsesBoundedContentForWidth(1024), isTrue);
      expect(recipeEditorUsesBoundedContentForWidth(1200), isTrue);
      expect(recipeEditorUsesBoundedContentForWidth(1440), isTrue);
    });
  });

  group('Recipe detail tab bar', () {
    testWidgets(
      'renders Ingredients, Steps, and Variations without cropping at 320px width',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              body: SizedBox(
                width: 320,
                child: SleraTabBar<String>(
                  collapseInactive: false,
                  selectedValue: 'ingredients',
                  onChanged: (_) {},
                  items: const [
                    SleraTabItem(
                      value: 'ingredients',
                      label: 'Ingredients',
                      svgAsset: SleraIcons.list_bullet,
                    ),
                    SleraTabItem(
                      value: 'steps',
                      label: 'Steps',
                      svgAsset: SleraIcons.flame,
                    ),
                    SleraTabItem(
                      value: 'variations',
                      label: 'Variations',
                      svgAsset: SleraIcons.sparkles,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Ingredients'), findsOneWidget);
        expect(find.text('Steps'), findsOneWidget);
        expect(find.text('Variations'), findsOneWidget);
        for (final label in const ['Ingredients', 'Steps', 'Variations']) {
          final textWidget = tester.widget<Text>(find.text(label));
          expect(textWidget.softWrap, isFalse);
          expect(textWidget.overflow, isNull);
        }
      },
    );

    final configs = [
      (
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        labels: const ['Ingredients', 'Steps', 'Variations'],
        label: 'EN-Light',
      ),
      (
        locale: const Locale('en'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        labels: const ['Ingredients', 'Steps', 'Variations'],
        label: 'EN-Dark',
      ),
      (
        locale: const Locale('id'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        labels: const ['Bahan', 'Langkah', 'Variasi'],
        label: 'ID-Light',
      ),
      (
        locale: const Locale('id'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        labels: const ['Bahan', 'Langkah', 'Variasi'],
        label: 'ID-Dark',
      ),
    ];

    for (final vp in const [
      (size: Size(320, 568), label: '320x568-isMini'),
      (size: Size(1440, 900), label: '1440x900-isLarge'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'renders detail tab bar cleanly at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              MaterialApp(
                theme: cfg.theme,
                locale: cfg.locale,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: AdaptiveContentWidth(
                    maxWidth: 760,
                    child: SleraTabBar<String>(
                      collapseInactive: false,
                      selectedValue: 'ingredients',
                      onChanged: (_) {},
                      items: [
                        SleraTabItem(
                          value: 'ingredients',
                          label: cfg.labels[0],
                          svgAsset: SleraIcons.list_bullet,
                        ),
                        SleraTabItem(
                          value: 'steps',
                          label: cfg.labels[1],
                          svgAsset: SleraIcons.flame,
                        ),
                        SleraTabItem(
                          value: 'variations',
                          label: cfg.labels[2],
                          svgAsset: SleraIcons.sparkles,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            for (final label in cfg.labels) {
              expect(find.text(label), findsOneWidget);
            }
            if (vp.size.width >= 1200) {
              expect(
                tester.getSize(find.byType(SleraTabBar<String>)).width,
                lessThanOrEqualTo(760.0),
              );
            }
          },
        );
      }
    }
  });

  group('RecipeEditorPage 320x568 (isMini) and 1440x900 (isLarge) layouts', () {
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

    const sampleUser = AppUser(
      id: 'chef-1',
      email: 'chef@slera.app',
      displayName: 'Chef Slera',
      username: 'chefslera',
    );

    final sampleRecipe = Recipe(
      id: 'edit-1',
      title: 'Soto Ayam Lamongan',
      description: 'Turmeric chicken soup with koya',
      ingredients: const [
        Ingredient(
          id: 'ing-1',
          name: 'chicken breast',
          displayName: '500 g chicken breast',
          quantity: 500,
          unit: 'g',
          ingredientId: 'chicken-breast',
        ),
      ],
      steps: const [
        recipe_step.Step(
          index: 0,
          instruction: 'Simmer chicken with aromatics until tender.',
          timers: [900],
        ),
      ],
      authorId: 'chef-1',
      createdAt: DateTime(2026, 1, 1),
      servings: 4,
      sourceType: 'manual',
      originalLanguage: 'id',
      visibility: 'public',
      tags: const ['Soup', 'Dinner'],
    );

    for (final vp in const [
      (size: Size(320, 568), label: '320x568-isMini'),
      (size: Size(1440, 900), label: '1440x900-isLarge'),
    ]) {
      for (final cfg in configs) {
        testWidgets(
          'RecipeEditorPage renders without overflow at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            if (vp.size.width == 320) {
              expect(SleraBreakpoints.classifyWidth(320).isMini, isTrue);
            } else {
              expect(SleraBreakpoints.classifyWidth(1440).isLarge, isTrue);
            }

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  authStateProvider.overrideWith(
                    (ref) => _FakeAuthNotifier(sampleUser),
                  ),
                  recipeControllerProvider.overrideWith(
                    () => _FakeRecipeController(),
                  ),
                ],
                child: MaterialApp(
                  theme: cfg.theme,
                  locale: cfg.locale,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: RecipeEditorPage(recipe: sampleRecipe),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            expect(tester.takeException(), isNull);
            expect(find.byType(RecipeEditorPage), findsOneWidget);

            if (vp.size.width >= 1200) {
              expect(
                find.byType(RecipeEditorBody, skipOffstage: false),
                findsOneWidget,
              );
              final editorWidth = tester
                  .getSize(find.byType(RecipeEditorBody, skipOffstage: false))
                  .width;
              expect(editorWidth, lessThanOrEqualTo(800.0));
            }
          },
        );
      }
    }
  });

  group('clampRecipeOverlayPlayerHeight', () {
    test('does not throw when screenHeight is below the 80px minimum', () {
      expect(clampRecipeOverlayPlayerHeight(120, 0), 80.0);
      expect(clampRecipeOverlayPlayerHeight(40, 60), 80.0);
      expect(clampRecipeOverlayPlayerHeight(240, 844), 240.0);
      expect(clampRecipeOverlayPlayerHeight(960, 844), 844.0);
    });
  });

  group('RecipeDetailPage desktop two-pane vs mobile bottom CTA bar', () {
    const sampleUser = AppUser(
      id: 'chef-1',
      email: 'chef@slera.app',
      displayName: 'Chef Slera',
      username: 'chefslera',
    );

    final sampleRecipe = Recipe(
      id: 'detail-1',
      title: 'Soto Ayam Lamongan',
      description: 'Turmeric chicken soup with koya',
      ingredients: const [
        Ingredient(
          id: 'ing-1',
          name: 'chicken breast',
          displayName: '500 g chicken breast',
          quantity: 500,
          unit: 'g',
          ingredientId: 'chicken-breast',
        ),
      ],
      steps: const [
        recipe_step.Step(
          index: 0,
          instruction: 'Simmer chicken with aromatics until tender.',
          timers: [900],
        ),
      ],
      authorId: 'chef-1',
      createdAt: DateTime(2026, 1, 1),
      servings: 4,
      sourceType: 'manual',
      originalLanguage: 'id',
      visibility: 'public',
      tags: const ['Soup', 'Dinner'],
    );

    Widget buildRecipeDetailApp({
      required Locale locale,
      required ThemeData theme,
    }) {
      return ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => _FakeAuthNotifier(sampleUser),
          ),
          recipeControllerProvider.overrideWith(() => _FakeRecipeController()),
          recipeStreamProvider('detail-1').overrideWith(
            (ref) => Stream.value(sampleRecipe),
          ),
          personalizationProvider.overrideWith(
            _FakePersonalizationNotifier.new,
          ),
          recipeCostProvider.overrideWith(
            (ref, req) => _FakeRecipeCostController(),
          ),
          userProfileProvider('chef-1').overrideWith(
            (ref) async => const UserProfile(
              id: 'chef-1',
              username: 'chefslera',
              displayName: 'Chef Slera',
            ),
          ),
          publicRecipeVariationsProvider('detail-1').overrideWith(
            (ref) => Stream.value(const <Recipe>[]),
          ),
          recipeRatingsProvider('detail-1').overrideWith(
            (ref) => Stream.value(const <RecipeRating>[]),
          ),
          recipePlatesProvider('detail-1').overrideWith(
            (ref) => Stream.value(const <PlatePost>[]),
          ),
          userRecipePlatesProvider('detail-1').overrideWith(
            (ref) => Stream.value(const <PlatePost>[]),
          ),
          pantryLinesProvider.overrideWith(
            (ref) => Stream.value(const <PantryLine>[]),
          ),
          pantryMatchIndexWithStaplesProvider.overrideWithValue(
            PantryMatchIndex.fromPantry(const []),
          ),
          userSavedRecipeIdsProvider.overrideWith(
            (ref) => Stream.value(const <String>{}),
          ),
          isItemRepostedProvider('detail-1').overrideWith(
            (ref) => Stream.value(false),
          ),
          blockedUsersProvider.overrideWith(
            (ref) => Stream.value(const <String>{}),
          ),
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
          home: const RecipeDetailPage(id: 'detail-1'),
        ),
      );
    }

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
          'omits SleraBottomActionBar and places Start Cooking inside left pane at ${vp.label} (${cfg.label})',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            await tester.pumpWidget(
              buildRecipeDetailApp(locale: cfg.locale, theme: cfg.theme),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));

            final t = AppLocalizations.of(
              tester.element(find.byType(RecipeDetailPage)),
            )!;
            expect(tester.takeException(), isNull);
            expect(find.byType(SleraBottomActionBar), findsNothing);
            expect(find.text(t.startCookingCta), findsOneWidget);
            expect(
              find.byTooltip(t.addMissingToShoppingTooltip),
              findsOneWidget,
            );

            final ctaBtn = find.ancestor(
              of: find.text(t.startCookingCta),
              matching: find.byType(SleraButton),
            );
            expect(tester.getSize(ctaBtn).width, lessThan(340.0));
          },
        );
      }
    }

    testWidgets('preserves SleraBottomActionBar on phone 390x844', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildRecipeDetailApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final t = AppLocalizations.of(
        tester.element(find.byType(RecipeDetailPage)),
      )!;
      expect(tester.takeException(), isNull);
      expect(find.byType(SleraBottomActionBar), findsOneWidget);
      expect(find.text(t.startCookingCta), findsOneWidget);
    });
  });
}
