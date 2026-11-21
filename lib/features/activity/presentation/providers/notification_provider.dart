import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../domain/entities/user_notification.dart';

const _notificationStreamLimit = 100;
const _notificationMaintenancePageSize = 400;
const _firestoreBatchWriteLimit = 450;
const _activityNotificationTypes = ['pantry', 'cooking', 'system', 'alert'];

final notificationsProvider =
    StreamProvider.autoDispose<List<UserNotification>>((ref) {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('type', whereIn: _activityNotificationTypes)
          .orderBy('timestamp', descending: true)
          .limit(_notificationStreamLimit)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => UserNotification.fromMap(doc.id, doc.data()))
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
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('type', isEqualTo: NotificationType.chat.name)
          .orderBy('timestamp', descending: true)
          .limit(_notificationStreamLimit)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => UserNotification.fromMap(doc.id, doc.data()))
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
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return 0;

  final rooms = ref.watch(chatRoomsProvider).value ?? [];
  return rooms.fold<int>(
    0,
    (total, room) => total + room.unreadCountFor(userId),
  );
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

    var unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', whereIn: _activityNotificationTypes)
        .where('isRead', isEqualTo: false)
        .limit(_notificationMaintenancePageSize)
        .get();

    while (unread.docs.isNotEmpty) {
      await _commitInChunks(unread.docs, (batch, ref) {
        batch.update(ref, {'isRead': true});
      });
      if (unread.docs.length < _notificationMaintenancePageSize) return;
      unread = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .where('type', whereIn: _activityNotificationTypes)
          .where('isRead', isEqualTo: false)
          .limit(_notificationMaintenancePageSize)
          .get();
    }
  }

  Future<void> markAllChatAsRead() async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    var unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', isEqualTo: NotificationType.chat.name)
        .where('isRead', isEqualTo: false)
        .limit(_notificationMaintenancePageSize)
        .get();

    while (unread.docs.isNotEmpty) {
      await _commitInChunks(unread.docs, (batch, ref) {
        batch.update(ref, {'isRead': true});
      });
      if (unread.docs.length < _notificationMaintenancePageSize) return;
      unread = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .where('type', isEqualTo: NotificationType.chat.name)
          .where('isRead', isEqualTo: false)
          .limit(_notificationMaintenancePageSize)
          .get();
    }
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

    var all = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.id)
        .where('type', whereIn: _activityNotificationTypes)
        .limit(_notificationMaintenancePageSize)
        .get();

    while (all.docs.isNotEmpty) {
      await _commitInChunks(all.docs, (batch, ref) {
        batch.delete(ref);
      });
      if (all.docs.length < _notificationMaintenancePageSize) return;
      all = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: user.id)
          .where('type', whereIn: _activityNotificationTypes)
          .limit(_notificationMaintenancePageSize)
          .get();
    }
  }

  Future<void> _commitInChunks(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    void Function(WriteBatch batch, DocumentReference<Map<String, dynamic>> ref)
    apply,
  ) async {
    for (var i = 0; i < docs.length; i += _firestoreBatchWriteLimit) {
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in docs.skip(i).take(_firestoreBatchWriteLimit)) {
        apply(batch, doc.reference);
      }
      await batch.commit();
    }
  }
}

final notificationControllerProvider = Provider(
  (ref) => NotificationController(ref),
);
