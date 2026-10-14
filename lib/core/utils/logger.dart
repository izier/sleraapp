import 'package:flutter/foundation.dart';

import '../firestore/firestore_permission_logger.dart';

class Logger {
  const Logger._();

  static bool get enabled => kDebugMode;

  static void log(String message, {Map<String, Object?> data = const {}}) {
    if (!enabled) return;
    debugPrint(_format('LOG', message, data: data));
  }

  static void warn(
    String message, [
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> data = const {},
  ]) {
    if (!enabled) return;
    if (error != null) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: message,
        error: error,
      );
    }
    final sanitizedError = kIsWeb && error != null ? error.toString() : error;
    debugPrint(_format('WARN', message, data: data));
    if (sanitizedError != null) {
      debugPrint(redact(sanitizedError));
    }
    if (stackTrace != null) {
      debugPrint(redact(stackTrace));
    }
  }

  static void error(
    String message, [
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> data = const {},
  ]) {
    if (!enabled) return;
    if (error != null) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: message,
        error: error,
      );
    }

    // On Web, raw JS objects (LegacyJavaScriptObject) can crash Flutter's
    // diagnostic system. We stringify them immediately to keep them safe.
    final sanitizedError = kIsWeb && error != null ? error.toString() : error;

    debugPrint(_format('ERROR', message, data: data));
    if (sanitizedError != null) {
      debugPrint(redact(sanitizedError));
    }
    if (stackTrace != null) {
      debugPrint(redact(stackTrace));
    }
  }

  static String _format(
    String level,
    String message, {
    Map<String, Object?> data = const {},
  }) {
    final buffer = StringBuffer('[$level] ${redact(message)}');
    if (data.isNotEmpty) {
      buffer.write(' ');
      buffer.write(redact(data));
    }
    return buffer.toString();
  }

  @visibleForTesting
  static String redact(Object? value) {
    var text = value.toString();
    text = text.replaceAll(
      RegExp(r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}'),
      '<email>',
    );
    text = text.replaceAllMapped(
      RegExp(
        r'([?&](?:api[_-]?key|key|token|access[_-]?token|auth|password|secret|signature|sig)=)[^&\s]+',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}<redacted>',
    );
    text = text.replaceAllMapped(
      RegExp(
        r'\b(api[_-]?key|token|access[_-]?token|refresh[_-]?token|password|secret|signature|sig)\s*[:=]\s*[^,\s)}]+',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}=<redacted>',
    );
    text = text.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
      'Bearer <redacted>',
    );
    return text;
  }
}
