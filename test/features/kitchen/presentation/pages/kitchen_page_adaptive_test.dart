import 'package:bumbu/features/kitchen/presentation/pages/kitchen_page.dart';
import 'package:bumbu/features/pantry/presentation/pages/pantry_page.dart';
import 'package:bumbu/features/shopping/presentation/pages/shopping_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kitchenUsesSplitWorkspaceForWidth', () {
    test('keeps phone and medium widths in the tabbed layout', () {
      expect(kitchenUsesSplitWorkspaceForWidth(320), isFalse);
      expect(kitchenUsesSplitWorkspaceForWidth(599), isFalse);
      expect(kitchenUsesSplitWorkspaceForWidth(839), isFalse);
    });

    test('uses the split kitchen workspace on expanded widths and above', () {
      expect(kitchenUsesSplitWorkspaceForWidth(840), isTrue);
      expect(kitchenUsesSplitWorkspaceForWidth(1200), isTrue);
    });
  });

  group('standalone kitchen routes', () {
    test('bound pantry and shopping content from medium widths upward', () {
      expect(pantryStandaloneUsesBoundedContentForWidth(599), isFalse);
      expect(shoppingStandaloneUsesBoundedContentForWidth(599), isFalse);
      expect(pantryStandaloneUsesBoundedContentForWidth(600), isTrue);
      expect(shoppingStandaloneUsesBoundedContentForWidth(600), isTrue);
    });
  });
}
