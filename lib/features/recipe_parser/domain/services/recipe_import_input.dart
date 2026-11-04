final RegExp _httpUrlPattern = RegExp(
  r'''https?:\/\/[^\s<>"']+''',
  caseSensitive: false,
);

/// Extracts the first valid HTTP/HTTPS URL from [input], supporting both
/// bare URLs and OS share payloads that include titles or captions alongside
/// the link.
String? recipeImportUrlFromInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;

  for (final match in _httpUrlPattern.allMatches(trimmed)) {
    final raw = match.group(0);
    if (raw == null || raw.isEmpty) continue;
    final candidate = _trimTrailingUrlPunctuation(raw.trim());
    if (candidate.isEmpty) continue;

    final uri = Uri.tryParse(candidate);
    final scheme = uri?.scheme.toLowerCase();
    if (uri == null ||
        (scheme != 'http' && scheme != 'https') ||
        uri.host.trim().isEmpty) {
      continue;
    }

    return uri.toString();
  }

  return null;
}

/// Extracts any non-URL text (such as a shared social caption or title) that
/// accompanied a URL in [input].
String? recipeImportAdditionalContextFromInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;

  final withoutUrls = trimmed
      .replaceAll(_httpUrlPattern, ' ')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  if (withoutUrls.isEmpty) return null;
  return withoutUrls.length > 4000
      ? withoutUrls.substring(0, 4000)
      : withoutUrls;
}

String _trimTrailingUrlPunctuation(String value) {
  return value.replaceFirst(RegExp(r'[),.\];!?]+$'), '');
}
