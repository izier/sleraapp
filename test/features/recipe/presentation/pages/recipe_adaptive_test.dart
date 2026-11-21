import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/slera_icons.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_editor_page.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

void main() {
  group('recipeDetailUsesTwoPaneForWidth', () {
    test('keeps phone and medium widths in the single-column detail flow', () {
      expect(recipeDetailUsesTwoPaneForWidth(320), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(599), isFalse);
      expect(recipeDetailUsesTwoPaneForWidth(839), isFalse);
    });

    test('uses two-pane detail affordance on expanded widths and above', () {
      expect(recipeDetailUsesTwoPaneForWidth(840), isTrue);
      expect(recipeDetailUsesTwoPaneForWidth(1200), isTrue);
    });
  });

  group('recipeEditorUsesBoundedContentForWidth', () {
    test('bounds editor content from medium widths upward', () {
      expect(recipeEditorUsesBoundedContentForWidth(390), isFalse);
      expect(recipeEditorUsesBoundedContentForWidth(600), isTrue);
      expect(recipeEditorUsesBoundedContentForWidth(1200), isTrue);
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
  });

  group('clampRecipeOverlayPlayerHeight', () {
    test('does not throw when screenHeight is below the 80px minimum', () {
      expect(clampRecipeOverlayPlayerHeight(120, 0), 80.0);
      expect(clampRecipeOverlayPlayerHeight(40, 60), 80.0);
      expect(clampRecipeOverlayPlayerHeight(240, 844), 240.0);
      expect(clampRecipeOverlayPlayerHeight(960, 844), 844.0);
    });
  });
}
