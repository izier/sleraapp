import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/utils/latest_intent_coordinator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../domain/entities/slera_repost.dart';
import 'social_actions_provider.dart';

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
  static final LatestIntentCoordinator _repostCoordinator =
      LatestIntentCoordinator();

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

    final isRecipe = targetType == 'recipe';
    final isPost = targetType == 'post';
    final recipeOverrides = isRecipe
        ? _ref.read(recipeSocialOverridesProvider.notifier)
        : null;
    final postOverrides = isPost
        ? _ref.read(plateSocialOverridesProvider.notifier)
        : null;
    bool? knownReposted;
    if (isRecipe) {
      final parentKey = RecipeSocialOverridesNotifier.parentId(targetId);
      knownReposted =
          _ref.read(recipeSocialOverridesProvider)[parentKey]?.isReposted ??
          _ref.read(isItemRepostedProvider(targetId)).value;
    } else if (isPost) {
      knownReposted =
          _ref.read(plateSocialOverridesProvider)[targetId]?.isReposted ??
          _ref.read(isItemRepostedProvider(targetId)).value;
    }

    var updatedOptimistically = false;
    bool nextReposted = false;

    try {
      final currentlyReposted =
          knownReposted ?? (await docRef.get()).exists;
      nextReposted = !currentlyReposted;

      if (recipeOverrides != null) {
        recipeOverrides.update(
          targetId,
          (curr) => curr.copyWith(
            isReposted: nextReposted,
            repostsDelta: curr.repostsDelta + (nextReposted ? 1 : -1),
          ),
        );
        updatedOptimistically = true;
      } else if (postOverrides != null) {
        postOverrides.update(
          targetId,
          (curr) => curr.copyWith(
            isReposted: nextReposted,
            repostsDelta: curr.repostsDelta + (nextReposted ? 1 : -1),
          ),
        );
        updatedOptimistically = true;
      }

      await _repostCoordinator.enqueue(
        key: 'repost:${user.id}:$targetId',
        desired: nextReposted,
        commit: (targetValue) async {
          if (!targetValue) {
            await docRef.delete();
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
          }
        },
        onRollback: (e, st) {
          if (updatedOptimistically) {
            if (recipeOverrides != null) {
              recipeOverrides.update(
                targetId,
                (curr) => curr.copyWith(
                  isReposted: !nextReposted,
                  repostsDelta: curr.repostsDelta + (nextReposted ? -1 : 1),
                ),
              );
            } else if (postOverrides != null) {
              postOverrides.update(
                targetId,
                (curr) => curr.copyWith(
                  isReposted: !nextReposted,
                  repostsDelta: curr.repostsDelta + (nextReposted ? -1 : 1),
                ),
              );
            }
          }
          FirestorePermissionLogger.logIfPermissionDenied(
            feature: 'repost',
            error: e,
            operation: 'toggleRepost($targetId)',
            stackTrace: st,
          );
        },
      );
      return nextReposted;
    } catch (e, st) {
      if (updatedOptimistically) {
        if (recipeOverrides != null) {
          recipeOverrides.update(
            targetId,
            (curr) => curr.copyWith(
              isReposted: !nextReposted,
              repostsDelta: curr.repostsDelta + (nextReposted ? -1 : 1),
            ),
          );
        } else if (postOverrides != null) {
          postOverrides.update(
            targetId,
            (curr) => curr.copyWith(
              isReposted: !nextReposted,
              repostsDelta: curr.repostsDelta + (nextReposted ? -1 : 1),
            ),
          );
        }
      }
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
