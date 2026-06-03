import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../app/router/app_router.dart';
import '../../app/router/route_names.dart';
import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/activity/domain/entities/user_notification.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

const int _cookingTimerNotificationBase = 100000;
const int _cookingTimerNotificationRange = 800000;

bool _timeZonesInitialized = false;

int cookingTimerNotificationId({
  required String recipeId,
  required String timerId,
}) {
  const offsetBasis = 2166136261;
  const prime = 16777619;
  var hash = offsetBasis;

  for (final unit in '$recipeId|$timerId'.codeUnits) {
    hash ^= unit;
    hash = (hash * prime) & 0x7fffffff;
  }

  return _cookingTimerNotificationBase +
      (hash % _cookingTimerNotificationRange);
}

void _ensureTimeZonesInitialized() {
  if (_timeZonesInitialized) return;
  tz_data.initializeTimeZones();
  _timeZonesInitialized = true;
}

class NotificationService {
  NotificationService(this._ref);
  final Ref _ref;

  final _messaging = FirebaseMessaging.instance;
  final _localNotifications = FlutterLocalNotificationsPlugin();

  void _handleNotificationClick(String payload) {
    try {
      if (payload.startsWith('{')) {
        final decoded = json.decode(payload);
        if (decoded is Map) {
          _handleNotificationData(Map<String, dynamic>.from(decoded));
        }
      } else {
        if (payload.contains('recipe')) {
          rootNavigatorKey.currentContext?.push(RouteNames.home);
        }
      }
    } catch (_) {}
  }

  void _handleRemoteMessageClick(RemoteMessage message) {
    _handleNotificationData(message.data);
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    final type = _stringValue(data, 'type');
    final roomId =
        _stringValue(data, 'roomId') ??
        (type == 'chat' ? _stringValue(data, 'id') : null);
    if (type == 'chat' && roomId != null && roomId.isNotEmpty) {
      context.push(
        RouteNames.chatRoom,
        extra: {
          'roomId': roomId,
          'otherParticipantName':
              _stringValue(data, 'otherParticipantName') ??
              _stringValue(data, 'senderName') ??
              _stringValue(data, 'name') ??
              '',
          'otherParticipantId':
              _stringValue(data, 'otherParticipantId') ??
              _stringValue(data, 'senderId'),
          'targetMessageId':
              _stringValue(data, 'targetMessageId') ??
              _stringValue(data, 'messageId'),
        },
      );
      return;
    }

    if (type == NotificationType.cooking.name) {
      context.push(RouteNames.cooking);
      return;
    }

    final recipeId =
        _stringValue(data, 'recipeId') ??
        (type == 'recipe' ? _stringValue(data, 'id') : null);

    if (recipeId != null && recipeId.isNotEmpty) {
      context.push(RouteNames.recipeDetailPath(recipeId));
      return;
    }

    if (type == 'pantry') {
      context.push(RouteNames.pantry);
    }
  }

  String? _stringValue(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null) return null;
    return value.toString();
  }

  NotificationType _notificationTypeForData(Map<String, dynamic> data) {
    final rawType = _stringValue(data, 'type');
    return NotificationType.values.firstWhere(
      (type) => type.name == rawType,
      orElse: () => NotificationType.system,
    );
  }

  Future<void> init() async {
    // 1. Request Permissions
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // 2. Initialize Local Notifications
    const initializationSettingsAndroid = AndroidInitializationSettings(
      'notification_icon',
    );
    const initializationSettingsIOS = DarwinInitializationSettings();
    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload != null) {
          _handleNotificationClick(payload);
        }
      },
    );

    // 3. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        final type = _notificationTypeForData(message.data);
        showLocalNotification(
          title: notification.title ?? '',
          body: notification.body ?? '',
          payload: message.data.isEmpty ? null : json.encode(message.data),
          saveToHistory: type != NotificationType.chat,
          type: type,
          metadata: message.data,
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessageClick);
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleRemoteMessageClick(initialMessage);
    }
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
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch % 1000000,
      title: title,
      body: body,
      notificationDetails: details,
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

  Future<void> scheduleCookingTimerAlarm({
    required int id,
    required String recipeId,
    required String recipeTitle,
    required String timerId,
    required int seconds,
  }) async {
    if (seconds <= 0) {
      await cancelCookingTimerAlarm(id);
      return;
    }

    _ensureTimeZonesInitialized();

    const androidDetails = AndroidNotificationDetails(
      'cooking_alarms',
      'Cooking Alarms',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    final scheduledDate = tz.TZDateTime.from(
      DateTime.now().add(Duration(seconds: seconds)),
      tz.local,
    );

    await _localNotifications.zonedSchedule(
      id: id,
      title: 'Timer Finished!',
      body: '$recipeTitle: A step is ready.',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: json.encode({
        'type': NotificationType.cooking.name,
        'recipeId': recipeId,
        'timerId': timerId,
      }),
    );
  }

  Future<void> cancelCookingTimerAlarm(int id) async {
    await _localNotifications.cancel(id: id);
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
