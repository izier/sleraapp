import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../lists/domain/entities/slera_list.dart';
import 'collection_item.dart';

export '../../../lists/domain/entities/slera_list.dart';

class SleraCollection {
  const SleraCollection({
    required this.id,
    required this.userId,
    required this.title,
    this.ownerName = 'Chef',
    this.description,
    this.coverImageUrl,
    this.isCollaborative = false,
    this.householdId,
    this.collaboratorIds = const [],
    this.collaborators = const {},
    this.recipeIds = const [],
    this.biteIds = const [],
    this.items = const [],
    this.visibility = 'private',
    this.createdAt,
    this.updatedAt,
  });

  factory SleraCollection.fromMap(String id, Map<String, dynamic> map) {
    DateTime? createdAt;
    final rawCreated = map['createdAt'];
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is DateTime) {
      createdAt = rawCreated;
    }

    DateTime? updatedAt;
    final rawUpdated = map['updatedAt'];
    if (rawUpdated is Timestamp) {
      updatedAt = rawUpdated.toDate();
    } else if (rawUpdated is DateTime) {
      updatedAt = rawUpdated;
    }

    final rawItems = map['items'];
    final items = <CollectionItem>[];
    if (rawItems is List) {
      for (final itemMap in rawItems) {
        if (itemMap is Map<String, dynamic>) {
          items.add(CollectionItem.fromMap(itemMap));
        } else if (itemMap is Map) {
          items.add(CollectionItem.fromMap(Map<String, dynamic>.from(itemMap)));
        }
      }
    }

    final rawCollaborators = map['collaborators'];
    final collaborators = <String, Map<String, dynamic>>{};
    if (rawCollaborators is Map) {
      rawCollaborators.forEach((key, value) {
        if (value is Map) {
          collaborators[key.toString()] = Map<String, dynamic>.from(value);
        }
      });
    }

    return SleraCollection(
      id: id,
      userId: map['userId']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? 'Chef',
      title: map['title']?.toString() ?? 'Collection',
      description: map['description']?.toString(),
      coverImageUrl: map['coverImageUrl']?.toString(),
      isCollaborative: map['isCollaborative'] == true,
      householdId: map['householdId']?.toString(),
      collaboratorIds: (map['collaboratorIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      collaborators: collaborators,
      recipeIds: (map['recipeIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      biteIds: (map['biteIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      items: items,
      visibility: map['visibility']?.toString() ?? 'private',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory SleraCollection.fromList(SleraList list) {
    return SleraCollection(
      id: list.id,
      userId: list.userId,
      ownerName: list.ownerName,
      title: list.title,
      description: list.description,
      coverImageUrl: list.coverImageUrl,
      isCollaborative: list.isCollaborative,
      householdId: list.householdId,
      collaboratorIds: list.collaboratorIds,
      collaborators: list.collaborators,
      recipeIds: list.recipeIds,
      biteIds: list.biteIds,
      items: list.items.map(CollectionItem.fromListItem).toList(),
      visibility: list.visibility,
      createdAt: list.createdAt,
      updatedAt: list.updatedAt,
    );
  }

  final String id;
  final String userId;
  final String ownerName;
  final String title;
  final String? description;
  final String? coverImageUrl;
  final bool isCollaborative;
  final String? householdId;
  final List<String> collaboratorIds;
  final Map<String, Map<String, dynamic>> collaborators;
  final List<String> recipeIds;
  final List<String> biteIds;
  final List<CollectionItem> items;
  final String visibility;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get itemCount => items.isNotEmpty ? items.length : (recipeIds.length + biteIds.length);
  int get recipeCount => items.isNotEmpty
      ? items.where((i) => i.type == CollectionItemType.recipe).length
      : recipeIds.length;
  int get biteCount => items.isNotEmpty
      ? items.where((i) => i.type == CollectionItemType.bite).length
      : biteIds.length;

  bool isOwner(String currentUserId) => userId == currentUserId;
  bool isCollaborator(String currentUserId) =>
      userId == currentUserId || collaboratorIds.contains(currentUserId);

  SleraList toList() {
    return SleraList(
      id: id,
      userId: userId,
      ownerName: ownerName,
      title: title,
      description: description,
      coverImageUrl: coverImageUrl,
      isCollaborative: isCollaborative,
      householdId: householdId,
      collaboratorIds: collaboratorIds,
      collaborators: collaborators,
      recipeIds: recipeIds,
      biteIds: biteIds,
      items: items.map((i) => i.toListItem()).toList(),
      visibility: visibility,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'ownerName': ownerName,
      'title': title,
      if (description != null) 'description': description,
      if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
      'isCollaborative': isCollaborative,
      if (householdId != null && householdId!.isNotEmpty) 'householdId': householdId,
      'collaboratorIds': collaboratorIds,
      'collaborators': collaborators,
      'recipeIds': recipeIds,
      'biteIds': biteIds,
      'items': items.map((i) => i.toMap()).toList(),
      'visibility': visibility,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  SleraCollection copyWith({
    String? id,
    String? userId,
    String? ownerName,
    String? title,
    String? description,
    String? coverImageUrl,
    bool? isCollaborative,
    String? householdId,
    List<String>? collaboratorIds,
    Map<String, Map<String, dynamic>>? collaborators,
    List<String>? recipeIds,
    List<String>? biteIds,
    List<CollectionItem>? items,
    String? visibility,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SleraCollection(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      ownerName: ownerName ?? this.ownerName,
      title: title ?? this.title,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      isCollaborative: isCollaborative ?? this.isCollaborative,
      householdId: householdId ?? this.householdId,
      collaboratorIds: collaboratorIds ?? this.collaboratorIds,
      collaborators: collaborators ?? this.collaborators,
      recipeIds: recipeIds ?? this.recipeIds,
      biteIds: biteIds ?? this.biteIds,
      items: items ?? this.items,
      visibility: visibility ?? this.visibility,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
