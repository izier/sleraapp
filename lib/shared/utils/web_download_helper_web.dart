import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Triggers a browser download for [bytes] using a temporary object URL.
bool triggerWebFileDownload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
}) {
  try {
    final blob = web.Blob(
      <JSUint8Array>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName
      ..style.display = 'none';

    final body = web.document.body;
    if (body == null) {
      web.URL.revokeObjectURL(url);
      return false;
    }

    body.appendChild(anchor);
    anchor.click();
    anchor.remove();
    Future<void>.delayed(const Duration(seconds: 1), () {
      web.URL.revokeObjectURL(url);
    });
    return true;
  } catch (_) {
    return false;
  }
}
