import 'package:bumbu/features/profile/presentation/pages/profile_menu_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('profileSettingsUsesSplitPaneForWidth', () {
    test('keeps phone and medium widths in route-based settings', () {
      expect(profileSettingsUsesSplitPaneForWidth(320), isFalse);
      expect(profileSettingsUsesSplitPaneForWidth(599), isFalse);
      expect(profileSettingsUsesSplitPaneForWidth(839), isFalse);
    });

    test('uses split settings panes on expanded widths and above', () {
      expect(profileSettingsUsesSplitPaneForWidth(840), isTrue);
      expect(profileSettingsUsesSplitPaneForWidth(1200), isTrue);
    });
  });
}
