import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/slera_repost.dart';

/// Stream of all reposts made by a given user.
final userRepostsProvider =
    StreamProvider.autoDispose.family<List<SleraRepost>, String>((ref, userId) {
      if (userId.isEmpty) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('reposts')
          .orderBy('repostedAt', descending: true)
          .limit(60)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => SleraRepost.fromMap(doc.id, doc.data()))
                .toList();
          });
    });

/// Stream checking if the currently logged in user has reposted a specific item.
final isItemRepostedProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  targetId,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || targetId.isEmpty) {
    return Stream.value(false);
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('reposts')
      .doc(targetId)
      .snapshots()
      .map((doc) => doc.exists);
});

/// Controller to toggle reposting recipes and bites.
final repostControllerProvider = Provider((ref) => RepostController(ref));

class RepostController {
  const RepostController(this._ref);

  final Ref _ref;

  Future<bool> toggleRepost({
    required String targetId,
    required String targetType,
    required String targetTitle,
    String? targetImageUrl,
    String? originalAuthorId,
    String? originalAuthorName,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return false;

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('reposts')
        .doc(targetId);

    try {
      final docSnap = await docRef.get();
      if (docSnap.exists) {
        await docRef.delete();
        return false; // Removed repost
      } else {
        final repost = SleraRepost(
          id: targetId,
          userId: user.id,
          userDisplayName: user.displayName.isNotEmpty
              ? user.displayName
              : 'Chef',
          userAvatarUrl: user.avatarUrl,
          targetId: targetId,
          targetType: targetType,
          targetTitle: targetTitle,
          targetImageUrl: targetImageUrl,
          originalAuthorId: originalAuthorId,
          originalAuthorName: originalAuthorName,
          repostedAt: DateTime.now(),
        );
        await docRef.set(repost.toMap());
        return true; // Added repost
      }
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'repost',
        error: e,
        operation: 'toggleRepost($targetId)',
        stackTrace: st,
      );
      rethrow;
    }
  }
}
