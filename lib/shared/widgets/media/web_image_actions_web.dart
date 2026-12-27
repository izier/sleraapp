import 'dart:js_interop';
import 'package:web/web.dart' as web;

Future<bool> copyWebImageToClipboard(String url) async {
  try {
    final response = await web.window.fetch(url.toJS).toDart;
    if (!response.ok) return false;
    final blob = await response.blob().toDart;
    final mime = blob.type.isNotEmpty ? blob.type : 'image/png';
    if (mime != 'image/png') return false;
    final item = web.ClipboardItem({mime: blob}.jsify()! as JSObject);
    await web.window.navigator.clipboard.write([item].toJS).toDart;
    return true;
  } catch (_) {
    return false;
  }
}

void openWebImageInNewTab(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
}
