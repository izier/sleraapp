import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/activity/domain/entities/user_notification.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

class NotificationService {
  NotificationService(this._ref);
  final Ref _ref;

  final _messaging = FirebaseMessaging.instance;
  final _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // 1. Request Permissions
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Initialize Local Notifications
    const initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettingsIOS = DarwinInitializationSettings();
    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );

    // 3. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showLocalNotification(
          title: notification.title ?? '',
          body: notification.body ?? '',
          payload: message.data.toString(),
          saveToHistory: true,
          type: NotificationType.system,
        );
      }
    });
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
    String channelId = 'default_channel',
    String channelName = 'Default',
    Importance importance = Importance.max,
    Priority priority = Priority.high,
    bool saveToHistory = false,
    NotificationType type = NotificationType.system,
    Map<String, dynamic> metadata = const {},
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: importance,
      priority: priority,
      showWhen: true,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch % 1000000,
      title,
      body,
      details,
      payload: payload,
    );

    if (saveToHistory) {
      await saveNotification(
        title: title,
        body: body,
        type: type,
        metadata: metadata,
      );
    }
  }

  Future<void> saveNotification({
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic> metadata = const {},
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': user.id,
        'title': title,
        'body': body,
        'type': type.name,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'metadata': metadata,
      });
    } catch (_) {
      // Ignore background errors
    }
  }

  Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  Future<void> checkExpiringItems(List<PantryLine> items) async {
    final now = DateTime.now();
    int expiringSoonCount = 0;

    for (final item in items) {
      if (item.expirationExpected != null) {
        final difference = item.expirationExpected!.difference(now).inDays;
        if (difference >= 0 && difference <= 3) {
          expiringSoonCount++;
        }
      }
    }

    if (expiringSoonCount > 0) {
      await showLocalNotification(
        title: 'Pantry Alert',
        body: 'You have $expiringSoonCount items expiring soon!',
        channelId: 'pantry_alerts',
        channelName: 'Pantry Alerts',
        saveToHistory: true,
        type: NotificationType.pantry,
      );
    }
  }
}

final notificationServiceProvider = Provider((ref) => NotificationService(ref));

final notificationCountProvider = StateProvider<int>((ref) => 0);
