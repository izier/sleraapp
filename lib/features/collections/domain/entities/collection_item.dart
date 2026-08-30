import 'package:cloud_firestore/cloud_firestore.dart';

enum CollectionItemType {
  recipe,
  bite,
}

class CollectionItem {
  const CollectionItem({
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

  factory CollectionItem.fromMap(Map<String, dynamic> map) {
    final typeStr = map['type']?.toString().toLowerCase() ?? 'recipe';
    final type = typeStr == 'bite'
        ? CollectionItemType.bite
        : CollectionItemType.recipe;

    DateTime? addedAt;
    final rawAdded = map['addedAt'];
    if (rawAdded is Timestamp) {
      addedAt = rawAdded.toDate();
    } else if (rawAdded is DateTime) {
      addedAt = rawAdded;
    }

    return CollectionItem(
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
  final CollectionItemType type;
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
      'type': type == CollectionItemType.bite ? 'bite' : 'recipe',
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

  CollectionItem copyWith({
    String? id,
    CollectionItemType? type,
    String? refId,
    String? title,
    String? thumbnailUrl,
    String? authorName,
    String? addedByUserId,
    String? addedByName,
    DateTime? addedAt,
  }) {
    return CollectionItem(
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
