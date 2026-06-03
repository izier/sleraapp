class CulinaryQuantityTerms {
  const CulinaryQuantityTerms._();

  static const asNeededUnit = 'secukupnya';

  static const _asNeededPhrases = [
    'secukupnya',
    'sesuai selera',
    'to taste',
    'to season',
    'season to taste',
    'as needed',
    'as desired',
    'optional',
    'a pinch',
    'pinch',
    'cubit',
  ];

  static bool isAsNeededUnit(String unit) {
    final normalized = unit.trim().toLowerCase();
    return normalized == asNeededUnit ||
        normalized == 'to taste' ||
        normalized == 'as needed' ||
        normalized == 'as desired' ||
        normalized == 'optional';
  }

  static bool containsAsNeededPhrase(String value) {
    final normalized = _normalize(value);
    if (normalized.isEmpty) return false;
    return _asNeededPhrases.any((phrase) {
      return RegExp(
        r'(^|\s)' + RegExp.escape(phrase) + r'($|\s)',
      ).hasMatch(normalized);
    });
  }

  static String stripAsNeededPhrases(String value) {
    var result = _normalize(value);
    for (final phrase in _asNeededPhrases) {
      result = result.replaceAll(
        RegExp(r'(^|\s)' + RegExp.escape(phrase) + r'($|\s)'),
        ' ',
      );
    }
    return result
        .replaceAll(RegExp(r'\b(with|dengan|for|untuk)\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[,.()]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
