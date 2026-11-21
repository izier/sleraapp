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

  static final List<RegExp> _asNeededPhraseRegexes = [
    for (final phrase in _asNeededPhrases)
      RegExp(r'(^|\s)' + RegExp.escape(phrase) + r'($|\s)'),
  ];
  static final RegExp _connectorWordsRegex = RegExp(
    r'\b(with|dengan|for|untuk)\b',
  );
  static final RegExp _punctuationRegex = RegExp(r'[,.()]+');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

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
    for (final regex in _asNeededPhraseRegexes) {
      if (regex.hasMatch(normalized)) return true;
    }
    return false;
  }

  static String stripAsNeededPhrases(String value) {
    var result = _normalize(value);
    for (final regex in _asNeededPhraseRegexes) {
      result = result.replaceAll(regex, ' ');
    }
    return result
        .replaceAll(_connectorWordsRegex, ' ')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(_punctuationRegex, ' ')
        .replaceAll(_whitespaceRegex, ' ')
        .trim();
  }
}
