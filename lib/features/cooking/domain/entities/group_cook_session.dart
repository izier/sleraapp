import 'package:cloud_firestore/cloud_firestore.dart';

class GroupCookChef {
  const GroupCookChef({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.assignedStepIndex = 0,
    required this.joinedAt,
  });

  factory GroupCookChef.fromMap(Map<String, dynamic> map) {
    DateTime joined = DateTime.now();
    final rawJoined = map['joinedAt'];
    if (rawJoined is Timestamp) {
      joined = rawJoined.toDate();
    } else if (rawJoined is int) {
      joined = DateTime.fromMillisecondsSinceEpoch(rawJoined);
    }

    return GroupCookChef(
      userId: map['userId']?.toString() ?? '',
      displayName: map['displayName']?.toString() ?? 'Chef',
      avatarUrl: map['avatarUrl']?.toString(),
      assignedStepIndex: (map['assignedStepIndex'] as num?)?.toInt() ?? 0,
      joinedAt: joined,
    );
  }

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int assignedStepIndex;
  final DateTime joinedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'assignedStepIndex': assignedStepIndex,
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }

  GroupCookChef copyWith({
    String? displayName,
    String? avatarUrl,
    int? assignedStepIndex,
  }) {
    return GroupCookChef(
      userId: userId,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      assignedStepIndex: assignedStepIndex ?? this.assignedStepIndex,
      joinedAt: joinedAt,
    );
  }
}

class GroupCookSession {
  const GroupCookSession({
    required this.id,
    required this.householdId,
    required this.recipeId,
    required this.recipeTitle,
    required this.hostUserId,
    this.coChefs = const [],
    this.currentStepIndex = 0,
    required this.updatedAt,
  });

  factory GroupCookSession.fromMap(String id, Map<String, dynamic> map) {
    final chefsRaw = (map['coChefs'] as List?) ?? [];
    final chefs = chefsRaw
        .map((e) => GroupCookChef.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    DateTime updated = DateTime.now();
    final rawUpdated = map['updatedAt'];
    if (rawUpdated is Timestamp) {
      updated = rawUpdated.toDate();
    } else if (rawUpdated is int) {
      updated = DateTime.fromMillisecondsSinceEpoch(rawUpdated);
    }

    return GroupCookSession(
      id: id,
      householdId: map['householdId']?.toString() ?? '',
      recipeId: map['recipeId']?.toString() ?? '',
      recipeTitle: map['recipeTitle']?.toString() ?? 'Recipe',
      hostUserId: map['hostUserId']?.toString() ?? '',
      coChefs: chefs,
      currentStepIndex: (map['currentStepIndex'] as num?)?.toInt() ?? 0,
      updatedAt: updated,
    );
  }

  final String id;
  final String householdId;
  final String recipeId;
  final String recipeTitle;
  final String hostUserId;
  final List<GroupCookChef> coChefs;
  final int currentStepIndex;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'householdId': householdId,
      'recipeId': recipeId,
      'recipeTitle': recipeTitle,
      'hostUserId': hostUserId,
      'coChefs': coChefs.map((c) => c.toMap()).toList(),
      'currentStepIndex': currentStepIndex,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  GroupCookSession copyWith({
    List<GroupCookChef>? coChefs,
    int? currentStepIndex,
    DateTime? updatedAt,
  }) {
    return GroupCookSession(
      id: id,
      householdId: householdId,
      recipeId: recipeId,
      recipeTitle: recipeTitle,
      hostUserId: hostUserId,
      coChefs: coChefs ?? this.coChefs,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
