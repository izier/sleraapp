import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/logger.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

/// Returns the authenticated user's UID only when the Riverpod [authStateProvider]
/// and the active [FirebaseAuth] session agree, preventing cached profiles from
/// issuing Firestore queries with a missing/mismatched auth token.
String? verifiedAuthenticatedUid(
  Ref ref, {
  bool checkFirebaseAuth = true,
}) {
  final uid = ref.watch(authStateProvider.select((s) => s.asData?.value?.id));
  if (uid == null || uid.isEmpty) return null;

  if (checkFirebaseAuth && Firebase.apps.isNotEmpty) {
    try {
      final authUid = FirebaseAuth.instance.currentUser?.uid;
      if (authUid == null || authUid != uid) {
        return null;
      }
    } catch (_) {
      return null;
    }
  }
  return uid;
}

/// Wraps a Firestore-backed [source] stream so recoverable [FirebaseException]s
/// (such as `permission-denied` on stale/private references) log a diagnostic and
/// emit [fallback] instead of leaving UI listeners in a broken error state.
Stream<T> resilientFirestoreStream<T>(
  Stream<T> source, {
  required T fallback,
  required String contextLabel,
}) async* {
  var hasEmitted = false;
  try {
    await for (final value in source) {
      hasEmitted = true;
      yield value;
    }
  } on FirebaseException catch (e, st) {
    Logger.error(
      'Firestore stream failed ($contextLabel)',
      e,
      st,
      {'code': e.code, 'context': contextLabel},
    );
    if (!hasEmitted) {
      yield fallback;
    }
  }
}
