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
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final bool isHouseholdRoom;
  final Map<String, int> unreadCounts;
}
