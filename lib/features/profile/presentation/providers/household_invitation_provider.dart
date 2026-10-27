import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/household_invitation.dart';

/// Live stream of pending invitations addressed to the current logged-in user.
final pendingHouseholdInvitationsProvider =
    StreamProvider<List<HouseholdInvitation>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream.value(const <HouseholdInvitation>[]);
  }

  return FirebaseFirestore.instance
      .collection('household_invitations')
      .where('invitedUserId', isEqualTo: user.id)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map(HouseholdInvitation.fromDoc).toList();
  });
});

/// Live stream of pending invitations SENT from a specific household (visible to owner).
final outgoingHouseholdInvitationsProvider =
    StreamProvider.family<List<HouseholdInvitation>, String>((
  ref,
  householdId,
) {
  if (householdId.isEmpty) {
    return Stream.value(const <HouseholdInvitation>[]);
  }

  return FirebaseFirestore.instance
      .collection('household_invitations')
      .where('householdId', isEqualTo: householdId)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map(HouseholdInvitation.fromDoc).toList();
  });
});

/// Service for accepting, declining, and cancelling invitations.
class HouseholdInvitationService {
  const HouseholdInvitationService();

  Future<void> acceptInvite(String inviteId) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('accepthouseholdinvite'),
      data: {'inviteId': inviteId},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
  }

  Future<void> declineInvite(String inviteId) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('declinehouseholdinvite'),
      data: {'inviteId': inviteId},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
  }

  Future<void> cancelInvite(String inviteId) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('cancelhouseholdinvite'),
      data: {'inviteId': inviteId},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
  }
}

final householdInvitationServiceProvider =
    Provider<HouseholdInvitationService>((ref) {
  return const HouseholdInvitationService();
});
