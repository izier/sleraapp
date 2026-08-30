import 'dart:ui';
import '../../../../l10n/app_localizations.dart';

/// Password validation policy for Slera user registration.
/// Enforces strong password rules:
/// - Minimum 8 characters
/// - At least 1 uppercase letter (A-Z)
/// - At least 1 number (0-9)
/// - At least 1 special/non-alphanumeric character (!@#\$%^&*...)
class PasswordPolicy {
  PasswordPolicy._();

  static const int minLength = 8;

  static bool hasMinLength(String password) => password.length >= minLength;

  static bool hasUppercase(String password) =>
      RegExp(r'[A-Z]').hasMatch(password);

  static bool hasNumber(String password) =>
      RegExp(r'[0-9]').hasMatch(password);

  static bool hasSpecialChar(String password) =>
      RegExp(r'[^a-zA-Z0-9]').hasMatch(password);

  static bool isValid(String password) {
    return hasMinLength(password) &&
        hasUppercase(password) &&
        hasNumber(password) &&
        hasSpecialChar(password);
  }

  static String? validate(
    String password,
    AppLocalizations t,
    Locale locale,
  ) {
    if (password.isEmpty) {
      return t.errorPasswordEmpty;
    }
    final isId = locale.languageCode == 'id';
    if (!hasMinLength(password)) {
      return isId
          ? 'Kata sandi minimal 8 karakter.'
          : 'Password must be at least 8 characters.';
    }
    if (!hasUppercase(password)) {
      return isId
          ? 'Kata sandi harus mengandung minimal 1 huruf besar (A-Z).'
          : 'Password must contain at least 1 uppercase letter (A-Z).';
    }
    if (!hasNumber(password)) {
      return isId
          ? 'Kata sandi harus mengandung minimal 1 angka (0-9).'
          : 'Password must contain at least 1 number (0-9).';
    }
    if (!hasSpecialChar(password)) {
      return isId
          ? 'Kata sandi harus mengandung minimal 1 simbol/karakter khusus (@#\$%...).'
          : 'Password must contain at least 1 special character (@#\$%...).';
    }
    return null;
  }
}
