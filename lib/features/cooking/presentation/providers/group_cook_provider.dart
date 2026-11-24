import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../../core/utils/logger.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/group_cook_session.dart';

/// Solo accounts use synthetic `private_<uid>` IDs without a shared Firestore
/// household document, so multi-chef group cook sessions are only active for
/// real shared household IDs.
bool isSharedHouseholdId(String? householdId) {
  if (householdId == null) return false;
  final trimmed = householdId.trim();
  return trimmed.isNotEmpty && !trimmed.startsWith('private_');
}

final activeHouseholdGroupCooksProvider =
    StreamProvider.family.autoDispose<List<GroupCookSession>, String>((ref, householdId) {
      if (!isSharedHouseholdId(householdId) ||
          verifiedAuthenticatedUid(ref) == null) {
        return Stream.value(const <GroupCookSession>[]);
      }

      final stream = FirebaseFirestore.instance
          .collection('group_cook_sessions')
          .where('householdId', isEqualTo: householdId)
          .snapshots()
          .handleError(
            (error, stackTrace) {},
            test: (error) {
              FirestorePermissionLogger.logIfPermissionDenied(
                feature: 'GroupCookSessions',
                operation: 'listenActiveSessions',
                path: 'group_cook_sessions?householdId=$householdId',
                error: error,
              );
              // Let the error propagate to resilientFirestoreStream so it emits
              // the fallback list instead of leaving listeners in a loading state.
              return false;
            },
          )
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => GroupCookSession.fromMap(doc.id, doc.data()))
                .toList(),
          );

      return resilientFirestoreStream(
        stream,
        fallback: const <GroupCookSession>[],
        contextLabel: 'GroupCookSessions($householdId)',
      );
    });

final groupCookControllerProvider = Provider.autoDispose<GroupCookController>((ref) {
  return GroupCookController(ref);
});

class GroupCookController {
  const GroupCookController(this._ref);

  final Ref _ref;

  Future<String?> startSession({
    required String recipeId,
    required String recipeTitle,
  }) async {
    final user = _ref.read(authStateProvider).value;
    final householdId = user?.currentHouseholdId;
    if (user == null || !isSharedHouseholdId(householdId)) return null;

    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc();
    final hostChef = GroupCookChef(
      userId: user.id,
      displayName: user.displayName.isNotEmpty ? user.displayName : 'Host Chef',
      avatarUrl: user.avatarUrl,
      assignedStepIndex: 0,
      joinedAt: DateTime.now(),
    );

    final session = GroupCookSession(
      id: docRef.id,
      householdId: user.currentHouseholdId!,
      recipeId: recipeId,
      recipeTitle: recipeTitle,
      hostUserId: user.id,
      coChefs: [hostChef],
      currentStepIndex: 0,
      updatedAt: DateTime.now(),
    );

    try {
      await docRef.set(session.toMap());
      return docRef.id;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'startSession',
        path: 'group_cook_sessions/${docRef.id}',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to start group cook session for $recipeId', e, st);
      return null;
    }
  }

  Future<void> joinSession(String sessionId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    try {
      await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(docRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) return;

        final session = GroupCookSession.fromMap(snapshot.id, data);
        final existingIndex = session.coChefs.indexWhere((c) => c.userId == user.id);

        if (existingIndex < 0) {
          final newChef = GroupCookChef(
            userId: user.id,
            displayName: user.displayName.isNotEmpty ? user.displayName : 'Chef',
            avatarUrl: user.avatarUrl,
            assignedStepIndex: session.currentStepIndex,
            joinedAt: DateTime.now(),
          );

          final updatedChefs = [...session.coChefs, newChef];
          transaction.update(docRef, {
            'coChefs': updatedChefs.map((c) => c.toMap()).toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'joinSession',
        path: 'group_cook_sessions/$sessionId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to join group cook session $sessionId', e, st);
    }
  }

  Future<void> updateSyncedStep(String sessionId, int stepIndex) async {
    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    try {
      await docRef.update({
        'currentStepIndex': stepIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'updateSyncedStep',
        path: 'group_cook_sessions/$sessionId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to update synced step in group cook session $sessionId', e, st);
    }
  }

  Future<void> assignStepToSelf(String sessionId, int stepIndex) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    try {
      await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(docRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) return;

        final session = GroupCookSession.fromMap(snapshot.id, data);
        final updatedChefs = session.coChefs.map((chef) {
          if (chef.userId == user.id) {
            return chef.copyWith(assignedStepIndex: stepIndex);
          }
          return chef;
        }).toList();

        transaction.update(docRef, {
          'coChefs': updatedChefs.map((c) => c.toMap()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'assignStepToSelf',
        path: 'group_cook_sessions/$sessionId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to assign step in group cook session $sessionId', e, st);
    }
  }

  Future<bool> endSession(String sessionId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || sessionId.trim().isEmpty) return false;

    try {
      final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
      await docRef.delete();
      return true;
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'endSession',
        path: 'group_cook_sessions/$sessionId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to end group cook session $sessionId', e, st);
      return false;
    }
  }

  Future<void> leaveSession(String sessionId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null || sessionId.trim().isEmpty) return;

    try {
      final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
      final snapshot = await docRef.get();
      if (!snapshot.exists) return;

      final session = GroupCookSession.fromMap(snapshot.id, snapshot.data()!);
      if (session.hostUserId == user.id && session.coChefs.length <= 1) {
        await docRef.delete();
        return;
      }

      final updatedChefs = session.coChefs.where((c) => c.userId != user.id).toList();
      await docRef.update({
        'coChefs': updatedChefs.map((c) => c.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'GroupCookSessions',
        operation: 'leaveSession',
        path: 'group_cook_sessions/$sessionId',
        error: e,
        stackTrace: st,
      );
      Logger.error('Failed to leave group cook session $sessionId', e, st);
    }
  }
}
