import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/activity/domain/entities/user_notification.dart';

class NotificationService {
  static Future<void> createNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic> metadata = const {},
  }) async {
    final notification = UserNotification(
      id: '',
      userId: userId,
      title: title,
      body: body,
      type: type,
      timestamp: DateTime.now(),
      metadata: metadata,
    );

    await FirebaseFirestore.instance
        .collection('notifications')
        .add(notification.toMap());
  }
}
