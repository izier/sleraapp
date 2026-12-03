import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../app/router/app_router.dart';
import '../../app/router/route_names.dart';
import '../../core/utils/logger.dart';
import '../../features/activity/domain/entities/user_notification.dart';
import '../../features/activity/domain/services/notification_navigation_target.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../l10n/app_localizations.dart';

const int _cookingTimerNotificationBase = 100000;
const int _cookingTimerNotificationRange = 800000;
const int _notificationDedupeIdBase = 900000;
const int _notificationDedupeIdRange = 90000;
const Duration defaultPantryExpiryCheckDebounce = Duration(seconds: 20);

bool _timeZonesInitialized = false;

int stableNotificationHash(String key) {
  const offsetBasis = 2166136261;
  const prime = 16777619;
  var hash = offsetBasis;

  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * prime) & 0x7fffffff;
  }

  return hash;
}

int cookingTimerNotificationId({
  required String recipeId,
  required String timerId,
}) {
  return _cookingTimerNotificationBase +
      (stableNotificationHash('$recipeId|$timerId') %
          _cookingTimerNotificationRange);
}

int dedupedLocalNotificationId(String dedupeKey) {
  return _notificationDedupeIdBase +
      (stableNotificationHash(dedupeKey) % _notificationDedupeIdRange);
}

String notificationDedupeDocId(String dedupeKey) {
  return 'dedupe_${stableNotificationHash(dedupeKey)}';
}

String pantryExpiryDedupeKey({
  required DateTime date,
  required Iterable<PantryLine> items,
}) {
  final day = _dayKey(date);
  final itemKeys =
      items
          .map((item) {
            final expiration = item.expirationExpected;
            final expirationDay = expiration != null ? _dayKey(expiration) : '';
            return '${item.id}:$expirationDay';
          })
          .where((key) => key.trim().isNotEmpty)
          .toList()
        ..sort();
  return 'pantry_expiry:$day:${itemKeys.join('|')}';
}

List<PantryLine> expiringPantryItems({
  required Iterable<PantryLine> items,
  required DateTime now,
}) {
  final expiringItems = <PantryLine>[];

  for (final item in items) {
    final expiration = item.expirationExpected;
    if (expiration == null) continue;

    final difference = expiration.difference(now).inDays;
    if (difference >= 0 && difference <= 3) {
      expiringItems.add(item);
    }
  }

  return expiringItems;
}

String? pantryExpiryCheckSignature({
  required DateTime date,
  required Iterable<PantryLine> items,
}) {
  final expiringItems = expiringPantryItems(items: items, now: date);
  if (expiringItems.isEmpty) return null;
  return pantryExpiryDedupeKey(date: date, items: expiringItems);
}

String _dayKey(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

@visibleForTesting
tz.Location resolveLocalTimeZoneLocation({
  DateTime? now,
}) {
  final sample = now ?? DateTime.now();
  final locations = tz.timeZoneDatabase.locations;
  final rawName = sample.timeZoneName.trim();
  if (rawName.isNotEmpty && locations.containsKey(rawName)) {
    return locations[rawName]!;
  }

  const preferredByOffsetHours = <int, List<String>>{
    7: ['Asia/Jakarta', 'Asia/Bangkok'],
    8: ['Asia/Singapore', 'Asia/Makassar', 'Asia/Hong_Kong'],
    9: ['Asia/Tokyo', 'Asia/Seoul'],
    0: ['UTC', 'Europe/London'],
    -5: ['America/New_York'],
    -8: ['America/Los_Angeles'],
    1: ['Europe/Berlin', 'Europe/Paris'],
    10: ['Australia/Sydney'],
  };
  final preferred =
      preferredByOffsetHours[sample.timeZoneOffset.inHours] ?? const <String>[];
  for (final candidate in preferred) {
    final loc = locations[candidate];
    if (loc != null &&
        loc.currentTimeZone.offset == sample.timeZoneOffset) {
      return loc;
    }
  }

  for (final loc in locations.values) {
    if (loc.currentTimeZone.offset == sample.timeZoneOffset) {
      return loc;
    }
  }
  return tz.UTC;
}

void _ensureTimeZonesInitialized() {
  if (_timeZonesInitialized) return;
  tz_data.initializeTimeZones();
  tz.setLocalLocation(resolveLocalTimeZoneLocation());
  _timeZonesInitialized = true;
}

@visibleForTesting
void ensureTimeZonesInitializedForTest() => _ensureTimeZonesInitialized();

class PantryExpiryNotificationScheduler {
  PantryExpiryNotificationScheduler({
    required Future<void> Function(List<PantryLine> items) checkExpiringItems,
    Duration debounceDuration = defaultPantryExpiryCheckDebounce,
    DateTime Function()? now,
  }) : _checkExpiringItems = checkExpiringItems,
       _debounceDuration = debounceDuration,
       _now = now ?? DateTime.now;

  final Future<void> Function(List<PantryLine> items) _checkExpiringItems;
  final Duration _debounceDuration;
  final DateTime Function() _now;

  Timer? _timer;
  String? _pendingSignature;
  String? _lastDispatchedSignature;

  void schedule(List<PantryLine> items) {
    final date = _now();
    final expiringItems = expiringPantryItems(items: items, now: date);

    if (expiringItems.isEmpty) {
      _clearPending();
      return;
    }

    final signature = pantryExpiryDedupeKey(date: date, items: expiringItems);
    if (signature == _pendingSignature ||
        signature == _lastDispatchedSignature) {
      return;
    }

    final snapshot = List<PantryLine>.unmodifiable(expiringItems);
    _pendingSignature = signature;
    _timer?.cancel();
    _timer = Timer(_debounceDuration, () async {
      final dispatchSignature = _pendingSignature;
      _clearPending();
      if (dispatchSignature == null ||
          dispatchSignature == _lastDispatchedSignature) {
        return;
      }

      _lastDispatchedSignature = dispatchSignature;
      await _checkExpiringItems(snapshot);
    });
  }

  void _clearPending() {
    _timer?.cancel();
    _timer = null;
    _pendingSignature = null;
  }

  void dispose() {
    _clearPending();
  }
}

class NotificationService {
  NotificationService(
    this._ref, {
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    bool? isWeb,
    Future<bool> Function()? isMessagingSupported,
    Stream<RemoteMessage>? onMessageStream,
    Stream<RemoteMessage>? onMessageOpenedAppStream,
  }) : _injectedMessaging = messaging,
       _injectedLocalNotifications = localNotifications,
       _isWeb = isWeb ?? kIsWeb,
       _isMessagingSupported = isMessagingSupported,
       _onMessageStream = onMessageStream,
       _onMessageOpenedAppStream = onMessageOpenedAppStream;

  final Ref _ref;
  final FirebaseMessaging? _injectedMessaging;
  final FlutterLocalNotificationsPlugin? _injectedLocalNotifications;
  final bool _isWeb;
  final Future<bool> Function()? _isMessagingSupported;
  final Stream<RemoteMessage>? _onMessageStream;
  final Stream<RemoteMessage>? _onMessageOpenedAppStream;

  FirebaseMessaging get _messaging =>
      _injectedMessaging ?? FirebaseMessaging.instance;
  FlutterLocalNotificationsPlugin get _localNotifications =>
      _injectedLocalNotifications ?? FlutterLocalNotificationsPlugin();

  void _handleNotificationClick(String payload) {
    try {
      if (payload.startsWith('{')) {
        final decoded = json.decode(payload);
        if (decoded is Map) {
          _handleNotificationData(Map<String, dynamic>.from(decoded));
        }
      } else {
        if (payload.contains('recipe')) {
          rootNavigatorKey.currentContext?.go(RouteNames.home);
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

    final target = notificationNavigationTarget(
      type: notificationTypeFromMetadata(data),
      metadata: data,
    );
    if (target == null) return;

    if (target.replace || isShellBranchLocation(target.location)) {
      context.go(target.location, extra: target.extra);
    } else {
      context.push(target.location, extra: target.extra);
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

  Future<bool> _checkMessagingSupported() async {
    try {
      return await (_isMessagingSupported?.call() ?? _messaging.isSupported());
    } catch (_) {
      return false;
    }
  }

  Future<void> init() async {
    if (_isWeb) {
      final supported = await _checkMessagingSupported();
      if (!supported) {
        Logger.log(
          'Notifications: Web push messaging is not supported in this browser context',
        );
        return;
      }

      try {
        await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      } catch (e) {
        Logger.log('Notifications: Web permission request skipped ($e)');
        return;
      }

      _listenToMessagingStreams();
      try {
        final initialMessage = await _messaging.getInitialMessage();
        if (initialMessage != null) {
          _handleRemoteMessageClick(initialMessage);
        }
      } catch (e) {
        Logger.log('Notifications: Web initial message check skipped ($e)');
      }
      return;
    }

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
    _listenToMessagingStreams();
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleRemoteMessageClick(initialMessage);
    }
  }

  void _listenToMessagingStreams() {
    (_onMessageStream ?? FirebaseMessaging.onMessage).listen((
      RemoteMessage message,
    ) {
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

    (_onMessageOpenedAppStream ?? FirebaseMessaging.onMessageOpenedApp).listen(
      _handleRemoteMessageClick,
    );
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
    String? dedupeKey,
  }) async {
    var savedBeforeDisplay = false;
    if (saveToHistory && dedupeKey != null) {
      savedBeforeDisplay = await saveNotification(
        title: title,
        body: body,
        type: type,
        metadata: metadata,
        dedupeKey: dedupeKey,
      );
      if (!savedBeforeDisplay) return;
    }

    if (!_isWeb) {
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
        id: dedupeKey != null
            ? dedupedLocalNotificationId(dedupeKey)
            : DateTime.now().millisecondsSinceEpoch % 1000000,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    }

    if (saveToHistory && !savedBeforeDisplay) {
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
    if (_isWeb) return;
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

    final t = lookupAppLocalizations(PlatformDispatcher.instance.locale);
    await _localNotifications.zonedSchedule(
      id: id,
      title: t.timerFinishedTitle,
      body: t.timerFinishedBody(recipeTitle),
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
    if (_isWeb) return;
    await _localNotifications.cancel(id: id);
  }

  static const int ongoingCookingNotificationId = 999000;

  Future<void> showOngoingCookingNotification({
    required String recipeId,
    required String recipeTitle,
    required int stepIndex,
    required int totalSteps,
    required String stepInstruction,
    String? timerText,
  }) async {
    if (_isWeb) return;
    const androidDetails = AndroidNotificationDetails(
      'active_cooking_session',
      'Active Cooking Session',
      channelDescription:
          'Ongoing status card showing step instructions and timer progress',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: false,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: false,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final stepLabel = 'Step ${stepIndex + 1}/$totalSteps';
    final title = '🍳 $recipeTitle ($stepLabel)';
    final body = timerText != null && timerText.isNotEmpty
        ? '⏱️ $timerText • $stepInstruction'
        : stepInstruction;

    await _localNotifications.show(
      id: ongoingCookingNotificationId,
      title: title,
      body: body,
      notificationDetails: details,
      payload: json.encode({
        'type': NotificationType.cooking.name,
        'recipeId': recipeId,
      }),
    );
  }

  Future<void> cancelOngoingCookingNotification() async {
    if (_isWeb) return;
    await _localNotifications.cancel(id: ongoingCookingNotificationId);
  }

  Future<bool> saveNotification({
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic> metadata = const {},
    String? dedupeKey,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return true;

    try {
      final notificationMetadata = Map<String, dynamic>.from(metadata);
      if (dedupeKey != null && dedupeKey.isNotEmpty) {
        notificationMetadata['dedupeKey'] = dedupeKey;
      }

      final data = {
        'userId': user.id,
        'title': title,
        'body': body,
        'type': type.name,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'metadata': notificationMetadata,
      };

      if (dedupeKey == null || dedupeKey.isEmpty) {
        await FirebaseFirestore.instance.collection('notifications').add(data);
        return true;
      }

      final docRef = FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationDedupeDocId('${user.id}:$dedupeKey'));
      return await FirebaseFirestore.instance.runTransaction<bool>((
        transaction,
      ) async {
        final existing = await transaction.get(docRef);
        if (existing.exists) return false;
        transaction.set(docRef, data);
        return true;
      });
    } catch (_) {
      // Ignore background errors. A history-write failure should not suppress
      // the local alert that triggered it.
      return true;
    }
  }

  Future<void> checkExpiringItems(List<PantryLine> items) async {
    final now = DateTime.now();
    final expiringItems = expiringPantryItems(items: items, now: now);

    if (expiringItems.isNotEmpty) {
      final expiringSoonCount = expiringItems.length;
      final dedupeKey = pantryExpiryDedupeKey(date: now, items: expiringItems);
      final t = lookupAppLocalizations(PlatformDispatcher.instance.locale);
      await showLocalNotification(
        title: t.pantryAlertTitle,
        body: t.pantryAlertExpiringSoonBody(expiringSoonCount),
        channelId: 'pantry_alerts',
        channelName: 'Pantry Alerts',
        saveToHistory: true,
        type: NotificationType.pantry,
        metadata: {
          'pantryLineIds': expiringItems.map((item) => item.id).toList(),
          'dedupeScope': 'per_item_per_day',
        },
        dedupeKey: dedupeKey,
      );
    }
  }
}

final notificationServiceProvider = Provider((ref) => NotificationService(ref));

final notificationCountProvider = StateProvider<int>((ref) => 0);
