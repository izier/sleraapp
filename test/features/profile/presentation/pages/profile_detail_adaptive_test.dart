import 'package:bumbu/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:bumbu/features/profile/presentation/pages/profile_page.dart';
import 'package:bumbu/features/profile/presentation/pages/social_user_list_page.dart';
import 'package:bumbu/features/profile/presentation/pages/user_profile_detail_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('profile detail adaptive helpers', () {
    test('keep compact widths fluid', () {
      expect(profileUsesBoundedContentForWidth(319), isFalse);
      expect(editProfileUsesBoundedContentForWidth(599), isFalse);
      expect(socialUserListUsesBoundedContentForWidth(599), isFalse);
      expect(userProfileDetailUsesBoundedContentForWidth(599), isFalse);
    });

    test('bound content from medium widths upward', () {
      expect(profileUsesBoundedContentForWidth(600), isTrue);
      expect(editProfileUsesBoundedContentForWidth(840), isTrue);
      expect(socialUserListUsesBoundedContentForWidth(1200), isTrue);
      expect(userProfileDetailUsesBoundedContentForWidth(1200), isTrue);
    });
  });
}
