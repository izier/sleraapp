import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/group_cook_session.dart';

final activeHouseholdGroupCooksProvider =
    StreamProvider.family.autoDispose<List<GroupCookSession>, String>((ref, householdId) {
      if (householdId.trim().isEmpty) {
        return Stream.value(const <GroupCookSession>[]);
      }

      return FirebaseFirestore.instance
          .collection('group_cook_sessions')
          .where('householdId', isEqualTo: householdId)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => GroupCookSession.fromMap(doc.id, doc.data()))
                .toList(),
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
    if (user == null || user.currentHouseholdId == null) return null;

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

    await docRef.set(session.toMap());
    return docRef.id;
  }

  Future<void> joinSession(String sessionId) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists) return;

    final session = GroupCookSession.fromMap(snapshot.id, snapshot.data()!);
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
      await docRef.update({
        'coChefs': updatedChefs.map((c) => c.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> updateSyncedStep(String sessionId, int stepIndex) async {
    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    await docRef.update({
      'currentStepIndex': stepIndex,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignStepToSelf(String sessionId, int stepIndex) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('group_cook_sessions').doc(sessionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists) return;

    final session = GroupCookSession.fromMap(snapshot.id, snapshot.data()!);
    final updatedChefs = session.coChefs.map((chef) {
      if (chef.userId == user.id) {
        return chef.copyWith(assignedStepIndex: stepIndex);
      }
      return chef;
    }).toList();

    await docRef.update({
      'coChefs': updatedChefs.map((c) => c.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
