import 'package:bumbu/features/cooking/presentation/pages/cooking_mode_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cookingUsesWideStationForWidth', () {
    test('keeps phone and medium widths in the sheet-based layout', () {
      expect(cookingUsesWideStationForWidth(320), isFalse);
      expect(cookingUsesWideStationForWidth(599), isFalse);
      expect(cookingUsesWideStationForWidth(839), isFalse);
    });

    test('uses the wide cooking station on expanded widths and above', () {
      expect(cookingUsesWideStationForWidth(840), isTrue);
      expect(cookingUsesWideStationForWidth(1200), isTrue);
    });
  });
}
