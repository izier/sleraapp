import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders MealPlanSchedulingSheet with correct fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light().copyWith(
          extensions: [AppThemeExtension.light],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: MealPlanSchedulingSheet(
            recipeId: 'test_recipe_id',
            recipeTitle: 'Omelette',
            defaultServings: 2,
          ),
        ),
      ),
    );

    // Checks recipe title
    expect(find.text('Omelette'), findsOneWidget);
    // Checks meal types
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('Snacks'), findsOneWidget);
    // Checks default servings displayed
    expect(find.text('2'), findsOneWidget);
    // Leftovers switch is visible
    expect(find.text('Plan Leftovers'), findsOneWidget);
  });

  testWidgets('allows adjusting servings and meal type and returns result', (
    tester,
  ) async {
    MealPlanScheduleResult? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light().copyWith(
          extensions: [AppThemeExtension.light],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            return TextButton(
              key: const Key('open-sheet'),
              onPressed: () async {
                final r = await MealPlanSchedulingSheet.show(
                  context: context,
                  recipeId: 'recipe_123',
                  recipeTitle: 'Chicken Soup',
                  defaultServings: 4,
                );
                result = r;
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );

    // Open sheet
    await tester.tap(find.byKey(const Key('open-sheet')));
    await tester.pumpAndSettle();

    // Verify title and default servings (4)
    expect(find.text('Chicken Soup'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    // Tap plus button to increase servings
    await tester.tap(find.byKey(const Key('servings-increment')));
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    // Select "Breakfast" chip
    await tester.tap(find.text('Breakfast'));
    await tester.pumpAndSettle();

    // Toggle leftovers on
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    // Verify leftover servings title is visible
    expect(find.text('Leftover Servings'), findsOneWidget);
    // By default leftover servings should be 1
    expect(find.text('1'), findsOneWidget);

    // Tap confirm button
    await tester.tap(find.byKey(const Key('meal-plan-confirm')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.servings, 5);
    expect(result!.type, 'breakfast');
    expect(result!.leftoversPlanned, true);
    expect(result!.leftoverServings, 1);
  });

  testWidgets('clamps leftover servings to total servings when adjusted', (
    tester,
  ) async {
    MealPlanScheduleResult? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light().copyWith(
          extensions: [AppThemeExtension.light],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            key: const Key('open-sheet'),
            onPressed: () async {
              result = await MealPlanSchedulingSheet.show(
                context: context,
                recipeId: 'recipe_456',
                recipeTitle: 'Nasi Goreng',
                defaultServings: 2,
                initialLeftoversPlanned: true,
                initialLeftoverServings: 5,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-sheet')));
    await tester.pumpAndSettle();

    // Decrement servings from 2 to 1; leftover servings must clamp to 1
    await tester.tap(find.byKey(const Key('servings-decrement')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('meal-plan-confirm')));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.servings, 1);
    expect(result!.leftoversPlanned, isTrue);
    expect(result!.leftoverServings, 1);
  });
}
