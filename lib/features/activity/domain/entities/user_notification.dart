import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  pantry,
  cooking,
  chat,
  system,
  alert,
}

class UserNotification {
  const UserNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
    this.isRead = false,
    this.metadata = const {},
  });

  factory UserNotification.fromMap(String id, Map<String, dynamic> map) {
    return UserNotification(
      id: id,
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      type: NotificationType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => NotificationType.system,
      ),
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: map['isRead'] ?? false,
      metadata: map['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': isRead,
      'metadata': metadata,
    };
  }

  UserNotification copyWith({
    bool? isRead,
  }) {
    return UserNotification(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      metadata: metadata,
    );
  }
}
