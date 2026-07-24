import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/firebase/storage_service.dart';
import 'social_actions_provider.dart';

class VideoPost {
  VideoPost({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    required this.creatorAvatar,
    required this.videoUrl,
    required this.caption,
    required this.category,
    required this.thumbnail,
    this.recipeId,
    this.likesCount = 0,
    this.commentsCount = 0,
  });

  factory VideoPost.fromMap(String id, Map<String, dynamic> map) {
    return VideoPost(
      id: id,
      creatorId: map['creatorId']?.toString() ?? '',
      creatorName: map['creatorName']?.toString() ?? 'Chef',
      creatorAvatar: map['creatorAvatar']?.toString() ?? '',
      videoUrl: map['videoUrl']?.toString() ?? '',
      caption: map['caption']?.toString() ?? '',
      category: map['category']?.toString() ?? 'other',
      thumbnail: map['thumbnail']?.toString() ?? '',
      recipeId: map['recipeId']?.toString(),
      likesCount: (map['likesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (map['commentsCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String creatorId;
  final String creatorName;
  final String creatorAvatar;
  final String videoUrl;
  final String caption;
  final String category;
  final String thumbnail;
  final String? recipeId;
  final int likesCount;
  final int commentsCount;

  Map<String, dynamic> toMap() {
    return {
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorAvatar': creatorAvatar,
      'videoUrl': videoUrl,
      'caption': caption,
      'category': category,
      'thumbnail': thumbnail,
      'recipeId': recipeId,
      'likesCount': likesCount,
      'commentsCount': commentsCount,
    };
  }
}

final videoPostsProvider = StreamProvider<List<VideoPost>>((ref) {
  final collection = FirebaseFirestore.instance.collection('video_posts');
  final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};

  return collection
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs
        .map((doc) => VideoPost.fromMap(doc.id, doc.data()))
        .where((post) => !blockedUsers.contains(post.creatorId))
        .toList();
  });
});

final uploadVideoPostProvider = Provider((ref) {
  final storage = ref.watch(storageServiceProvider);

  return ({
    required String userId,
    required String creatorName,
    required String creatorAvatar,
    required String filePath,
    required String caption,
    required String category,
    String? recipeId,
  }) async {
    final videoUrl = await storage.uploadBitesVideo(
      userId: userId,
      filePath: filePath,
    );

    await FirebaseFirestore.instance.collection('video_posts').add({
      'creatorId': userId,
      'creatorName': creatorName,
      'creatorAvatar': creatorAvatar.isNotEmpty
          ? creatorAvatar
          : 'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?w=150',
      'videoUrl': videoUrl,
      'caption': caption,
      'category': category,
      'thumbnail': 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400',
      'recipeId': recipeId,
      'likesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  };
});
