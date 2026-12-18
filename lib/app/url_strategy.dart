import 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart' as impl;

/// Configures path-based web URL routing and normalizes legacy `#/...`
/// hash deep-links on web startup. No-op on non-web platforms.
void configureAppUrlStrategy() => impl.configureAppUrlStrategy();

/// Pure helper that converts a legacy hash fragment (e.g. `#/privacy?x=1`)
/// into a clean path-based relative URL (`/privacy?x=1`). Returns `null` when
/// [hash] is not a legacy router hash path.
String? normalizeLegacyHashRoute({
  required String hash,
  String search = '',
}) {
  if (!hash.startsWith('#/')) return null;
  final rawTarget = hash.substring(1);
  if (rawTarget.isEmpty) return '/';
  if (search.isEmpty || rawTarget.contains('?')) {
    return rawTarget;
  }
  return '$rawTarget$search';
}
