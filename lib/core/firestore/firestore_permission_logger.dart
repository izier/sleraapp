import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Centralized diagnostic logger for Firestore permission issues.
/// Produces short, high-visibility console outputs so developers
/// immediately identify which feature or collection failed security rules.
class FirestorePermissionLogger {
  const FirestorePermissionLogger._();

  /// Logs a concise, standardized message when a Firestore operation is denied permission.
  static void logIfPermissionDenied({
    required String feature,
    required Object error,
    String? path,
    String? operation,
    StackTrace? stackTrace,
  }) {
    if (isPermissionDenied(error)) {
      final details = error is FirebaseException
          ? (error.message ?? error.code)
          : error.toString();
      final op = operation != null ? ' ($operation)' : '';
      final target = path != null ? ' on [$path]' : '';
      debugPrint('[Firestore:PERMISSION_DENIED] $feature$op$target: $details');

      if (stackTrace != null) {
        final lines = stackTrace.toString().split('\n');
        final appLines = lines
            .where((l) => l.contains('package:slera') || l.contains('lib/'))
            .toList();
        if (appLines.isNotEmpty) {
          for (final line in appLines.take(4)) {
            debugPrint('[Firestore:PERMISSION_DENIED]   at ${line.trim()}');
          }
        } else {
          for (final line in lines.take(3)) {
            if (line.trim().isNotEmpty) {
              debugPrint('[Firestore:PERMISSION_DENIED]   at ${line.trim()}');
            }
          }
        }
      }
    }
  }

  /// Determines if an exception represents a Firestore permission denial.
  static bool isPermissionDenied(Object? error) {
    if (error == null) return false;
    if (error is FirebaseException) {
      return error.code == 'permission-denied' ||
          error.code == 'permission_denied';
    }
    final str = error.toString().toLowerCase();
    return str.contains('permission-denied') ||
        str.contains('permission_denied') ||
        str.contains('permission denied');
  }
}

