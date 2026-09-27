import 'package:cloud_firestore/cloud_firestore.dart';

class SleraRepost {
  const SleraRepost({
    required this.id,
    required this.userId,
    required this.userDisplayName,
    this.userAvatarUrl,
    required this.targetId,
    required this.targetType,
    required this.targetTitle,
    this.targetImageUrl,
    this.originalAuthorId,
    this.originalAuthorName,
    required this.repostedAt,
  });

  factory SleraRepost.fromMap(String id, Map<String, dynamic> map) {
    DateTime repostedDate = DateTime.now();
    final rawDate = map['repostedAt'];
    if (rawDate is Timestamp) {
      repostedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      repostedDate = rawDate;
    } else if (rawDate is String) {
      repostedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    return SleraRepost(
      id: id,
      userId: map['userId']?.toString() ?? '',
      userDisplayName: map['userDisplayName']?.toString() ?? 'Chef',
      userAvatarUrl: map['userAvatarUrl']?.toString(),
      targetId: map['targetId']?.toString() ?? id,
      targetType: map['targetType']?.toString() ?? 'recipe',
      targetTitle: map['targetTitle']?.toString() ?? 'Untitled',
      targetImageUrl: map['targetImageUrl']?.toString(),
      originalAuthorId: map['originalAuthorId']?.toString(),
      originalAuthorName: map['originalAuthorName']?.toString(),
      repostedAt: repostedDate,
    );
  }

  final String id;
  final String userId;
  final String userDisplayName;
  final String? userAvatarUrl;
  final String targetId;
  final String targetType; // 'recipe' | 'bite'
  final String targetTitle;
  final String? targetImageUrl;
  final String? originalAuthorId;
  final String? originalAuthorName;
  final DateTime repostedAt;

  bool get isRecipe => targetType == 'recipe';
  bool get isBite => targetType == 'bite';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userDisplayName': userDisplayName,
      if (userAvatarUrl != null) 'userAvatarUrl': userAvatarUrl,
      'targetId': targetId,
      'targetType': targetType,
      'targetTitle': targetTitle,
      if (targetImageUrl != null) 'targetImageUrl': targetImageUrl,
      if (originalAuthorId != null) 'originalAuthorId': originalAuthorId,
      if (originalAuthorName != null) 'originalAuthorName': originalAuthorName,
      'repostedAt': FieldValue.serverTimestamp(),
    };
  }
}
