import 'package:cloud_firestore/cloud_firestore.dart';

enum SleraListItemType {
  recipe,
  bite,
}

class SleraListItem {
  const SleraListItem({
    required this.id,
    required this.type,
    required this.refId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
    this.addedByUserId,
    this.addedByName,
    this.addedAt,
  });

  factory SleraListItem.fromMap(Map<String, dynamic> map) {
    final typeStr = map['type']?.toString().toLowerCase() ?? 'recipe';
    final type = typeStr == 'bite'
        ? SleraListItemType.bite
        : SleraListItemType.recipe;

    DateTime? addedAt;
    final rawAdded = map['addedAt'];
    if (rawAdded is Timestamp) {
      addedAt = rawAdded.toDate();
    } else if (rawAdded is DateTime) {
      addedAt = rawAdded;
    }

    return SleraListItem(
      id: map['id']?.toString() ?? '',
      type: type,
      refId: map['refId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      thumbnailUrl: map['thumbnailUrl']?.toString(),
      authorName: map['authorName']?.toString(),
      addedByUserId: map['addedByUserId']?.toString(),
      addedByName: map['addedByName']?.toString(),
      addedAt: addedAt,
    );
  }

  final String id;
  final SleraListItemType type;
  final String refId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;
  final String? addedByUserId;
  final String? addedByName;
  final DateTime? addedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type == SleraListItemType.bite ? 'bite' : 'recipe',
      'refId': refId,
      'title': title,
      if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
      if (authorName != null) 'authorName': authorName,
      if (addedByUserId != null) 'addedByUserId': addedByUserId,
      if (addedByName != null) 'addedByName': addedByName,
      'addedAt': addedAt != null
          ? Timestamp.fromDate(addedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  SleraListItem copyWith({
    String? id,
    SleraListItemType? type,
    String? refId,
    String? title,
    String? thumbnailUrl,
    String? authorName,
    String? addedByUserId,
    String? addedByName,
    DateTime? addedAt,
  }) {
    return SleraListItem(
      id: id ?? this.id,
      type: type ?? this.type,
      refId: refId ?? this.refId,
      title: title ?? this.title,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      authorName: authorName ?? this.authorName,
      addedByUserId: addedByUserId ?? this.addedByUserId,
      addedByName: addedByName ?? this.addedByName,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
