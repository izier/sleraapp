import 'package:cloud_firestore/cloud_firestore.dart';

enum HouseholdInviteStatus {
  pending,
  accepted,
  declined,
  cancelled;

  static HouseholdInviteStatus fromString(String? val) {
    return switch (val?.toLowerCase()) {
      'accepted' => HouseholdInviteStatus.accepted,
      'declined' => HouseholdInviteStatus.declined,
      'cancelled' => HouseholdInviteStatus.cancelled,
      _ => HouseholdInviteStatus.pending,
    };
  }
}

class HouseholdInvitation {
  const HouseholdInvitation({
    required this.id,
    required this.householdId,
    required this.householdName,
    required this.inviterId,
    required this.inviterName,
    required this.invitedUserId,
    required this.invitedUsername,
    required this.status,
    required this.createdAt,
  });

  factory HouseholdInvitation.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final timestamp = data['createdAt'] as Timestamp?;
    return HouseholdInvitation(
      id: doc.id,
      householdId: data['householdId']?.toString() ?? '',
      householdName: data['householdName']?.toString() ?? 'Kitchen',
      inviterId: data['inviterId']?.toString() ?? '',
      inviterName: data['inviterName']?.toString() ?? 'Kitchen Owner',
      invitedUserId: data['invitedUserId']?.toString() ?? '',
      invitedUsername: data['invitedUsername']?.toString() ?? '',
      status: HouseholdInviteStatus.fromString(data['status']?.toString()),
      createdAt: timestamp?.toDate() ?? DateTime.now(),
    );
  }

  final String id;
  final String householdId;
  final String householdName;
  final String inviterId;
  final String inviterName;
  final String invitedUserId;
  final String invitedUsername;
  final HouseholdInviteStatus status;
  final DateTime createdAt;
}
