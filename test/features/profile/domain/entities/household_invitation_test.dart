import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/profile/domain/entities/household_invitation.dart';

void main() {
  group('HouseholdInviteStatus', () {
    test('fromString parses accepted', () {
      expect(
        HouseholdInviteStatus.fromString('accepted'),
        HouseholdInviteStatus.accepted,
      );
      expect(
        HouseholdInviteStatus.fromString('ACCEPTED'),
        HouseholdInviteStatus.accepted,
      );
    });

    test('fromString parses declined', () {
      expect(
        HouseholdInviteStatus.fromString('declined'),
        HouseholdInviteStatus.declined,
      );
      expect(
        HouseholdInviteStatus.fromString('DECLINED'),
        HouseholdInviteStatus.declined,
      );
    });

    test('fromString parses cancelled', () {
      expect(
        HouseholdInviteStatus.fromString('cancelled'),
        HouseholdInviteStatus.cancelled,
      );
      expect(
        HouseholdInviteStatus.fromString('CANCELLED'),
        HouseholdInviteStatus.cancelled,
      );
    });

    test('fromString defaults to pending for other or null', () {
      expect(
        HouseholdInviteStatus.fromString('pending'),
        HouseholdInviteStatus.pending,
      );
      expect(
        HouseholdInviteStatus.fromString('unknown_val'),
        HouseholdInviteStatus.pending,
      );
      expect(
        HouseholdInviteStatus.fromString(null),
        HouseholdInviteStatus.pending,
      );
    });
  });

  group('HouseholdInvitation Model', () {
    test('instantiates correctly with all fields', () {
      final now = DateTime.now();
      final invite = HouseholdInvitation(
        id: 'hh1_u2',
        householdId: 'hh1',
        householdName: 'Family Kitchen',
        inviterId: 'u1',
        inviterName: 'Chef Gordon',
        invitedUserId: 'u2',
        invitedUsername: 'souschef',
        status: HouseholdInviteStatus.pending,
        createdAt: now,
      );

      expect(invite.id, 'hh1_u2');
      expect(invite.householdId, 'hh1');
      expect(invite.householdName, 'Family Kitchen');
      expect(invite.inviterId, 'u1');
      expect(invite.inviterName, 'Chef Gordon');
      expect(invite.invitedUserId, 'u2');
      expect(invite.invitedUsername, 'souschef');
      expect(invite.status, HouseholdInviteStatus.pending);
      expect(invite.createdAt, now);
    });
  });
}
