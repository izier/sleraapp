import 'dart:typed_data';

/// Triggers a browser download for [bytes] on Web; returns `false` on non-Web platforms.
bool triggerWebFileDownload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  return false;
}
