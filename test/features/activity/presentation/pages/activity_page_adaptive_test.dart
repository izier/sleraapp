import 'package:slera/features/activity/presentation/pages/activity_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('activityUsesSplitWorkspaceForWidth', () {
    test('keeps phone and medium widths in the tabbed activity layout', () {
      expect(activityUsesSplitWorkspaceForWidth(320), isFalse);
      expect(activityUsesSplitWorkspaceForWidth(599), isFalse);
      expect(activityUsesSplitWorkspaceForWidth(839), isFalse);
    });

    test('uses split activity workspace on expanded widths and above', () {
      expect(activityUsesSplitWorkspaceForWidth(840), isTrue);
      expect(activityUsesSplitWorkspaceForWidth(1200), isTrue);
    });
  });
}
