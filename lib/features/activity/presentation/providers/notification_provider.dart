import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/user_notification.dart';

final notificationsProvider =
    StreamProvider.autoDispose<List<UserNotification>>((ref) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => UserNotification.fromMap(doc.id, doc.data()))
                // Exclude chat message notifications from Activity page
                .where((n) => n.type != NotificationType.chat)
                .toList();
          })
          .handleError((error) {
            if (error is FirebaseException &&
                error.code == 'permission-denied') {
              // Suppress permission-denied errors during logout
              return <UserNotification>[];
            }
            if (error is FirebaseException &&
                error.code == 'failed-precondition') {
              debugPrint(
                '\n\n[FIRESTORE INDEX REQUIRED]\n'
                'The notification query requires a composite index.\n'
                'Click the link below to create it:\n'
                '${error.message}\n\n',
              );
            }
            throw error;
          });
    });

final chatNotificationsProvider =
    StreamProvider.autoDispose<List<UserNotification>>((ref) {
      final user = ref.watch(authStateProvider).value;
      if (user == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => UserNotification.fromMap(doc.id, doc.data()))
                .where((n) => n.type == NotificationType.chat)
                .toList();
          })
          .handleError((error) {
            if (error is FirebaseException &&
                error.code == 'permission-denied') {
              return <UserNotification>[];
            }
            if (error is FirebaseException &&
                error.code == 'failed-precondition') {
              debugPrint(
                '\n\n[FIRESTORE INDEX REQUIRED]\n'
                'The chat notification query requires a composite index.\n'
                'Click the link below to create it:\n'
                '${error.message}\n\n',
              );
            }
            throw error;
          });
    });

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider).value ?? [];
  return notifications.where((n) => !n.isRead).length;
});

final unreadChatsCountProvider = Provider<int>((ref) {
  final chats = ref.watch(chatNotificationsProvider).value ?? [];
  return chats.where((n) => !n.isRead).length;
});

class NotificationController {
  NotificationController(this._ref);
  final Ref _ref;

  Future<void> markAsRead(String id) async {
    await FirebaseFirestore.instance.collection('notifications').doc(id).update(
      {'isRead': true},
    );
  }

  Future<void> markAllAsRead() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('isRead', isEqualTo: false)
        .get();

    if (unread.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> markAllChatAsRead() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', isEqualTo: NotificationType.chat.name)
        .where('isRead', isEqualTo: false)
        .get();

    if (unread.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String id) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(id)
        .delete();
  }

  Future<void> clearAll() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    final all = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .get();

    if (all.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in all.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}

final notificationControllerProvider = Provider(
  (ref) => NotificationController(ref),
);
