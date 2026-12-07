import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe/presentation/widgets/variation_selection_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_filter_chip.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';

Recipe _buildOriginalRecipe({String visibility = 'public'}) {
  return Recipe(
    id: 'orig-1',
    title: 'Classic Beef Rendang',
    description: 'Slow-braised spiced beef',
    ingredients: const [
      Ingredient(
        id: 'ing-1',
        name: 'beef',
        displayName: 'Beef chuck',
        quantity: 500,
        unit: 'g',
        ingredientId: 'beef',
      ),
    ],
    steps: const [
      recipe_step.Step(
        index: 0,
        instruction: 'Simmer beef with coconut milk and spices.',
        timers: [1800],
      ),
    ],
    authorId: 'chef-1',
    createdAt: DateTime(2026, 1, 1),
    servings: 4,
    sourceType: 'manual',
    originalLanguage: 'en',
    visibility: visibility,
  );
}

Widget _wrapTestApp({
  required Locale locale,
  required ThemeData theme,
  required Widget child,
}) {
  return ProviderScope(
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
      home: child,
    ),
  );
}

void main() {
  group('VariationSelectionSheet visibility default & submission', () {
    testWidgets(
      'initializes visibility to private even when originalRecipe is public',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        String? capturedGoal;
        String? capturedGoalKey;
        String? capturedVisibility;

        final publicRecipe = _buildOriginalRecipe(visibility: 'public');

        await tester.pumpWidget(
          _wrapTestApp(
            locale: const Locale('en'),
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            child: Scaffold(
              body: SingleChildScrollView(
                child: VariationSelectionSheet(
                  originalRecipe: publicRecipe,
                  variations: const [],
                  onSelected: (_) {},
                  onGenerate: (goal, {goalKey, visibility}) {
                    capturedGoal = goal;
                    capturedGoalKey = goalKey;
                    capturedVisibility = visibility;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final privateChip = tester.widget<SleraFilterChip>(
          find.widgetWithText(SleraFilterChip, 'Private'),
        );
        final publicChip = tester.widget<SleraFilterChip>(
          find.widgetWithText(SleraFilterChip, 'Public'),
        );
        expect(privateChip.selected, isTrue);
        expect(publicChip.selected, isFalse);

        // Generating via a preset suggestion chip uses 'private' by default.
        await tester.tap(find.widgetWithText(SleraFilterChip, 'Halal version'));
        await tester.pump();
        expect(capturedGoalKey, 'halal');
        expect(capturedGoal, isNotEmpty);
        expect(capturedVisibility, 'private');
      },
    );

    testWidgets(
      'allows user to explicitly toggle visibility to public and submit custom goal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final calls = <({String goal, String? goalKey, String? visibility})>[];
        final publicRecipe = _buildOriginalRecipe(visibility: 'public');

        await tester.pumpWidget(
          _wrapTestApp(
            locale: const Locale('en'),
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            child: Scaffold(
              body: SingleChildScrollView(
                child: VariationSelectionSheet(
                  originalRecipe: publicRecipe,
                  variations: const [],
                  onSelected: (_) {},
                  onGenerate: (goal, {goalKey, visibility}) {
                    calls.add((
                      goal: goal,
                      goalKey: goalKey,
                      visibility: visibility,
                    ));
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Explicitly switch visibility to Public.
        await tester.tap(find.widgetWithText(SleraFilterChip, 'Public'));
        await tester.pump();

        expect(
          tester
              .widget<SleraFilterChip>(
                find.widgetWithText(SleraFilterChip, 'Public'),
              )
              .selected,
          isTrue,
        );
        expect(
          tester
              .widget<SleraFilterChip>(
                find.widgetWithText(SleraFilterChip, 'Private'),
              )
              .selected,
          isFalse,
        );

        // Submit preset chip with explicit public visibility.
        await tester.tap(find.widgetWithText(SleraFilterChip, 'Vegan version'));
        await tester.pump();
        expect(calls.last.goalKey, 'vegan');
        expect(calls.last.visibility, 'public');

        // Enter custom goal and submit via TextField action.
        await tester.enterText(find.byType(TextField).last, 'High protein');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(calls.last.goal, 'High protein');
        expect(calls.last.goalKey, isNull);
        expect(calls.last.visibility, 'public');
      },
    );
  });

  group('VariationSelectionSheet.show responsive & localization matrix', () {
    const viewports = [
      (size: Size(320, 568), label: '320x568'),
      (size: Size(390, 844), label: '390x844'),
      (size: Size(768, 1024), label: '768x1024'),
      (size: Size(1024, 768), label: '1024x768'),
      (size: Size(1440, 900), label: '1440x900'),
    ];
    final configs = [
      (
        locale: const Locale('en'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        privateLabel: 'Private',
        publicLabel: 'Public',
        label: 'EN-Light',
      ),
      (
        locale: const Locale('en'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        privateLabel: 'Private',
        publicLabel: 'Public',
        label: 'EN-Dark',
      ),
      (
        locale: const Locale('id'),
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        privateLabel: 'Pribadi',
        publicLabel: 'Publik',
        label: 'ID-Light',
      ),
      (
        locale: const Locale('id'),
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        privateLabel: 'Pribadi',
        publicLabel: 'Publik',
        label: 'ID-Dark',
      ),
    ];

    for (final vp in viewports) {
      for (final cfg in configs) {
        testWidgets(
          'renders modal sheet cleanly at ${vp.label} (${cfg.label}) with private default',
          (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            final publicRecipe = _buildOriginalRecipe(visibility: 'public');
            final cachedVariation = _buildOriginalRecipe(
              visibility: 'private',
            ).copyWith(
              id: 'var-1',
              title: 'Classic Beef Rendang (Halal)',
              description: 'Halal adaptation',
            );

            await tester.pumpWidget(
              _wrapTestApp(
                locale: cfg.locale,
                theme: cfg.theme,
                child: Scaffold(
                  body: Builder(
                    builder: (context) => ElevatedButton(
                      onPressed: () {
                        VariationSelectionSheet.show(
                          context: context,
                          originalRecipe: publicRecipe,
                          variations: [cachedVariation],
                          onSelected: (_) {},
                        );
                      },
                      child: const Text('Open Variations'),
                    ),
                  ),
                ),
              ),
            );

            await tester.tap(find.text('Open Variations'));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);

            final privateChip = tester.widget<SleraFilterChip>(
              find.widgetWithText(SleraFilterChip, cfg.privateLabel),
            );
            final publicChip = tester.widget<SleraFilterChip>(
              find.widgetWithText(SleraFilterChip, cfg.publicLabel),
            );
            expect(privateChip.selected, isTrue);
            expect(publicChip.selected, isFalse);

            final sheetSize = tester.getSize(find.byType(AppBottomSheet));
            if (SleraBreakpoints.isMediumUp(vp.size.width)) {
              expect(
                sheetSize.width,
                lessThanOrEqualTo(SleraBreakpoints.bottomSheetMaxWidth),
              );
            } else {
              expect(sheetSize.width, lessThanOrEqualTo(vp.size.width));
            }
          },
        );
      }
    }
  });
}
