import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/profile/domain/entities/household.dart';

void main() {
  group('Household Domain Entity Tests', () {
    test('instantiates with all properties correctly', () {
      final now = DateTime.now();
      final household = Household(
        id: 'hh_test_123',
        name: 'Beach Villa',
        ownerId: 'user_owner',
        memberIds: ['user_owner', 'user_member'],
        createdAt: now,
      );

      expect(household.id, 'hh_test_123');
      expect(household.name, 'Beach Villa');
      expect(household.ownerId, 'user_owner');
      expect(household.memberIds, ['user_owner', 'user_member']);
      expect(household.memberCount, 2);
      expect(household.isOwner('user_owner'), isTrue);
      expect(household.isOwner('user_member'), isFalse);
      expect(household.isMember('user_member'), isTrue);
      expect(household.isMember('user_stranger'), isFalse);
      expect(household.createdAt, now);
      expect(household.updatedAt, isNull);
    });
  });
}
