enum AuthErrorType {
  invalidEmail,
  wrongPassword,
  userNotFound,
  emailAlreadyInUse,
  usernameAlreadyInUse,
  weakPassword,
  network,
  cancelled,
  popupClosed,
  invalidCredential,
  requiresRecentLogin,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.type, {this.message});
  final AuthErrorType type;
  final String? message;

  @override
  String toString() => message != null && message!.isNotEmpty
      ? 'AuthException($type, message: $message)'
      : 'AuthException($type)';
}
