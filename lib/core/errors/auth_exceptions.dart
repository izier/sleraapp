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
  const AuthException(this.type);
  final AuthErrorType type;
}
