class PollOption {
  const PollOption({
    required this.id,
    required this.text,
    this.voterIds = const [],
    this.voterNames = const {},
  });

  factory PollOption.fromMap(Map<String, dynamic> map) => PollOption(
    id: map['id'] ?? '',
    text: map['text'] ?? '',
    voterIds:
        (map['voterIds'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    voterNames:
        (map['voterNames'] as Map<String, dynamic>?)?.map(
          (k, v) => MapEntry(k, v.toString()),
        ) ??
        const {},
  );

  final String id;
  final String text;
  final List<String> voterIds;
  final Map<String, String> voterNames;

  Map<String, dynamic> toMap() => {
    'id': id,
    'text': text,
    'voterIds': voterIds,
    'voterNames': voterNames,
  };
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.text,
    this.isCompleted = false,
    this.completedByUserId,
    this.completedByUserName,
    this.completedAt,
  });

  factory ChecklistItem.fromMap(Map<String, dynamic> map) => ChecklistItem(
    id: map['id']?.toString() ?? '',
    text: map['text']?.toString() ?? '',
    isCompleted: map['isCompleted'] == true,
    completedByUserId: map['completedByUserId']?.toString(),
    completedByUserName: map['completedByUserName']?.toString(),
    completedAt: map['completedAt'] != null
        ? DateTime.tryParse(map['completedAt'].toString())
        : null,
  );

  final String id;
  final String text;
  final bool isCompleted;
  final String? completedByUserId;
  final String? completedByUserName;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'text': text,
    'isCompleted': isCompleted,
    'completedByUserId': completedByUserId,
    'completedByUserName': completedByUserName,
    'completedAt': completedAt?.toIso8601String(),
  };

  ChecklistItem copyWith({
    String? id,
    String? text,
    bool? isCompleted,
    String? completedByUserId,
    String? completedByUserName,
    DateTime? completedAt,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isCompleted: isCompleted ?? this.isCompleted,
      completedByUserId: completedByUserId ?? this.completedByUserId,
      completedByUserName: completedByUserName ?? this.completedByUserName,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = false,
    this.isSending = false,
    this.type = 'text',
    this.imageUrl,
    this.recipeId,
    this.recipeTitle,
    this.replyToId,
    this.replyToText,
    this.replyToSenderName,
    this.reactions = const {},
    this.isEdited = false,
    this.editedAt,
    this.isPinned = false,
    this.isSystemMessage = false,
    this.audioUrl,
    this.audioDurationSeconds,
    this.deletedForUserIds = const [],
    this.starredByUserIds = const [],
    this.pollQuestion,
    this.pollOptions = const [],
    this.isAnonymousPoll = false,
    this.allowMultipleAnswers = false,
    this.pollClosed = false,
    this.cookingSessionId,
    this.cookingRecipeTitle,
    this.cookingRecipeImageUrl,
    this.cookingStepCount,
    this.locationLatitude,
    this.locationLongitude,
    this.locationName,
    this.locationAddress,
    this.pantryItemName,
    this.pantryItemAmount,
    this.pantryItemUnit,
    this.pantryItemLocation,
    this.pantryItemExpiryDays,
    this.shoppingListTitle,
    this.shoppingListItems = const [],
    this.shoppingListEstimatedCost,
    this.shoppingListCurrency,
    this.checklistTitle,
    this.checklistItems = const [],
    this.isChecklistCompleted = false,
    this.videoPostId,
    this.videoPostTitle,
    this.videoPostThumbnailUrl,
    this.videoPostAuthorName,
    this.videoPostAuthorAvatarUrl,
    this.videoPostDurationSeconds,
    this.historyId,
    this.historyType,
    this.historyTitle,
    this.historySubtitle,
    this.historyTotalCost,
    this.historyItems = const [],
    this.callId,
    this.callType,
    this.callStatus,
    this.callDurationSeconds,
    this.isViewOnce = false,
    this.ephemeralSeconds,
    this.isOpened = false,
    this.openedByUserIds = const [],
    this.mediaUrls = const [],
    this.mediaTypes = const [],
    this.videoUrl,
    this.videoThumbnailUrl,
    this.voiceAmplitudes = const [],
    this.localMediaFilePath,
    this.uploadProgress,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final bool isSending;
  final String type;
  final String? imageUrl;
  final List<String> mediaUrls;
  final List<String> mediaTypes;
  final String? videoUrl;
  final String? videoThumbnailUrl;
  final List<double> voiceAmplitudes;
  final String? localMediaFilePath;
  final double? uploadProgress;
  final String? recipeId;
  final String? recipeTitle;
  final String? replyToId;
  final String? replyToText;
  final String? replyToSenderName;

  /// Map of emoji (e.g. "👍") -> list of user IDs who reacted with this emoji
  final Map<String, List<String>> reactions;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isPinned;
  final bool isSystemMessage;
  final String? audioUrl;
  final int? audioDurationSeconds;
  final List<String> deletedForUserIds;
  final List<String> starredByUserIds;

  /// View-Once & Timed media fields
  final bool isViewOnce;
  final int? ephemeralSeconds;
  final bool isOpened;
  final List<String> openedByUserIds;

  /// Poll fields
  final String? pollQuestion;
  final List<PollOption> pollOptions;
  final bool isAnonymousPoll;
  final bool allowMultipleAnswers;
  final bool pollClosed;

  /// Cooking session invite fields
  final String? cookingSessionId;
  final String? cookingRecipeTitle;
  final String? cookingRecipeImageUrl;
  final int? cookingStepCount;

  /// Location sharing fields
  final double? locationLatitude;
  final double? locationLongitude;
  final String? locationName;
  final String? locationAddress;

  /// Pantry item sharing fields
  final String? pantryItemName;
  final double? pantryItemAmount;
  final String? pantryItemUnit;
  final String? pantryItemLocation;
  final int? pantryItemExpiryDays;

  /// Shopping list sharing fields
  final String? shoppingListTitle;
  final List<String> shoppingListItems;
  final double? shoppingListEstimatedCost;
  final String? shoppingListCurrency;

  /// Interactive Checklist sharing fields
  final String? checklistTitle;
  final List<ChecklistItem> checklistItems;
  final bool isChecklistCompleted;

  /// Video post / Bites sharing fields
  final String? videoPostId;
  final String? videoPostTitle;
  final String? videoPostThumbnailUrl;
  final String? videoPostAuthorName;
  final String? videoPostAuthorAvatarUrl;
  final int? videoPostDurationSeconds;

  /// History (Cooking / Shopping) sharing fields
  final String? historyId;
  final String? historyType;
  final String? historyTitle;
  final String? historySubtitle;
  final double? historyTotalCost;
  final List<String> historyItems;

  /// Call record fields
  final String? callId;
  final String? callType;
  final String? callStatus;
  final int? callDurationSeconds;

  String get previewSnippet {
    if (isViewOnce) return '🔒 View Once';
    if (ephemeralSeconds != null) return '⏱️ Timed message';

    switch (type) {
      case 'call':
        final isVideo = callType == 'video';
        final isMissed = callStatus == 'missed' || callStatus == 'declined';
        final icon = isVideo ? '🎥' : '📞';
        if (isMissed) {
          return '$icon Missed Call';
        }
        return '$icon ${isVideo ? 'Video' : 'Audio'} Call';
      case 'image':
        return text.trim().isNotEmpty ? '📷 ${text.trim()}' : '📷 Photo';
      case 'sticker':
        return text.trim().isNotEmpty ? '🏷️ ${text.trim()}' : '🏷️ Sticker';
      case 'gif':
        return text.trim().isNotEmpty ? '👾 ${text.trim()}' : '👾 GIF';
      case 'media_group':
        return text.trim().isNotEmpty ? '🖼️ ${text.trim()}' : '🖼️ Medias';
      case 'video':
        return text.trim().isNotEmpty ? '🎥 ${text.trim()}' : '🎥 Video';
      case 'voice':
        return '🎤 Voice note';
      case 'recipe':
        final title = recipeTitle?.isNotEmpty == true
            ? recipeTitle!
            : (text.trim().isNotEmpty ? text.trim() : 'Recipe');
        return '🍳 Recipe: $title';
      case 'location':
        final loc = locationName?.isNotEmpty == true
            ? locationName!
            : 'Shared Location';
        return '📍 Location: $loc';
      case 'poll':
        final q = pollQuestion?.isNotEmpty == true ? pollQuestion! : 'Poll';
        return '📊 Poll: $q';
      case 'checklist':
        final c = checklistTitle?.isNotEmpty == true
            ? checklistTitle!
            : 'Checklist';
        return '📝 Checklist: $c';
      case 'shopping_list':
        final s = shoppingListTitle?.isNotEmpty == true
            ? shoppingListTitle!
            : 'Shopping List';
        return '🛒 List: $s';
      case 'pantry_item':
        final p = pantryItemName?.isNotEmpty == true
            ? pantryItemName!
            : 'Pantry Item';
        return '🥕 Pantry: $p';
      case 'video_post':
        final v = videoPostTitle?.isNotEmpty == true ? videoPostTitle! : 'Bite';
        return '🎬 Bite: $v';
      case 'history_item':
        final h = historyTitle?.isNotEmpty == true ? historyTitle! : 'History';
        return '📜 $h';
      default:
        return text.isNotEmpty ? text : 'Message';
    }
  }

  String? get previewImageUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    if (mediaUrls.isNotEmpty) return mediaUrls.first;
    if (videoThumbnailUrl != null && videoThumbnailUrl!.isNotEmpty) {
      return videoThumbnailUrl;
    }
    if (cookingRecipeImageUrl != null && cookingRecipeImageUrl!.isNotEmpty) {
      return cookingRecipeImageUrl;
    }
    if (videoPostThumbnailUrl != null && videoPostThumbnailUrl!.isNotEmpty) {
      return videoPostThumbnailUrl;
    }
    return null;
  }
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.lastMessage,
    this.lastMessageTime,
    this.lastMessageSenderId,
    this.lastMessageSenderName,
    this.lastMessageStatus,
    this.isHouseholdRoom = false,
    this.unreadCounts = const {},
    this.isGroup = false,
    this.groupName,
    this.groupAvatarUrl,
    this.groupDescription,
    this.createdBy,
    this.activeCallId,
    this.adminUserIds = const [],
    this.pinnedMessageId,
    this.pinnedMessageIds = const [],
    this.pinnedMessageText,
    this.pinnedMessageSenderName,
    this.typingUserIds = const [],
    this.pinnedByUsers = const [],
    this.mutedByUsers = const [],
    this.mutedUntil = const {},
    this.deletedForUsers = const [],
    this.clearedAt = const {},
    this.isSharingRestricted = false,
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final String? lastMessageSenderId;
  final String? lastMessageSenderName;
  final String? lastMessageStatus;
  final bool isHouseholdRoom;
  final Map<String, int> unreadCounts;

  /// Group chat extensions
  final bool isGroup;
  final String? groupName;
  final String? groupAvatarUrl;
  final String? groupDescription;
  final String? createdBy;
  final String? activeCallId;
  final List<String> adminUserIds;
  final String? pinnedMessageId;
  final List<String> pinnedMessageIds;
  final String? pinnedMessageText;
  final String? pinnedMessageSenderName;
  final List<String> typingUserIds;

  /// Personalization & settings
  final List<String> pinnedByUsers;
  final List<String> mutedByUsers;
  final Map<String, DateTime> mutedUntil;
  final List<String> deletedForUsers;
  final bool isSharingRestricted;

  /// Check whether notifications are muted for [userId] (considering duration).
  bool isMutedFor(String userId) {
    if (!mutedByUsers.contains(userId)) return false;
    final until = mutedUntil[userId];
    if (until != null && DateTime.now().isAfter(until)) {
      return false;
    }
    return true;
  }

  /// Per-user timestamps when chat history was cleared or deleted
  final Map<String, DateTime> clearedAt;

  /// Returns the effective last message for [userId], taking into account
  /// whether the user has cleared/deleted their chat history.
  String? lastMessageFor(String userId) {
    final userCleared = clearedAt[userId];
    if (userCleared != null && lastMessageTime != null) {
      if (!lastMessageTime!.isAfter(userCleared)) {
        return null;
      }
    }
    return lastMessage;
  }

  /// Returns the effective last message sender ID for [userId].
  String? lastMessageSenderIdFor(String userId) {
    final userCleared = clearedAt[userId];
    if (userCleared != null && lastMessageTime != null) {
      if (!lastMessageTime!.isAfter(userCleared)) {
        return null;
      }
    }
    return lastMessageSenderId;
  }

  /// Returns the effective last message sender name for [userId].
  String? lastMessageSenderNameFor(String userId) {
    final userCleared = clearedAt[userId];
    if (userCleared != null && lastMessageTime != null) {
      if (!lastMessageTime!.isAfter(userCleared)) {
        return null;
      }
    }
    return lastMessageSenderName;
  }

  /// Returns the effective last message timestamp for [userId],
  /// or null if the chat was cleared after the last message.
  DateTime? lastMessageTimeFor(String userId) {
    final userCleared = clearedAt[userId];
    if (userCleared != null && lastMessageTime != null) {
      if (!lastMessageTime!.isAfter(userCleared)) {
        return null;
      }
    }
    return lastMessageTime;
  }

  /// Returns the effective unread count for [userId].
  int unreadCountFor(String userId) {
    final userCleared = clearedAt[userId];
    if (userCleared != null && lastMessageTime != null) {
      if (!lastMessageTime!.isAfter(userCleared)) {
        return 0;
      }
    }
    return unreadCounts[userId] ?? 0;
  }

  ChatRoom copyWith({
    String? id,
    List<String>? participantIds,
    Map<String, String>? participantNames,
    String? lastMessage,
    DateTime? lastMessageTime,
    String? lastMessageSenderId,
    String? lastMessageSenderName,
    String? lastMessageStatus,
    Map<String, int>? unreadCounts,
    bool? isGroup,
    String? groupName,
    String? groupAvatarUrl,
    String? groupDescription,
    String? createdBy,
    String? activeCallId,
    bool clearActiveCallId = false,
    List<String>? adminUserIds,
    String? pinnedMessageId,
    List<String>? pinnedMessageIds,
    String? pinnedMessageText,
    String? pinnedMessageSenderName,
    List<String>? typingUserIds,
    List<String>? pinnedByUsers,
    List<String>? mutedByUsers,
    Map<String, DateTime>? mutedUntil,
    List<String>? deletedForUsers,
    bool? isSharingRestricted,
    Map<String, DateTime>? clearedAt,
  }) {
    return ChatRoom(
      id: id ?? this.id,
      participantIds: participantIds ?? this.participantIds,
      participantNames: participantNames ?? this.participantNames,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageSenderName:
          lastMessageSenderName ?? this.lastMessageSenderName,
      lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
      unreadCounts: unreadCounts ?? this.unreadCounts,
      isGroup: isGroup ?? this.isGroup,
      groupName: groupName ?? this.groupName,
      groupAvatarUrl: groupAvatarUrl ?? this.groupAvatarUrl,
      groupDescription: groupDescription ?? this.groupDescription,
      createdBy: createdBy ?? this.createdBy,
      activeCallId: clearActiveCallId
          ? null
          : (activeCallId ?? this.activeCallId),
      adminUserIds: adminUserIds ?? this.adminUserIds,
      pinnedMessageId: pinnedMessageId ?? this.pinnedMessageId,
      pinnedMessageIds: pinnedMessageIds ?? this.pinnedMessageIds,
      pinnedMessageText: pinnedMessageText ?? this.pinnedMessageText,
      pinnedMessageSenderName:
          pinnedMessageSenderName ?? this.pinnedMessageSenderName,
      typingUserIds: typingUserIds ?? this.typingUserIds,
      pinnedByUsers: pinnedByUsers ?? this.pinnedByUsers,
      mutedByUsers: mutedByUsers ?? this.mutedByUsers,
      mutedUntil: mutedUntil ?? this.mutedUntil,
      deletedForUsers: deletedForUsers ?? this.deletedForUsers,
      isSharingRestricted: isSharingRestricted ?? this.isSharingRestricted,
      clearedAt: clearedAt ?? this.clearedAt,
    );
  }
}

enum CallType { audio, video }

enum CallStatus { calling, ringing, connected, ended, declined, missed }

class CallSession {
  const CallSession({
    required this.id,
    required this.roomId,
    required this.callerId,
    required this.callerName,
    this.callerAvatarUrl,
    required this.receiverId,
    required this.receiverName,
    this.receiverAvatarUrl,
    required this.type,
    required this.status,
    required this.createdAt,
    this.connectedAt,
    this.endedAt,
    this.durationSeconds = 0,
    this.isGroupCall = false,
    this.participantIds = const [],
    this.activeParticipantIds = const [],
    this.groupName,
    this.groupAvatarUrl,
  });

  final String id;
  final String roomId;
  final String callerId;
  final String callerName;
  final String? callerAvatarUrl;
  final String receiverId;
  final String receiverName;
  final String? receiverAvatarUrl;
  final CallType type;
  final CallStatus status;
  final DateTime createdAt;
  final DateTime? connectedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final bool isGroupCall;
  final List<String> participantIds;
  final List<String> activeParticipantIds;
  final String? groupName;
  final String? groupAvatarUrl;

  CallSession copyWith({
    String? id,
    String? roomId,
    String? callerId,
    String? callerName,
    String? callerAvatarUrl,
    String? receiverId,
    String? receiverName,
    String? receiverAvatarUrl,
    CallType? type,
    CallStatus? status,
    DateTime? createdAt,
    DateTime? connectedAt,
    DateTime? endedAt,
    int? durationSeconds,
    bool? isGroupCall,
    List<String>? participantIds,
    List<String>? activeParticipantIds,
    String? groupName,
    String? groupAvatarUrl,
  }) {
    return CallSession(
      id: id ?? this.id,
      roomId: roomId ?? this.roomId,
      callerId: callerId ?? this.callerId,
      callerName: callerName ?? this.callerName,
      callerAvatarUrl: callerAvatarUrl ?? this.callerAvatarUrl,
      receiverId: receiverId ?? this.receiverId,
      receiverName: receiverName ?? this.receiverName,
      receiverAvatarUrl: receiverAvatarUrl ?? this.receiverAvatarUrl,
      type: type ?? this.type,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      connectedAt: connectedAt ?? this.connectedAt,
      endedAt: endedAt ?? this.endedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isGroupCall: isGroupCall ?? this.isGroupCall,
      participantIds: participantIds ?? this.participantIds,
      activeParticipantIds: activeParticipantIds ?? this.activeParticipantIds,
      groupName: groupName ?? this.groupName,
      groupAvatarUrl: groupAvatarUrl ?? this.groupAvatarUrl,
    );
  }
}
