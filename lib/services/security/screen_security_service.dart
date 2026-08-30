import 'package:flutter/services.dart';

/// Service to enable/disable screenshot and screen recording protection
/// when viewing sensitive, view-once, or timed ephemeral media.
class ScreenSecurityService {
  ScreenSecurityService._();

  static const MethodChannel _channel = MethodChannel('slera/screen_security');

  static Future<void> enableSecureScreen() async {
    try {
      await _channel.invokeMethod('enableSecureScreen');
    } catch (_) {
      // Gracefully no-op on platforms without the channel (e.g. desktop/web testing)
    }
  }

  static Future<void> disableSecureScreen() async {
    try {
      await _channel.invokeMethod('disableSecureScreen');
    } catch (_) {
      // Gracefully no-op on platforms without the channel
    }
  }
}
