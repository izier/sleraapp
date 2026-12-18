import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart' as web;

import 'url_strategy.dart' show normalizeLegacyHashRoute;

void configureAppUrlStrategy() {
  final location = web.window.location;
  final normalized = normalizeLegacyHashRoute(
    hash: location.hash,
    search: location.search,
  );
  if (normalized != null) {
    web.window.history.replaceState(null, '', normalized);
  }
  usePathUrlStrategy();
}
