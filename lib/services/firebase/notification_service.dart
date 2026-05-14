import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

class NotificationService {
  final _messaging = FirebaseMessaging.instance;

  Future<void> init() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        // TODO: Show local notification
      });
    }
  }

  Future<String?> getToken() async {
    return await _messaging.getToken();
  }
}

final notificationServiceProvider = Provider((ref) => NotificationService());

final notificationCountProvider = StateProvider<int>((ref) => 0);
