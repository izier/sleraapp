import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import 'social_actions_provider.dart';

class VideoPost {
  VideoPost({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    required this.creatorAvatar,
    this.title = '',
    required this.videoUrl,
    required this.caption,
    required this.category,
    required this.thumbnail,
    this.recipeId,
    this.recipeTitle,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.cookedCount = 0,
    this.savesCount = 0,
    this.status = 'approved',
    this.createdAt,
  });

  factory VideoPost.fromMap(String id, Map<String, dynamic> map) {
    DateTime? parsedCreatedAt;
    final rawCreated = map['createdAt'];
    if (rawCreated is Timestamp) {
      parsedCreatedAt = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      parsedCreatedAt = rawCreated;
    }

    final creatorId = map['creatorId']?.toString() ?? map['userId']?.toString() ?? '';
    final caption = map['caption']?.toString() ?? '';
    final title = map['title']?.toString() ?? (caption.isNotEmpty ? caption.split('\n').first : 'Bite');

    return VideoPost(
      id: id,
      creatorId: creatorId,
      creatorName: map['creatorName']?.toString() ?? 'Chef',
      creatorAvatar: map['creatorAvatar']?.toString() ?? '',
      title: title,
      videoUrl: map['videoUrl']?.toString() ?? '',
      caption: caption,
      category: map['category']?.toString() ?? 'other',
      thumbnail: map['thumbnail']?.toString() ?? '',
      recipeId: map['recipeId']?.toString(),
      recipeTitle: map['recipeTitle']?.toString(),
      viewsCount: (map['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (map['commentsCount'] as num?)?.toInt() ?? 0,
      cookedCount: (map['cookedCount'] as num?)?.toInt() ?? 0,
      savesCount: (map['savesCount'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'approved',
      createdAt: parsedCreatedAt,
    );
  }

  final String id;
  final String creatorId;
  final String creatorName;
  final String creatorAvatar;
  final String title;
  final String videoUrl;
  final String caption;
  final String category;
  final String thumbnail;
  final String? recipeId;
  final String? recipeTitle;
  final int viewsCount;
  final int likesCount;
  final int commentsCount;
  final int cookedCount;
  final int savesCount;
  final String status;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': creatorId,
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorAvatar': creatorAvatar,
      'title': title,
      'videoUrl': videoUrl,
      'caption': caption,
      'category': category,
      'thumbnail': thumbnail,
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
      'viewsCount': viewsCount,
      'likesCount': likesCount,
      'commentsCount': commentsCount,
      'cookedCount': cookedCount,
      'savesCount': savesCount,
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}

/// Global stream of video posts for discovery and feed.
final videoPostsProvider = StreamProvider<List<VideoPost>>((ref) {
  final collection = FirebaseFirestore.instance.collection('video_posts');
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  return collection
      .where('status', isEqualTo: 'approved')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs
        .map((doc) => VideoPost.fromMap(doc.id, doc.data()))
        .where((post) {
          if (blockedUsers.contains(post.creatorId)) return false;
          // Approved posts or user's own pending posts are visible
          return post.status == 'approved' || (currentUserId != null && post.creatorId == currentUserId);
        })
        .toList();
  });
});

/// Stream of bites authored by a specific user.
final userBitesProvider =
    StreamProvider.family<List<VideoPost>, String>((ref, userId) {
  if (userId.isEmpty) return Stream.value([]);
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;
  final isOwner = currentUserId == userId;
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};

  return FirebaseFirestore.instance
      .collection('video_posts')
      .where('creatorId', isEqualTo: userId)
      .snapshots()
      .map((snapshot) {
    final list = snapshot.docs
        .map((doc) => VideoPost.fromMap(doc.id, doc.data()))
        .where((post) {
          if (blockedUsers.contains(post.creatorId)) return false;
          return isOwner || post.status == 'approved';
        })
        .toList();

    list.sort((a, b) {
      final aTime = a.createdAt ?? DateTime(2000);
      final bTime = b.createdAt ?? DateTime(2000);
      return bTime.compareTo(aTime);
    });

    return list;
  });
});

enum VideoFeedFilter { all, cookableNow }

final videoFeedFilterProvider = StateProvider<VideoFeedFilter>((ref) => VideoFeedFilter.all);

/// Pantry-aware score-ranked provider sorting video posts by utility score:
/// Score = (PantryMatch% * 0.40) + (CookedCount * 0.25) + (LikesCount * 0.20) + (Recency * 0.15)
final filteredVideoPostsProvider = Provider<AsyncValue<List<VideoPost>>>((ref) {
  final reelsAsync = ref.watch(videoPostsProvider);
  final filter = ref.watch(videoFeedFilterProvider);

  final recipesAsync = ref.watch(allSearchableRecipesProvider);
  final pantryAsync = ref.watch(pantryLinesProvider);

  return reelsAsync.whenData((reels) {
    final recipes = recipesAsync.asData?.value ?? [];
    final pantry = pantryAsync.asData?.value ?? [];
    final recipeMap = {for (final r in recipes) r.id: r};
    const matcher = RecipePantryMatcher();

    // 1. Filter by Cookable Now if requested
    var candidateReels = reels;
    if (filter == VideoFeedFilter.cookableNow) {
      candidateReels = reels.where((post) {
        if (post.recipeId == null) return false;
        final recipe = recipeMap[post.recipeId];
        if (recipe == null) return false;
        return matcher.countMissing(recipe, pantry) == 0;
      }).toList();
    }

    // 2. Score & Sort Candidate Reels
    final now = DateTime.now();
    final scoredReels = candidateReels.map((post) {
      double pantryMatchScore = 0.0;
      if (post.recipeId != null && recipeMap.containsKey(post.recipeId)) {
        final recipe = recipeMap[post.recipeId]!;
        pantryMatchScore = matcher.calculateMatchPercentage(recipe, pantry);
      }

      final cookedScore = (post.cookedCount * 10.0).clamp(0.0, 100.0);
      final likesScore = (post.likesCount * 2.0).clamp(0.0, 100.0);

      final daysOld = post.createdAt != null
          ? now.difference(post.createdAt!).inDays.toDouble()
          : 0.0;
      final recencyScore = (100.0 - (daysOld * 5.0)).clamp(0.0, 100.0);

      final totalScore = (pantryMatchScore * 0.40) +
          (cookedScore * 0.25) +
          (likesScore * 0.20) +
          (recencyScore * 0.15);

      return MapEntry(post, totalScore);
    }).toList();

    scoredReels.sort((a, b) => b.value.compareTo(a.value));
    return scoredReels.map((e) => e.key).toList();
  });
});

final uploadVideoPostProvider = Provider((ref) {
  final storage = ref.watch(storageServiceProvider);

  return ({
    required String userId,
    required String creatorName,
    required String creatorAvatar,
    String title = '',
    required String filePath,
    required String caption,
    required String category,
    required String recipeId,
    String? recipeTitle,
    String? customThumbnailUrl,
  }) async {
    if (recipeId.trim().isEmpty) {
      throw ArgumentError('A Bite must attach a valid structured recipe.');
    }

    final videoUrl = await storage.uploadBitesVideo(
      userId: userId,
      filePath: filePath,
    );

    final resolvedTitle = title.trim().isNotEmpty
        ? title.trim()
        : (caption.trim().isNotEmpty ? caption.trim().split('\n').first : 'Cooking Bite');

    final thumbnail = customThumbnailUrl?.isNotEmpty == true
        ? customThumbnailUrl!
        : 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600';

    await FirebaseFirestore.instance.collection('video_posts').add({
      'userId': userId,
      'creatorId': userId,
      'creatorName': creatorName,
      'creatorAvatar': creatorAvatar.isNotEmpty
          ? creatorAvatar
          : 'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?w=150',
      'title': resolvedTitle,
      'videoUrl': videoUrl,
      'caption': caption.trim(),
      'category': category,
      'thumbnail': thumbnail,
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
      'viewsCount': 0,
      'likesCount': 0,
      'commentsCount': 0,
      'cookedCount': 0,
      'savesCount': 0,
      'status': 'pending_review',
      'createdAt': FieldValue.serverTimestamp(),
    });
  };
});

/// Provider for completely deleting a video post (Bite) and its storage assets
final deleteVideoPostProvider = Provider((ref) {
  final storage = ref.watch(storageServiceProvider);

  return (String postId) async {
    if (postId.trim().isEmpty) return;

    final docRef = FirebaseFirestore.instance.collection('video_posts').doc(postId);
    final docSnap = await docRef.get();
    if (!docSnap.exists) return;

    final data = docSnap.data() ?? {};
    final videoUrl = data['videoUrl'] as String?;
    final thumbnail = data['thumbnail'] as String?;

    // 1. Delete associated Storage assets
    final storageUrls = <String>[];
    if (videoUrl != null && videoUrl.isNotEmpty) storageUrls.add(videoUrl);
    if (thumbnail != null && thumbnail.isNotEmpty) storageUrls.add(thumbnail);

    if (storageUrls.isNotEmpty) {
      unawaited(storage.deleteFiles(storageUrls));
    }

    // 2. Delete subcollections (comments, likes)
    try {
      final comments = await docRef.collection('comments').get();
      for (final c in comments.docs) {
        await c.reference.delete();
      }
      final likes = await docRef.collection('likes').get();
      for (final l in likes.docs) {
        await l.reference.delete();
      }
    } catch (_) {}

    // 3. Delete the post document
    await docRef.delete();
  };
});
