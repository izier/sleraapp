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
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final bool isSending;
  final String type;
  final String? imageUrl;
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
    this.pinnedMessageText,
    this.typingUserIds = const [],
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
  final String? pinnedMessageText;
  final List<String> typingUserIds;
}
