import 'package:flutter/foundation.dart';

class Logger {
  const Logger._();

  static bool get enabled => kDebugMode;

  static void log(String message) {
    if (!enabled) return;
    debugPrint('[LOG] $message');
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (!enabled) return;

    // On Web, raw JS objects (LegacyJavaScriptObject) can crash Flutter's 
    // diagnostic system. We stringify them immediately to keep them safe.
    final sanitizedError = kIsWeb && error != null ? error.toString() : error;

    debugPrint('[ERROR] $message');
    if (sanitizedError != null) {
      debugPrint('$sanitizedError');
    }
    if (stackTrace != null) {
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
