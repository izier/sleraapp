import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/social/presentation/providers/video_post_provider.dart';

void main() {
  group('VideoPost Entity & Serialization Tests', () {
    test('VideoPost fromMap parses correctly with new title and stats', () {
      final map = {
        'userId': 'user-chef-1',
        'creatorId': 'user-chef-1',
        'creatorName': 'Chef Gordon',
        'creatorAvatar': 'https://example.com/avatar.jpg',
        'title': '5-Minute Crispy Garlic Noodles',
        'videoUrl': 'https://storage.googleapis.com/bites/video1.mp4',
        'caption': 'Secret tip: use aged dark soy sauce!',
        'category': 'cooking_hacks',
        'thumbnail': 'https://example.com/thumb.jpg',
        'recipeId': 'recipe-noodles-1',
        'recipeTitle': 'Crispy Garlic Noodles',
        'viewsCount': 150,
        'likesCount': 42,
        'commentsCount': 10,
        'cookedCount': 8,
        'savesCount': 25,
        'status': 'approved',
        'createdAt': Timestamp.fromDate(DateTime(2026, 8, 23, 12, 0)),
      };

      final post = VideoPost.fromMap('post-1', map);

      expect(post.id, 'post-1');
      expect(post.creatorId, 'user-chef-1');
      expect(post.title, '5-Minute Crispy Garlic Noodles');
      expect(post.caption, 'Secret tip: use aged dark soy sauce!');
      expect(post.category, 'cooking_hacks');
      expect(post.recipeId, 'recipe-noodles-1');
      expect(post.recipeTitle, 'Crispy Garlic Noodles');
      expect(post.viewsCount, 150);
      expect(post.likesCount, 42);
      expect(post.status, 'approved');
      expect(post.createdAt, DateTime(2026, 8, 23, 12, 0));
    });

    test('VideoPost fromMap falls back cleanly when title is omitted', () {
      final map = {
        'userId': 'user-2',
        'creatorName': 'Chef Ramsay',
        'videoUrl': 'https://storage.googleapis.com/bites/video2.mp4',
        'caption': 'Scrambled Eggs Masterclass\nAlways take off the heat.',
        'category': 'quick_meals',
        'thumbnail': 'https://example.com/thumb2.jpg',
      };

      final post = VideoPost.fromMap('post-2', map);

      expect(post.title, 'Scrambled Eggs Masterclass');
      expect(post.category, 'quick_meals');
      expect(post.viewsCount, 0);
      expect(post.likesCount, 0);
      expect(post.status, 'approved');
    });

    test('VideoPost toMap produces valid document structure', () {
      final post = VideoPost(
        id: 'post-3',
        creatorId: 'user-3',
        creatorName: 'Chef Julia',
        creatorAvatar: 'https://example.com/avatar3.jpg',
        title: 'Beef Bourguignon Express',
        videoUrl: 'https://storage.googleapis.com/bites/video3.mp4',
        caption: 'Classic French stew simplified.',
        category: 'baking',
        thumbnail: 'https://example.com/thumb3.jpg',
        recipeId: 'rec-beef-3',
        recipeTitle: 'Beef Bourguignon',
        viewsCount: 0,
        likesCount: 0,
        status: 'pending_review',
        createdAt: DateTime(2026, 8, 23),
      );

      final map = post.toMap();

      expect(map['userId'], 'user-3');
      expect(map['creatorId'], 'user-3');
      expect(map['title'], 'Beef Bourguignon Express');
      expect(map['videoUrl'], 'https://storage.googleapis.com/bites/video3.mp4');
      expect(map['recipeId'], 'rec-beef-3');
      expect(map['recipeTitle'], 'Beef Bourguignon');
      expect(map['status'], 'pending_review');
      expect(map['viewsCount'], 0);
      expect(map['likesCount'], 0);
    });
  });
}
