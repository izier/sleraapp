import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VideoPost {
  VideoPost({
    required this.id,
    required this.creatorName,
    required this.creatorAvatar,
    required this.videoUrl,
    required this.caption,
    required this.category,
    required this.thumbnail,
    this.recipeId,
    this.likesCount = 245,
    this.commentsCount = 38,
  });

  factory VideoPost.fromMap(String id, Map<String, dynamic> map) {
    return VideoPost(
      id: id,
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

  // Trigger default posts seeding asynchronously if collection is empty
  _seedDefaultPostsIfEmpty(collection);

  return collection.snapshots().map((snapshot) {
    return snapshot.docs
        .map((doc) => VideoPost.fromMap(doc.id, doc.data()))
        .toList();
  });
});

Future<void> _seedDefaultPostsIfEmpty(
  CollectionReference<Map<String, dynamic>> collection,
) async {
  try {
    final snapshot = await collection.limit(1).get();
    if (snapshot.docs.isNotEmpty) return;

    final defaultPosts = [
      VideoPost(
        id: 'post_1',
        creatorName: 'Chef Michael',
        creatorAvatar:
            'https://images.unsplash.com/photo-1577219491135-ce391730fb2c?w=150',
        videoUrl:
            'https://player.vimeo.com/external/371433846.sd.mp4?s=236da2f3c93a5db38ce3e7a339baf90b63ec2534&profile_id=165&oauth2_token_id=57447761',
        caption:
            'Secret tip for making the creamiest Carbonara sauce! 🍳 #cookinghacks #carbonara',
        category: 'cooking_hacks',
        thumbnail:
            'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400',
        recipeId: 'carbonara_recipe_id',
        likesCount: 342,
        commentsCount: 45,
      ),
      VideoPost(
        id: 'post_2',
        creatorName: 'Siti Gardening',
        creatorAvatar:
            'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=150',
        videoUrl:
            'https://player.vimeo.com/external/435674703.sd.mp4?s=7fdf7c1a17721fb662b66236b3f7de915e718bf4&profile_id=165&oauth2_token_id=57447761',
        caption:
            'Harvesting fresh chili from my urban garden for tonights sambal! 🌶️🏡 #gardening #urbanfarming',
        category: 'urban_garden',
        thumbnail:
            'https://images.unsplash.com/photo-1580191947416-62d35a55e71d?w=400',
        likesCount: 189,
        commentsCount: 22,
      ),
      VideoPost(
        id: 'post_3',
        creatorName: 'Budi Reviewer',
        creatorAvatar:
            'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=150',
        videoUrl:
            'https://player.vimeo.com/external/409058473.sd.mp4?s=d001fe4b12fe017c6b9e28f117df507df0a7de59&profile_id=165&oauth2_token_id=57447761',
        caption:
            'Flipping pancakes using the new cast iron pan. Perfect heat distribution! 🥞🍳 #appliancereview #pancakes',
        category: 'hardware_review',
        thumbnail:
            'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?w=400',
        likesCount: 275,
        commentsCount: 56,
      ),
    ];

    for (final post in defaultPosts) {
      await collection.doc(post.id).set(post.toMap());
    }
  } catch (_) {
    // Fail silently during initial connection checks
  }
}
