import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/features/recipe/domain/entities/step.dart' as recipe_step;
import 'package:slera/features/recipe_parser/domain/entities/recipe_import_job.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/inputs/smart_parser_field.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';

Recipe _dummyRecipe(String id, String title) => Recipe(
  id: id,
  title: title,
  description: 'Test',
  ingredients: const [
    Ingredient(
      id: 'i1',
      name: 'Egg',
      displayName: 'Egg',
      quantity: 1,
      unit: 'pcs',
      ingredientId: 'egg',
    ),
  ],
  steps: const [recipe_step.Step(index: 0, instruction: 'Cook')],
  authorId: 'u1',
  createdAt: DateTime(2026, 1, 1),
  servings: 1,
  sourceType: 'imported',
  originalLanguage: 'en',
);

void main() {
  testWidgets('SmartParserField aligns text vertically center and supports external controller', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? submitted;

    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SmartParserField(
              controller: controller,
              hintText: 'Paste a recipe link...',
              minLines: 1,
              maxLines: 5,
              onParsed: (v) => submitted = v,
            ),
          ),
        ),
      ),
    );

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.textAlignVertical, TextAlignVertical.center);

    controller.text = 'https://youtube.com/shorts/abc';
    await tester.pump();
    await tester.tap(find.byType(SleraIconButton));
    await tester.pump();
    expect(submitted, 'https://youtube.com/shorts/abc');
  });

  testWidgets('SleraBackButton and SleraHeaderPopupButton render circular tonal headers with unified color and symmetric AppBar margins', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: Scaffold(
          appBar: AppBar(
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: const SleraBackButton(),
            title: const Text('Title'),
            actions: [
              SleraIconButton.tonal(
                appIcon: AppIcons.search,
                onPressed: () {},
              ),
              const SizedBox(width: AppSpacing.sm),
              SleraHeaderPopupButton<String>(
                appIcon: AppIcons.addCircle,
                onSelected: (_) {},
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'a', child: Text('Item A')),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final backButton = tester.widget<SleraIconButton>(
      find.descendant(
        of: find.byType(SleraBackButton),
        matching: find.byType(SleraIconButton),
      ),
    );
    expect(backButton.variant, SleraIconButtonVariant.tonal);
    expect(backButton.color, AppThemeExtension.light.surfaceAltColor);
    expect(find.byType(PopupMenuButton<String>), findsOneWidget);

    final backRect = tester.getRect(
      find.descendant(
        of: find.byType(SleraBackButton),
        matching: find.byWidgetPredicate(
          (w) => w is Material && w.shape is CircleBorder,
        ),
      ),
    );
    final popupRect = tester.getRect(
      find
          .descendant(
            of: find.byType(SleraHeaderPopupButton<String>),
            matching: find.byWidgetPredicate(
              (w) => w is Material && w.shape is CircleBorder,
            ),
          )
          .first,
    );
    final screenWidth = tester.getSize(find.byType(Scaffold)).width;

    expect(backRect.size, const Size(44, 44));
    expect(popupRect.size, const Size(44, 44));
    expect(backRect.left, AppSpacing.screenPadding);
    expect(screenWidth - popupRect.right, AppSpacing.screenPadding);
  });

  testWidgets('AppBottomSheet keeps screenPadding on header even when body contentPadding is zero', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: const Scaffold(
          body: AppBottomSheet(
            title: 'Comments',
            contentPadding: EdgeInsets.zero,
            scrollable: false,
            child: Text('Body'),
          ),
        ),
      ),
    );

    final titleTopLeft = tester.getTopLeft(find.text('Comments'));
    expect(titleTopLeft.dx, AppSpacing.screenPadding);
  });

  test('RecipeImportJob exposes multi-recipe and backwards-compatible single-recipe lists', () {
    final r1 = _dummyRecipe('r1', 'Dish 1');
    final r2 = _dummyRecipe('r2', 'Dish 2');
    final job = RecipeImportJob(
      id: 'job1',
      userId: 'u1',
      input: 'https://youtu.be/multi',
      status: RecipeImportStatus.imported,
      parsedRecipe: r1,
      parsedRecipes: [r1, r2],
      importedRecipeId: 'r1',
      importedRecipeIds: const ['r1', 'r2'],
      createdAt: DateTime(2026, 1, 1),
    );

    expect(job.allParsedRecipes.length, 2);
    expect(job.allImportedRecipeIds, ['r1', 'r2']);
  });

  testWidgets('AppBottomSheet and AdaptiveDialog enforce BouncingScrollPhysics', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: const Scaffold(
          body: AppBottomSheet(
            title: 'Scrollable Sheet',
            scrollable: true,
            child: Text('Body'),
          ),
        ),
      ),
    );

    final sheetScroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(sheetScroll.physics, isA<BouncingScrollPhysics>());

    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        home: Scaffold(
          body: AdaptiveDialog(
            title: 'Dialog',
            content: 'Body',
            actions: [
              AdaptiveDialogAction(
                onPressed: () {},
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );

    final dialogScroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(dialogScroll.physics, isA<BouncingScrollPhysics>());
  });
}
