import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../domain/entities/household_invitation.dart';

/// Live stream of pending invitations addressed to the current logged-in user.
final pendingHouseholdInvitationsProvider =
    StreamProvider<List<HouseholdInvitation>>((ref) {
      final uid = verifiedAuthenticatedUid(ref);
      if (uid == null) {
        return Stream.value(const <HouseholdInvitation>[]);
      }

      return resilientFirestoreStream(
        FirebaseFirestore.instance
            .collection('household_invitations')
            .where('invitedUserId', isEqualTo: uid)
            .where('status', isEqualTo: 'pending')
            .snapshots()
            .map((snapshot) {
              return snapshot.docs.map(HouseholdInvitation.fromDoc).toList();
            }),
        fallback: const <HouseholdInvitation>[],
        contextLabel: 'household_invitations:pending',
      );
    });

/// Live stream of pending invitations SENT by the current user for [householdId].
///
/// Queries by `inviterId` (required by `firestore.rules` read constraints) and
/// filters `householdId` and `status == 'pending'` client-side so Firestore can
/// prove rule satisfaction without needing additional composite indexes.
final outgoingHouseholdInvitationsProvider =
    StreamProvider.family<List<HouseholdInvitation>, String>((
      ref,
      householdId,
    ) {
      final uid = verifiedAuthenticatedUid(ref);
      if (uid == null || householdId.isEmpty) {
        return Stream.value(const <HouseholdInvitation>[]);
      }

      return resilientFirestoreStream(
        FirebaseFirestore.instance
            .collection('household_invitations')
            .where('inviterId', isEqualTo: uid)
            .snapshots()
            .map((snapshot) {
              return snapshot.docs
                  .map(HouseholdInvitation.fromDoc)
                  .where(
                    (invite) =>
                        invite.householdId == householdId &&
                        invite.status == HouseholdInviteStatus.pending,
                  )
                  .toList();
            }),
        fallback: const <HouseholdInvitation>[],
        contextLabel: 'household_invitations:outgoing',
      );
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

final householdInvitationServiceProvider = Provider<HouseholdInvitationService>(
  (ref) {
    return const HouseholdInvitationService();
  },
);
