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
        voterIds: (map['voterIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        voterNames: (map['voterNames'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, v.toString())) ??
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
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.lastMessage,
    this.lastMessageTime,
    this.isHouseholdRoom = false,
    this.unreadCounts = const {},
    this.isGroup = false,
    this.groupName,
    this.groupAvatarUrl,
    this.adminUserIds = const [],
    this.pinnedMessageId,
    this.pinnedMessageIds = const [],
    this.pinnedMessageText,
    this.pinnedMessageSenderName,
    this.typingUserIds = const [],
    this.pinnedByUsers = const [],
    this.mutedByUsers = const [],
    this.deletedForUsers = const [],
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final bool isHouseholdRoom;
  final Map<String, int> unreadCounts;

  /// Group chat extensions
  final bool isGroup;
  final String? groupName;
  final String? groupAvatarUrl;
  final List<String> adminUserIds;
  final String? pinnedMessageId;
  final List<String> pinnedMessageIds;
  final String? pinnedMessageText;
  final String? pinnedMessageSenderName;
  final List<String> typingUserIds;

  /// Personalization & settings
  final List<String> pinnedByUsers;
  final List<String> mutedByUsers;
  final List<String> deletedForUsers;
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
    );
  }
}
