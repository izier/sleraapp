String? recipeImportUrlFromInput(String input) {
  final candidate = _trimTrailingUrlPunctuation(input.trim());
  if (candidate.isEmpty || candidate.contains(RegExp(r'\s'))) return null;

  final uri = Uri.tryParse(candidate);
  final scheme = uri?.scheme.toLowerCase();
  if (uri == null ||
      (scheme != 'http' && scheme != 'https') ||
      uri.host.trim().isEmpty) {
    return null;
  }

  return uri.toString();
}

String _trimTrailingUrlPunctuation(String value) {
  return value.replaceFirst(RegExp(r'[),.;]+$'), '');
}
