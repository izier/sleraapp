class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.recipeId,
    this.recipeTitle,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final String? recipeId;
  final String? recipeTitle;
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.lastMessage,
    this.lastMessageTime,
  });

  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String? lastMessage;
  final DateTime? lastMessageTime;
}
