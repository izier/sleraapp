import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'auth_exceptions.dart';

AuthException mapFirebaseAuthException(Object e) {
  if (e is AuthException) return e;

  if (e is GoogleSignInException) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      return const AuthException(AuthErrorType.cancelled);
    }
    return AuthException(
      AuthErrorType.invalidCredential,
      message: e.description,
    );
  }

  // Firebase Auth errors
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
      case 'invalid-email-address':
        return AuthException(AuthErrorType.invalidEmail, message: e.message);
      case 'wrong-password':
        return AuthException(AuthErrorType.wrongPassword, message: e.message);
      case 'user-not-found':
        return AuthException(AuthErrorType.userNotFound, message: e.message);
      case 'invalid-credential':
      case 'invalid-verification-code':
      case 'invalid-verification-id':
        return AuthException(AuthErrorType.invalidCredential, message: e.message);
      case 'email-already-in-use':
      case 'email-already-exists':
      case 'account-exists-with-different-credential':
        return AuthException(AuthErrorType.emailAlreadyInUse, message: e.message);
      case 'weak-password':
        return AuthException(AuthErrorType.weakPassword, message: e.message);
      case 'network-request-failed':
      case 'unavailable':
        return AuthException(AuthErrorType.network, message: e.message);
      case 'popup-closed-by-user':
      case 'popup-blocked':
      case 'cancelled-popup-request':
        return AuthException(AuthErrorType.popupClosed, message: e.message);
      case 'user-disabled':
        return AuthException(AuthErrorType.invalidCredential, message: e.message ?? 'User account is disabled');
      case 'too-many-requests':
        return AuthException(AuthErrorType.network, message: e.message ?? 'Too many requests. Please try again later');
      case 'operation-not-allowed':
        return AuthException(AuthErrorType.unknown, message: e.message ?? 'Operation not allowed');
    }
    return AuthException(AuthErrorType.unknown, message: e.message);
  }

  // General Firebase exceptions (e.g. Firestore / Cloud Functions)
  if (e is FirebaseException) {
    if (e.code == 'permission-denied' || e.code == 'unavailable') {
      return AuthException(AuthErrorType.network, message: e.message);
    }
    return AuthException(AuthErrorType.unknown, message: e.message);
  }

  // 🔑 STRING-BASED fallback (VERY IMPORTANT FOR WEB / PLATFORM INTEROP)
  final message = e.toString().toLowerCase();

  if (message.contains('invalid-credential')) {
    return const AuthException(AuthErrorType.invalidCredential);
  }
  if (message.contains('invalid-email') || message.contains('invalid email')) {
    return const AuthException(AuthErrorType.invalidEmail);
  }
  if (message.contains('wrong-password') || message.contains('wrong password')) {
    return const AuthException(AuthErrorType.wrongPassword);
  }
  if (message.contains('user-not-found') || message.contains('user not found')) {
    return const AuthException(AuthErrorType.userNotFound);
  }
  if (message.contains('email-already-in-use') ||
      message.contains('email-already-exists') ||
      message.contains('already in use') ||
      message.contains('already exists')) {
    return const AuthException(AuthErrorType.emailAlreadyInUse);
  }
  if (message.contains('weak-password') || message.contains('weak password')) {
    return const AuthException(AuthErrorType.weakPassword);
  }
  if (message.contains('network') || message.contains('unavailable')) {
    return const AuthException(AuthErrorType.network);
  }
  if (message.contains('popup') || message.contains('closed')) {
    return const AuthException(AuthErrorType.popupClosed);
  }
  if (message.contains('cancel')) {
    return const AuthException(AuthErrorType.cancelled);
  }

  return AuthException(AuthErrorType.unknown, message: e.toString());
}
