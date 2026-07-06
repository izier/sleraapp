import 'package:slera/features/profile/presentation/pages/household_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('householdSettingsUsesSplitPaneForWidth', () {
    test('keeps phone and medium widths in standalone route mode', () {
      expect(householdSettingsUsesSplitPaneForWidth(320), isFalse);
      expect(householdSettingsUsesSplitPaneForWidth(599), isFalse);
      expect(householdSettingsUsesSplitPaneForWidth(839), isFalse);
    });

    test('uses split-pane embedding on expanded widths and above', () {
      expect(householdSettingsUsesSplitPaneForWidth(840), isTrue);
      expect(householdSettingsUsesSplitPaneForWidth(1200), isTrue);
    });
  });
}
