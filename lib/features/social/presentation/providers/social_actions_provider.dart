import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/utils/latest_intent_coordinator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../meal_planning/data/models/meal_plan_entry_model.dart';
import '../../../recipe/data/services/recipe_social_state_hydrator.dart';
import '../../../../services/audio/sound_service.dart';

class RecipeSocialOverride {
  const RecipeSocialOverride({
    this.isLiked,
    this.likesDelta = 0,
    this.isSaved,
    this.isPlanned,
    this.isReposted,
    this.repostsDelta = 0,
    this.commentsDelta = 0,
  });

  final bool? isLiked;
  final int likesDelta;
  final bool? isSaved;
  final bool? isPlanned;
  final bool? isReposted;
  final int repostsDelta;
  final int commentsDelta;

  RecipeSocialOverride copyWith({
    bool? isLiked,
    int? likesDelta,
    bool? isSaved,
    bool? isPlanned,
    bool? isReposted,
    int? repostsDelta,
    int? commentsDelta,
  }) {
    return RecipeSocialOverride(
      isLiked: isLiked ?? this.isLiked,
      likesDelta: likesDelta ?? this.likesDelta,
      isSaved: isSaved ?? this.isSaved,
      isPlanned: isPlanned ?? this.isPlanned,
      isReposted: isReposted ?? this.isReposted,
      repostsDelta: repostsDelta ?? this.repostsDelta,
      commentsDelta: commentsDelta ?? this.commentsDelta,
    );
  }
}

class RecipeSocialOverridesNotifier
    extends Notifier<Map<String, RecipeSocialOverride>> {
  @override
  Map<String, RecipeSocialOverride> build() => const {};

  static String parentId(String recipeId) =>
      recipeId.contains('_var_') ? recipeId.split('_var_').first : recipeId;

  void update(
    String recipeId,
    RecipeSocialOverride Function(RecipeSocialOverride current) transform,
  ) {
    final key = parentId(recipeId);
    final current = state[key] ?? const RecipeSocialOverride();
    state = {...state, key: transform(current)};
  }
}

final recipeSocialOverridesProvider =
    NotifierProvider<
      RecipeSocialOverridesNotifier,
      Map<String, RecipeSocialOverride>
    >(RecipeSocialOverridesNotifier.new);

final userSavedRecipeIdsProvider = StreamProvider<Set<String>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <String>{});
  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('saved_recipes')
      .snapshots()
      .map((snap) => snap.docs.map((d) => d.id).toSet());
});

class SocialActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  String _parentRecipeId(String recipeId) =>
      recipeId.contains('_var_') ? recipeId.split('_var_').first : recipeId;

  Future<void> toggleBiteLike(String biteId, bool currentlyLiked) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || biteId.trim().isEmpty) return;

    final likeDoc = FirebaseFirestore.instance
        .collection('video_posts')
        .doc(biteId.trim())
        .collection('likes')
        .doc(user.id);

    try {
      if (currentlyLiked) {
        await likeDoc.delete();
      } else {
        ref.read(soundServiceProvider).play(
              SleraSound.socialLikeBookmark,
              haptic: SleraHaptic.light,
            );
        await likeDoc.set({
          'userId': user.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'video_posts',
        error: e,
        operation: 'toggleBiteLike($biteId)',
        stackTrace: st,
      );
      rethrow;
    }
  }

  Future<void> toggleBiteSave(
    String biteId,
    bool currentlySaved, {
    String? recipeId,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || biteId.trim().isEmpty) return;

    final biteDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('saved_bites')
        .doc(biteId.trim());

    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      final savedRecipeDoc = (recipeId != null && recipeId.isNotEmpty)
          ? db
                .collection('users')
                .doc(user.id)
                .collection('saved_recipes')
                .doc(recipeId)
          : null;

      if (currentlySaved) {
        batch.delete(biteDoc);
        if (savedRecipeDoc != null) {
          batch.delete(savedRecipeDoc);
        }
      } else {
        ref.read(soundServiceProvider).play(
              SleraSound.socialLikeBookmark,
              haptic: SleraHaptic.light,
            );
        batch.set(biteDoc, {
          'biteId': biteId.trim(),
          'recipeId': recipeId ?? '',
          'savedAt': FieldValue.serverTimestamp(),
        });
        if (savedRecipeDoc != null) {
          batch.set(savedRecipeDoc, {
            'recipeId': recipeId,
            'savedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      await batch.commit();
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'saved_bites',
        error: e,
        operation: 'toggleBiteSave($biteId)',
        stackTrace: st,
      );
      rethrow;
    }
  }

  static final LatestIntentCoordinator _toggleCoordinator =
      LatestIntentCoordinator();

  Future<void> toggleLike(String recipeId, bool currentlyLiked) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final parentId = _parentRecipeId(recipeId);
    final likeDoc = FirebaseFirestore.instance
        .collection('recipes')
        .doc(parentId)
        .collection('likes')
        .doc(user.id);
    final overrides = ref.read(recipeSocialOverridesProvider.notifier);
    final nextLiked = !currentlyLiked;
    overrides.update(
      parentId,
      (curr) => curr.copyWith(
        isLiked: nextLiked,
        likesDelta: curr.likesDelta + (nextLiked ? 1 : -1),
      ),
    );
    if (nextLiked) {
      ref.read(soundServiceProvider).play(
            SleraSound.socialLikeBookmark,
            haptic: SleraHaptic.light,
          );
    }

    await _toggleCoordinator.enqueue(
      key: 'like:${user.id}:$parentId',
      desired: nextLiked,
      commit: (targetLiked) async {
        if (!targetLiked) {
          await likeDoc.delete();
        } else {
          await likeDoc.set({
            'userId': user.id,
            'recipeId': parentId,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        RecipeSocialStateHydrator.invalidateRecipeState(
          userId: user.id,
          recipeId: parentId,
          isLiked: targetLiked,
        );
      },
      onRollback: (e, st) {
        overrides.update(
          parentId,
          (curr) => curr.copyWith(
            isLiked: currentlyLiked,
            likesDelta: curr.likesDelta + (nextLiked ? -1 : 1),
          ),
        );
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'recipes',
          error: e,
          operation: 'toggleLike($recipeId)',
          stackTrace: st,
        );
      },
    );
  }

  Future<void> toggleSave(String recipeId, bool currentlySaved) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final parentId = _parentRecipeId(recipeId);
    final userSaveDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('saved_recipes')
        .doc(parentId);
    final overrides = ref.read(recipeSocialOverridesProvider.notifier);
    final nextSaved = !currentlySaved;
    overrides.update(
      parentId,
      (curr) => curr.copyWith(isSaved: nextSaved),
    );
    if (nextSaved) {
      ref.read(soundServiceProvider).play(
            SleraSound.socialLikeBookmark,
            haptic: SleraHaptic.light,
          );
    }

    await _toggleCoordinator.enqueue(
      key: 'save:${user.id}:$parentId',
      desired: nextSaved,
      commit: (targetSaved) async {
        if (!targetSaved) {
          await userSaveDoc.delete();
        } else {
          await userSaveDoc.set({
            'recipeId': parentId,
            'savedAt': FieldValue.serverTimestamp(),
          });
        }
        RecipeSocialStateHydrator.invalidateRecipeState(
          userId: user.id,
          recipeId: parentId,
          isSaved: targetSaved,
        );
      },
      onRollback: (e, st) {
        overrides.update(
          parentId,
          (curr) => curr.copyWith(isSaved: currentlySaved),
        );
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'saved_recipes',
          error: e,
          operation: 'toggleSave($recipeId)',
          stackTrace: st,
        );
      },
    );
  }

  Future<void> togglePlan(
    String recipeId,
    bool currentlyPlanned, {
    String? type,
    DateTime? plannedFor,
    int servings = 1,
    bool leftoversPlanned = false,
    int leftoverServings = 0,
    List<String> assigneeIds = const [],
    double? budgetTarget,
    String? generatedShoppingGroupId,
    String shoppingGroupStatus = 'not_generated',
    String source = 'manual',
    Map<String, dynamic> trustSummary = const {},
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final parentId = _parentRecipeId(recipeId);
    final planDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(parentId);
    final overrides = ref.read(recipeSocialOverridesProvider.notifier);
    final nextPlanned = !(currentlyPlanned && type == null);
    overrides.update(
      parentId,
      (curr) => curr.copyWith(isPlanned: nextPlanned),
    );

    try {
      if (currentlyPlanned && type == null) {
        await planDoc.delete();

        final cooking = ref.read(cookingProvider);
        final sessionRecipeId = cooking.sessions.containsKey(parentId)
            ? parentId
            : recipeId;
        if (cooking.sessions.containsKey(sessionRecipeId)) {
          ref.read(cookingProvider.notifier).cancelCooking(sessionRecipeId);
        }
      } else {
        final householdId =
            user.currentHouseholdId != null && user.currentHouseholdId!.isNotEmpty
            ? user.currentHouseholdId!
            : 'private_${user.id}';
        await planDoc.set(
          MealPlanEntryModel.createMap(
            recipeId: parentId,
            type: type ?? 'planned',
            createdBy: user.id,
            householdId: householdId,
            servings: servings,
            plannedFor: plannedFor,
            leftoversPlanned: leftoversPlanned,
            leftoverServings: leftoverServings,
            assigneeIds: assigneeIds.isEmpty ? [user.id] : assigneeIds,
            budgetTarget: budgetTarget,
            currency: 'IDR',
            generatedShoppingGroupId: generatedShoppingGroupId,
            shoppingGroupStatus: shoppingGroupStatus,
            source: source,
            trustSummary: trustSummary,
          ),
        );
      }
      RecipeSocialStateHydrator.invalidateRecipeState(
        userId: user.id,
        recipeId: parentId,
        isPlanned: nextPlanned,
      );
    } catch (e) {
      overrides.update(
        parentId,
        (curr) => curr.copyWith(isPlanned: currentlyPlanned),
      );
      rethrow;
    }
  }

  Future<void> editComment(
    String targetId,
    String commentId,
    String newText, {
    String? parentId,
    String collectionName = 'recipes',
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || newText.trim().isEmpty) return;

    final resolvedId =
        collectionName == 'recipes' ? _parentRecipeId(targetId) : targetId;
    final doc = FirebaseFirestore.instance
        .collection(collectionName)
        .doc(resolvedId);
    final commentDoc = parentId == null
        ? doc.collection('comments').doc(commentId)
        : doc
              .collection('comments')
              .doc(parentId)
              .collection('replies')
              .doc(commentId);

    await commentDoc.update({
      'text': newText.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteComment(
    String targetId,
    String commentId, {
    String? parentId,
    String collectionName = 'recipes',
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final resolvedId =
        collectionName == 'recipes' ? _parentRecipeId(targetId) : targetId;
    final doc = FirebaseFirestore.instance
        .collection(collectionName)
        .doc(resolvedId);
    final commentDoc = parentId == null
        ? doc.collection('comments').doc(commentId)
        : doc
              .collection('comments')
              .doc(parentId)
              .collection('replies')
              .doc(commentId);

    await commentDoc.delete();
    if (collectionName == 'recipes' && parentId == null) {
      ref.read(recipeSocialOverridesProvider.notifier).update(
        resolvedId,
        (curr) => curr.copyWith(commentsDelta: curr.commentsDelta - 1),
      );
    }
  }

  Future<void> deleteRating(String ratingId) async {
    await FirebaseFirestore.instance
        .collection('recipe_ratings')
        .doc(ratingId)
        .delete();
  }

  Future<void> reportContent({
    required String contentId,
    required String contentType, // 'comment', 'rating', 'recipe', 'bite'
    required String reason,
    String? details,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    if (contentType == 'bite') {
      await FirebaseFirestore.instance.collection('video_reports').add({
        'postId': contentId,
        'reporterUserId': user.id,
        'reason': reason,
        'details': details,
        'status': 'pending_staff_review',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    await FirebaseFirestore.instance.collection('reports').add({
      'reporterId': user.id,
      'contentId': contentId,
      'contentType': contentType,
      'reason': reason,
      'details': details,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> blockUser(String targetUserId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('blocked_users')
        .doc(targetUserId)
        .set({'blockedAt': FieldValue.serverTimestamp()});
  }

  Future<void> unblockUser(String targetUserId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('blocked_users')
        .doc(targetUserId)
        .delete();
  }

  Future<void> postComment(
    String targetId,
    String text, {
    String? parentId,
    String collectionName = 'recipes',
    String? attachedRecipeId,
    String? attachedRecipeTitle,
    String? attachedRecipeImageUrl,
    String? photoUrl,
  }) async {
    final user = ref.read(authStateProvider).value;
    final cleanText = text.trim();
    final cleanRecipeId = attachedRecipeId?.trim();
    final hasRecipe = cleanRecipeId != null && cleanRecipeId.isNotEmpty;
    final cleanPhotoUrl = _sanitizeHttpsUrl(photoUrl);
    if (user == null ||
        (cleanText.isEmpty && !hasRecipe && cleanPhotoUrl == null)) {
      return;
    }

    final resolvedId =
        collectionName == 'recipes' ? _parentRecipeId(targetId) : targetId;
    final doc = FirebaseFirestore.instance
        .collection(collectionName)
        .doc(resolvedId);
    final commentDoc = parentId == null
        ? doc.collection('comments').doc()
        : doc.collection('comments').doc(parentId).collection('replies').doc();

    final cleanRecipeTitle = attachedRecipeTitle?.trim();
    final cleanRecipeImage = _sanitizeHttpsUrl(attachedRecipeImageUrl);

    await commentDoc.set({
      'userId': user.id,
      'username': user.username,
      'displayName': user.displayName,
      'avatarUrl': user.avatarUrl,
      'text': cleanText.length > 1000 ? cleanText.substring(0, 1000) : cleanText,
      'createdAt': FieldValue.serverTimestamp(),
      'likes': {},
      'likesCount': 0,
      'replyCount': 0,
      'parentId': parentId,
      'type': 'comment',
      if (hasRecipe)
        'attachedRecipeId': cleanRecipeId.length > 128
            ? cleanRecipeId.substring(0, 128)
            : cleanRecipeId,
      if (hasRecipe && cleanRecipeTitle != null && cleanRecipeTitle.isNotEmpty)
        'attachedRecipeTitle': cleanRecipeTitle.length > 300
            ? cleanRecipeTitle.substring(0, 300)
            : cleanRecipeTitle,
      if (hasRecipe && cleanRecipeImage != null)
        'attachedRecipeImageUrl': cleanRecipeImage,
      'photoUrl': ?cleanPhotoUrl,
    });

    if (collectionName == 'recipes' && parentId == null) {
      ref.read(recipeSocialOverridesProvider.notifier).update(
        resolvedId,
        (curr) => curr.copyWith(commentsDelta: curr.commentsDelta + 1),
      );
    }
  }

  static String? _sanitizeHttpsUrl(String? raw) {
    final clean = raw?.trim() ?? '';
    if (clean.isEmpty || clean.length > 1000 || !clean.startsWith('https://')) {
      return null;
    }
    return clean;
  }

  Future<void> toggleCommentLike(
    String targetId,
    String commentId,
    bool currentlyLiked, {
    String? parentId,
    String collectionName = 'recipes',
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final resolvedId =
        collectionName == 'recipes' ? _parentRecipeId(targetId) : targetId;
    final doc = FirebaseFirestore.instance
        .collection(collectionName)
        .doc(resolvedId);

    final likeDoc = parentId == null
        ? doc
              .collection('comments')
              .doc(commentId)
              .collection('likes')
              .doc(user.id)
        : doc
              .collection('comments')
              .doc(parentId)
              .collection('replies')
              .doc(commentId)
              .collection('likes')
              .doc(user.id);

    if (currentlyLiked) {
      await likeDoc.delete();
    } else {
      await likeDoc.set({
        'userId': user.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}

final socialActionsProvider = NotifierProvider<SocialActionsNotifier, void>(() {
  return SocialActionsNotifier();
});

final isBiteLikedProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  biteId,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || biteId.trim().isEmpty) {
    return Stream.value(false);
  }

  return FirebaseFirestore.instance
      .collection('video_posts')
      .doc(biteId.trim())
      .collection('likes')
      .doc(userId)
      .snapshots()
      .map((doc) => doc.exists);
});

final isBiteSavedProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  biteId,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || biteId.trim().isEmpty) {
    return Stream.value(false);
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('saved_bites')
      .doc(biteId.trim())
      .snapshots()
      .map((doc) => doc.exists);
});

final blockedUsersProvider = StreamProvider<Set<String>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value({});

  return FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .collection('blocked_users')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
});

class RecipeComment {
  RecipeComment({
    required this.id,
    required this.userId,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.text,
    required this.createdAt,
    this.likesCount = 0,
    this.isLikedByMe = false,
    this.replyCount = 0,
    this.parentId,
    this.attachedRecipeId,
    this.attachedRecipeTitle,
    this.attachedRecipeImageUrl,
    this.photoUrl,
  });

  factory RecipeComment.fromMap(
    String id,
    Map<String, dynamic> data, {
    required String? currentUserId,
    String? parentId,
  }) {
    final likes = data['likes'] as Map? ?? {};
    final attachedId = data['attachedRecipeId']?.toString().trim();
    final attachedTitle = data['attachedRecipeTitle']?.toString().trim();
    final attachedImage = data['attachedRecipeImageUrl']?.toString().trim();
    final photo = data['photoUrl']?.toString().trim();

    return RecipeComment(
      id: id,
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      displayName: data['displayName'] ?? '',
      avatarUrl: data['avatarUrl'],
      text: data['text'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      likesCount: data['likesCount'] ?? 0,
      isLikedByMe: currentUserId != null && likes[currentUserId] == true,
      replyCount: data['replyCount'] ?? 0,
      parentId: parentId,
      attachedRecipeId: attachedId != null && attachedId.isNotEmpty
          ? attachedId
          : null,
      attachedRecipeTitle: attachedTitle != null && attachedTitle.isNotEmpty
          ? attachedTitle
          : null,
      attachedRecipeImageUrl: attachedImage != null && attachedImage.isNotEmpty
          ? attachedImage
          : null,
      photoUrl: photo != null && photo.isNotEmpty ? photo : null,
    );
  }

  final String id;
  final String userId;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String text;
  final DateTime createdAt;
  final int likesCount;
  final bool isLikedByMe;
  final int replyCount;
  final String? parentId;
  final String? attachedRecipeId;
  final String? attachedRecipeTitle;
  final String? attachedRecipeImageUrl;
  final String? photoUrl;

  bool get hasAttachedRecipe =>
      attachedRecipeId != null && attachedRecipeId!.isNotEmpty;
  bool get hasPhoto => photoUrl != null && photoUrl!.isNotEmpty;
}

final threadCommentsProvider = StreamProvider.autoDispose
    .family<List<RecipeComment>, ({String collectionName, String docId})>((
      ref,
      target,
    ) {
      final userId = ref.watch(currentUserIdProvider);
      final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};

      final resolvedId =
          target.collectionName == 'recipes' && target.docId.contains('_var_')
          ? target.docId.split('_var_').first
          : target.docId;

      return FirebaseFirestore.instance
          .collection(target.collectionName)
          .doc(resolvedId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map(
                  (doc) => RecipeComment.fromMap(
                    doc.id,
                    doc.data(),
                    currentUserId: userId,
                  ),
                )
                .where((c) => !blockedUsers.contains(c.userId))
                .toList();
          });
    });

final threadRepliesProvider = StreamProvider.autoDispose
    .family<
      List<RecipeComment>,
      ({String collectionName, String docId, String commentId})
    >((ref, arg) {
      final userId = ref.watch(currentUserIdProvider);
      final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};

      final resolvedId =
          arg.collectionName == 'recipes' && arg.docId.contains('_var_')
          ? arg.docId.split('_var_').first
          : arg.docId;

      return FirebaseFirestore.instance
          .collection(arg.collectionName)
          .doc(resolvedId)
          .collection('comments')
          .doc(arg.commentId)
          .collection('replies')
          .orderBy('createdAt', descending: false)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map(
                  (doc) => RecipeComment.fromMap(
                    doc.id,
                    doc.data(),
                    currentUserId: userId,
                    parentId: arg.commentId,
                  ),
                )
                .where((c) => !blockedUsers.contains(c.userId))
                .toList();
          });
    });

final recipeCommentsProvider = StreamProvider.autoDispose
    .family<List<RecipeComment>, String>((ref, recipeId) {
      return ref.watch(
        threadCommentsProvider((
          collectionName: 'recipes',
          docId: recipeId,
        )).future,
      ).asStream();
    });

final commentRepliesProvider = StreamProvider.autoDispose
    .family<
      List<RecipeComment>,
      ({String recipeId, String commentId})
    >((ref, arg) {
      final userId = ref.watch(currentUserIdProvider);
      final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};

      final realRecipeId = arg.recipeId.contains('_var_')
          ? arg.recipeId.split('_var_').first
          : arg.recipeId;

      return FirebaseFirestore.instance
          .collection('recipes')
          .doc(realRecipeId)
          .collection('comments')
          .doc(arg.commentId)
          .collection('replies')
          .orderBy('createdAt', descending: false)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map(
                  (doc) => RecipeComment.fromMap(
                    doc.id,
                    doc.data(),
                    currentUserId: userId,
                    parentId: arg.commentId,
                  ),
                )
                .where((c) => !blockedUsers.contains(c.userId))
                .toList();
          });
    });
