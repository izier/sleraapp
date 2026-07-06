import 'package:slera/features/recipe/presentation/pages/recipe_detail_page.dart';
import 'package:slera/features/recipe/presentation/pages/recipe_editor_page.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
