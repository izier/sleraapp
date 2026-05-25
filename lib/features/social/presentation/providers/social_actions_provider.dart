import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../activity/domain/entities/user_notification.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';

class SocialActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> toggleLike(String recipeId, bool currentlyLiked) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final batch = FirebaseFirestore.instance.batch();

    if (currentlyLiked) {
      batch.update(doc, {
        'likesCount': FieldValue.increment(-1),
        'likes.${user.id}': FieldValue.delete(),
      });
    } else {
      batch.update(doc, {
        'likesCount': FieldValue.increment(1),
        'likes.${user.id}': true,
      });

      // Item 6: Notification for like
      final recipeDoc = await doc.get();
      final authorId = recipeDoc.data()?['authorId'] as String?;
      final recipeTitle = recipeDoc.data()?['title'] as String? ?? 'your recipe';
      
      if (authorId != null && authorId != user.id) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'userId': authorId,
          'title': 'New Like!',
          'body': '${user.displayName.isNotEmpty ? user.displayName : user.username} liked $recipeTitle',
          'type': NotificationType.system.name,
          'timestamp': FieldValue.serverTimestamp(),
          'isRead': false,
          'metadata': {
            'recipeId': recipeId,
            'likerId': user.id,
          },
        });
      }
    }

    await batch.commit();
  }

  Future<void> toggleSave(String recipeId, bool currentlySaved) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final userSaveDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('saved_recipes')
        .doc(recipeId);

    final batch = FirebaseFirestore.instance.batch();

    if (currentlySaved) {
      batch.update(doc, {'saves.${user.id}': FieldValue.delete()});
      batch.delete(userSaveDoc);
    } else {
      batch.update(doc, {'saves.${user.id}': true});
      batch.set(userSaveDoc, {
        'recipeId': recipeId,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> togglePlan(String recipeId, bool currentlyPlanned, {String? type}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final planDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(recipeId);

    final batch = FirebaseFirestore.instance.batch();

    if (currentlyPlanned && type == null) {
      batch.update(doc, {'plans.${user.id}': FieldValue.delete()});
      batch.delete(planDoc);
      
      // Task 5: If this was an active cooking recipe, cancel it
      final cooking = ref.read(cookingProvider);
      if (cooking.sessions.containsKey(recipeId)) {
        // We can't await inside batch if it's a separate notifier, but we can trigger it
        ref.read(cookingProvider.notifier).cancelCooking(recipeId);
      }
    } else {
      batch.update(doc, {'plans.${user.id}': true});
      batch.set(planDoc, {
        'recipeId': recipeId,
        'plannedAt': FieldValue.serverTimestamp(),
        'type': type ?? 'planned', // 'cooking', 'active', 'asap', 'planned'
      });
    }

    await batch.commit();
  }

  Future<void> editComment(
      String recipeId, String commentId, String newText,
      {String? parentId,}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || newText.trim().isEmpty) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final commentDoc = parentId == null
        ? doc.collection('comments').doc(commentId)
        : doc.collection('comments').doc(parentId).collection('replies').doc(commentId);

    await commentDoc.update({
      'text': newText.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteComment(String recipeId, String commentId,
      {String? parentId,}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final commentDoc = parentId == null
        ? doc.collection('comments').doc(commentId)
        : doc.collection('comments').doc(parentId).collection('replies').doc(commentId);

    final batch = FirebaseFirestore.instance.batch();

    if (parentId == null) {
      batch.update(doc, {'commentsCount': FieldValue.increment(-1)});
    } else {
      batch.update(doc.collection('comments').doc(parentId),
          {'replyCount': FieldValue.increment(-1)},);
    }

    batch.delete(commentDoc);
    await batch.commit();
  }

  Future<void> deleteRating(String ratingId) async {
    await FirebaseFirestore.instance
        .collection('recipe_ratings')
        .doc(ratingId)
        .delete();
  }

  Future<void> reportContent({
    required String contentId,
    required String contentType, // 'comment', 'rating', 'recipe'
    required String reason,
    String? details,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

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
        .set({
      'blockedAt': FieldValue.serverTimestamp(),
    });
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

  Future<void> postComment(String recipeId, String text, {String? parentId}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null || text.trim().isEmpty) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final commentDoc = parentId == null 
        ? doc.collection('comments').doc()
        : doc.collection('comments').doc(parentId).collection('replies').doc();

    final batch = FirebaseFirestore.instance.batch();
    
    if (parentId == null) {
      batch.update(doc, {'commentsCount': FieldValue.increment(1)});
    } else {
      // For replies, we still use a flat subcollection or proper path
      // The user wants nested visibility without infinite tree
      batch.update(doc.collection('comments').doc(parentId), {'replyCount': FieldValue.increment(1)});
    }

    batch.set(commentDoc, {
      'userId': user.id,
      'username': user.username,
      'displayName': user.displayName,
      'avatarUrl': user.avatarUrl,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'likes': {},
      'likesCount': 0,
      'replyCount': 0,
      'parentId': parentId,
      'type': 'comment', // Task 9: Default to regular comment
    });

    // Item 6: Notification for comment/reply
    final recipeDoc = await doc.get();
    final authorId = recipeDoc.data()?['authorId'] as String?;
    final recipeTitle = recipeDoc.data()?['title'] as String? ?? 'your recipe';

    String recipientId = authorId ?? '';
    String notifyTitle = 'New Comment!';
    String notifyBody = '${user.displayName.isNotEmpty ? user.displayName : user.username} commented on $recipeTitle';

    if (parentId != null) {
      final parentDoc = await doc.collection('comments').doc(parentId).get();
      recipientId = parentDoc.data()?['userId'] ?? authorId ?? '';
      notifyTitle = 'New Reply!';
      notifyBody = '${user.displayName.isNotEmpty ? user.displayName : user.username} replied to your comment';
    }

    if (recipientId.isNotEmpty && recipientId != user.id) {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': recipientId,
        'title': notifyTitle,
        'body': notifyBody,
        'type': NotificationType.system.name,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'metadata': {
          'recipeId': recipeId,
          'commentId': commentDoc.id,
          'parentId': parentId,
        },
      });
    }

    await batch.commit();
  }

  Future<void> toggleCommentLike(String recipeId, String commentId, bool currentlyLiked, {String? parentId}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final commentDoc = parentId == null 
        ? doc.collection('comments').doc(commentId)
        : doc.collection('comments').doc(parentId).collection('replies').doc(commentId);

    final batch = FirebaseFirestore.instance.batch();

    if (currentlyLiked) {
      batch.update(commentDoc, {
        'likesCount': FieldValue.increment(-1),
        'likes.${user.id}': FieldValue.delete(),
      });
    } else {
      batch.update(commentDoc, {
        'likesCount': FieldValue.increment(1),
        'likes.${user.id}': true,
      });
    }

    await batch.commit();
  }
}

final socialActionsProvider = NotifierProvider<SocialActionsNotifier, void>(() {
  return SocialActionsNotifier();
});

final blockedUsersProvider = StreamProvider<Set<String>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value({});

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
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
  });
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
}

final recipeCommentsProvider = StreamProvider.family<List<RecipeComment>, String>((ref, recipeId) {
  final user = ref.watch(authStateProvider).value;
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};
  
  return FirebaseFirestore.instance
      .collection('recipes')
      .doc(recipeId)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final likes = data['likes'] as Map? ?? {};
      return RecipeComment(
        id: doc.id,
        userId: data['userId'] ?? '',
        username: data['username'] ?? '',
        displayName: data['displayName'] ?? '',
        avatarUrl: data['avatarUrl'],
        text: data['text'] ?? '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        likesCount: data['likesCount'] ?? 0,
        isLikedByMe: user != null && likes[user.id] == true,
        replyCount: data['replyCount'] ?? 0,
      );
    }).where((c) => !blockedUsers.contains(c.userId)).toList();
  });
});

final commentRepliesProvider = StreamProvider.family<List<RecipeComment>, ({String recipeId, String commentId})>((ref, arg) {
  final user = ref.watch(authStateProvider).value;
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? {};

  return FirebaseFirestore.instance
      .collection('recipes')
      .doc(arg.recipeId)
      .collection('comments')
      .doc(arg.commentId)
      .collection('replies')
      .orderBy('createdAt', descending: false)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final likes = data['likes'] as Map? ?? {};
      return RecipeComment(
        id: doc.id,
        userId: data['userId'] ?? '',
        username: data['username'] ?? '',
        displayName: data['displayName'] ?? '',
        avatarUrl: data['avatarUrl'],
        text: data['text'] ?? '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        likesCount: data['likesCount'] ?? 0,
        isLikedByMe: user != null && likes[user.id] == true,
        parentId: arg.commentId,
      );
    }).where((c) => !blockedUsers.contains(c.userId)).toList();
  });
});
