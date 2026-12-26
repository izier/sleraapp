import 'dart:async';

/// Serializes rapid optimistic toggles per key so that the remote database
/// always converges to the user's **latest** intent.
///
/// Example: tapping Like then Unlike within 100ms sends the Like write,
/// notices `desired != lastCommitted` when it finishes, and immediately sends
/// the final Unlike write—never leaving stale out-of-order state in Firestore.
class LatestIntentCoordinator {
  LatestIntentCoordinator();

  final Map<String, bool> _desired = {};
  final Map<String, bool> _inFlight = {};

  /// Queues a boolean toggle intent for [key].
  ///
  /// [commit] performs the remote write for the latest desired value.
  /// [onRollback] is called if the final remote write throws.
  Future<void> enqueue({
    required String key,
    required bool desired,
    required Future<void> Function(bool value) commit,
    void Function(Object error, StackTrace stackTrace)? onRollback,
  }) async {
    _desired[key] = desired;
    if (_inFlight[key] == true) {
      return;
    }

    _inFlight[key] = true;
    try {
      while (_desired.containsKey(key)) {
        final target = _desired.remove(key)!;
        try {
          await commit(target);
        } catch (e, st) {
          // Only roll back if the user has not issued a newer intent.
          if (!_desired.containsKey(key)) {
            onRollback?.call(e, st);
            rethrow;
          }
        }
      }
    } finally {
      _inFlight.remove(key);
    }
  }
}
