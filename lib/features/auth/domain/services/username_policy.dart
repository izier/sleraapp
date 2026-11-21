class UsernamePolicy {
  UsernamePolicy._();

  static const minLength = 3;
  static const maxLength = 50;

  static final RegExp _allowedPattern = RegExp(r'^[a-z0-9._]+$');
  static final RegExp _unsafePattern = RegExp(r'[^a-z0-9._]+');
  static final RegExp _edgeSeparatorsPattern = RegExp(r'^[._]+|[._]+$');
  static final RegExp _multiDotPattern = RegExp(r'\.+');
  static final RegExp _nonAlnumPattern = RegExp(r'[^a-z0-9]+');

  static String normalize(String value) => value.trim().toLowerCase();

  static bool isValid(String value) {
    final normalized = normalize(value);
    return normalized.length >= minLength &&
        normalized.length <= maxLength &&
        _allowedPattern.hasMatch(normalized);
  }

  static String fallbackFromSeed({required String seed, required String uid}) {
    final base = normalize(seed)
        .replaceAll(_unsafePattern, '.')
        .replaceAll(_multiDotPattern, '.')
        .replaceAll(_edgeSeparatorsPattern, '');
    final safeBase = base.length >= minLength ? base : 'user';
    final uidPart = normalize(uid).replaceAll(_nonAlnumPattern, '');
    final suffix = uidPart.length <= 8 ? uidPart : uidPart.substring(0, 8);
    final safeSuffix = suffix.isEmpty ? 'user' : suffix;
    final maxBaseLength = maxLength - safeSuffix.length - 1;
    final clippedBase = safeBase.length > maxBaseLength
        ? safeBase.substring(0, maxBaseLength)
        : safeBase;

    return '$clippedBase.$safeSuffix';
  }
}
