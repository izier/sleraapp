enum RecipeLocalMediaKind { video, image }

final RegExp _httpUrlPattern = RegExp(
  r'''https?:\/\/[^\s<>"']+''',
  caseSensitive: false,
);

final RegExp _localVideoExtPattern = RegExp(
  r'\.(mp4|mov|m4v|webm|3gp|mkv|avi)$',
  caseSensitive: false,
);

final RegExp _localImageExtPattern = RegExp(
  r'\.(jpe?g|png|webp|heic|heif|bmp)$',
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

/// Detects whether [input] represents a local device media file path (e.g.
/// shared via Android/iOS Share Intent) rather than an HTTP URL or recipe text.
({String path, RecipeLocalMediaKind kind})? recipeImportLocalMediaFromInput(
  String input,
) {
  final trimmed = input.trim();
  if (trimmed.isEmpty || trimmed.contains('\n')) return null;
  if (recipeImportUrlFromInput(trimmed) != null) return null;

  var candidate = trimmed;
  final hadFileScheme = candidate.startsWith('file://');
  if (hadFileScheme) {
    final parsedFileUri = Uri.tryParse(candidate);
    candidate = parsedFileUri != null
        ? Uri.decodeComponent(parsedFileUri.path)
        : candidate.substring(7);
    // Normalize Windows drive paths like `/C:/path/file.mp4` -> `C:/path/file.mp4`
    if (RegExp(r'^\/[A-Za-z]:[\\/]').hasMatch(candidate)) {
      candidate = candidate.substring(1);
    }
  }

  final looksLikePath =
      hadFileScheme ||
      candidate.startsWith('/') ||
      candidate.startsWith(r'\') ||
      candidate.startsWith('content://') ||
      RegExp(r'^[A-Za-z]:[\\/]').hasMatch(candidate);
  if (!looksLikePath) return null;

  if (_localVideoExtPattern.hasMatch(candidate)) {
    return (path: candidate, kind: RecipeLocalMediaKind.video);
  }
  if (_localImageExtPattern.hasMatch(candidate)) {
    return (path: candidate, kind: RecipeLocalMediaKind.image);
  }
  return null;
}

/// Resolves an appropriate MIME type for a local video or image path/filename.
String recipeImportMimeTypeForPath(
  String path, {
  required RecipeLocalMediaKind kind,
}) {
  final lower = path.toLowerCase();
  if (kind == RecipeLocalMediaKind.video) {
    if (lower.endsWith('.mov')) return 'video/quicktime';
    if (lower.endsWith('.webm')) return 'video/webm';
    if (lower.endsWith('.m4v')) return 'video/x-m4v';
    if (lower.endsWith('.3gp')) return 'video/3gpp';
    return 'video/mp4';
  }
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
  return 'image/jpeg';
}

String _trimTrailingUrlPunctuation(String value) {
  return value.replaceFirst(RegExp(r'[),.\];!?]+$'), '');
}
