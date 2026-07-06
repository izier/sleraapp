import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserPersonalization ownership', () {
    test('empty state can be associated with the current user', () {
      final personalization = UserPersonalization.empty(userId: 'user-1');

      expect(personalization.userId, 'user-1');
      expect(personalization.needsOnboarding, isTrue);
    });

    test('fromMap preserves the user that loaded the preferences', () {
      final personalization = UserPersonalization.fromMap(const {
        'isComplete': true,
        'region': 'Indonesia',
      }, userId: 'user-2');

      expect(personalization.userId, 'user-2');
      expect(personalization.isComplete, isTrue);
      expect(personalization.region, 'Indonesia');
    });

    test('copyWith can update completion without losing ownership', () {
      final personalization = UserPersonalization.empty(
        userId: 'user-3',
      ).copyWith(isComplete: true, wasSeen: true);

      expect(personalization.userId, 'user-3');
      expect(personalization.isComplete, isTrue);
      expect(personalization.wasSeen, isTrue);
      expect(personalization.needsOnboarding, isFalse);
    });
  });
}
