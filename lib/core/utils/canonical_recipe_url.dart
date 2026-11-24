import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Canonical representation of a recipe URL for cache lookup and deduplication.
class CanonicalRecipeUrl {
  const CanonicalRecipeUrl({
    required this.rawUrl,
    required this.cleanSourceUrl,
    required this.canonicalCacheKey,
    required this.cacheHash,
    required this.legacyHash,
  });

  /// Original trimmed input URL.
  final String rawUrl;

  /// Clickable URL stripped of tracking parameters and normalized for display/storage.
  final String cleanSourceUrl;

  /// Canonical source URL alias matching [cleanSourceUrl].
  String get canonicalUrl => cleanSourceUrl;

  /// Stable platform-unified key used to compute [cacheHash].
  final String canonicalCacheKey;

  /// 64-character lowercase SHA-256 hex digest of [canonicalCacheKey].
  final String cacheHash;

  /// Legacy SHA-256 hex digest of the raw lowercased URL (first 500 chars).
  final String legacyHash;
}

const Set<String> _trackingQueryParams = {
  'fbclid',
  'gclid',
  'dclid',
  'msclkid',
  'igsh',
  'igshid',
  'ig_rid',
  'si',
  'feature',
  't',
  's',
  'ref',
  'ref_src',
  'ref_url',
  'is_from_webapp',
  'sender_device',
  'sender_web_id',
  'share_id',
  'share_app_id',
  'share_author_id',
  'share_link_id',
  '_r',
  '_t',
  'tt_from',
  'u_code',
  'sec_uid',
  'app',
  'rdid',
  'mibextid',
  'fb_action_ids',
  'fb_action_types',
  'fb_source',
  'mc_cid',
  'mc_eid',
  'yclid',
  'spm',
  'scm',
};

bool _isTrackingParam(String key) {
  final lower = key.toLowerCase();
  return lower.startsWith('utm_') || _trackingQueryParams.contains(lower);
}

String _normalizeHost(String rawHost) {
  final lower = rawHost.toLowerCase().trim();
  if (lower.isEmpty) return lower;
  final labels = lower.split('.');
  if (labels.length >= 3 &&
      (labels.first == 'www' ||
          labels.first == 'm' ||
          labels.first == 'mobile')) {
    return labels.sublist(1).join('.');
  }
  return lower;
}

String _normalizePath(String rawPath) {
  if (rawPath.isEmpty || rawPath == '/') return '';
  final collapsed = rawPath.replaceAll(RegExp(r'/+'), '/');
  if (collapsed.length > 1 && collapsed.endsWith('/')) {
    return collapsed.substring(0, collapsed.length - 1);
  }
  return collapsed == '/' ? '' : collapsed;
}

String _sortedCleanQuery(Uri uri) {
  final params = uri.queryParametersAll;
  if (params.isEmpty) return '';

  final entries = <MapEntry<String, String>>[];
  final sortedKeys = params.keys
      .where((k) => !_isTrackingParam(k))
      .toList()
    ..sort();
  for (final key in sortedKeys) {
    final values = List<String>.from(params[key] ?? const [])..sort();
    if (values.isEmpty) {
      entries.add(MapEntry(key, ''));
    } else {
      for (final value in values) {
        entries.add(MapEntry(key, value));
      }
    }
  }
  if (entries.isEmpty) return '';

  return entries
      .map(
        (e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
      )
      .join('&');
}

String _sha256Hex(String value) {
  return sha256.convert(utf8.encode(value)).toString();
}

String _computeLegacyHash(String trimmedRaw) {
  final lower = trimmedRaw.toLowerCase();
  final clipped = lower.length > 500 ? lower.substring(0, 500) : lower;
  return _sha256Hex(clipped);
}

/// Normalizes [rawUrl] for cross-variant recipe deduplication and `parsed_cache` lookup.
///
/// Returns `null` if [rawUrl] is not a valid HTTP/HTTPS URL.
CanonicalRecipeUrl? canonicalizeRecipeUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  final scheme = uri?.scheme.toLowerCase();
  if (uri == null ||
      (scheme != 'http' && scheme != 'https') ||
      uri.host.trim().isEmpty) {
    return null;
  }

  final rawHost = uri.host.toLowerCase();
  final host = _normalizeHost(rawHost);
  final cleanPath = _normalizePath(uri.path);
  final cleanQuery = _sortedCleanQuery(uri);
  final querySuffix = cleanQuery.isEmpty ? '' : '?$cleanQuery';
  final legacyHash = _computeLegacyHash(trimmed);

  // 1. YouTube
  if (host == 'youtu.be' ||
      host == 'youtube.com' ||
      host == 'youtube-nocookie.com' ||
      host.endsWith('.youtube.com')) {
    String? ytId;
    if (host == 'youtu.be') {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      if (seg != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(seg)) {
        ytId = seg;
      }
    } else {
      final vParam = uri.queryParameters['v'];
      if (vParam != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(vParam)) {
        ytId = vParam;
      } else {
        final match = RegExp(
          r'^/(?:embed|v|shorts|live)/([A-Za-z0-9_-]{6,20})(?:/|$)',
          caseSensitive: false,
        ).firstMatch(uri.path);
        ytId = match?.group(1);
      }
    }
    if (ytId != null && ytId.isNotEmpty) {
      final cacheKey = 'youtube:$ytId';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://www.youtube.com/watch?v=$ytId',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 2. Instagram
  if (host == 'instagram.com' ||
      host == 'instagr.am' ||
      host.endsWith('.instagram.com') ||
      host.endsWith('.instagr.am')) {
    final directMatch = RegExp(
      r'^/(p|reel|reels|tv)/([A-Za-z0-9_-]+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final userMatch = RegExp(
      r'^/([A-Za-z0-9._-]+)/(p|reel|reels|tv)/([A-Za-z0-9_-]+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    String? kind;
    String? shortcode;
    if (directMatch != null) {
      kind = directMatch.group(1)!.toLowerCase();
      shortcode = directMatch.group(2);
    } else if (userMatch != null) {
      final seg = userMatch.group(1)!.toLowerCase();
      if (seg != 'share' && seg != 'accounts') {
        kind = userMatch.group(2)!.toLowerCase();
        shortcode = userMatch.group(3);
      }
    }
    if (shortcode != null && shortcode.isNotEmpty) {
      final normalizedKind = (kind == 'reel' || kind == 'reels') ? 'reel' : 'p';
      final cacheKey = 'instagram:$shortcode';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://www.instagram.com/$normalizedKind/$shortcode/',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 3. TikTok
  if (host == 'tiktok.com' || host.endsWith('.tiktok.com')) {
    final pathMatch = RegExp(
      r'^/(?:@[^/]+/(?:video|photo)|v)/(\d+)(?:\.html)?(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final qId = uri.queryParameters['item_id'];
    final tiktokId = pathMatch?.group(1) ??
        ((qId != null && RegExp(r'^\d+$').hasMatch(qId)) ? qId : null);
    if (tiktokId != null && tiktokId.isNotEmpty && rawHost != 'vt.tiktok.com' && rawHost != 'vm.tiktok.com') {
      final cacheKey = 'tiktok:$tiktokId';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://www.tiktok.com$cleanPath',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 4. X / Twitter
  if (host == 'x.com' ||
      host == 'twitter.com' ||
      host.endsWith('.twitter.com')) {
    final match = RegExp(
      r'/status(?:es)?/(\d+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final tweetId = match?.group(1);
    if (tweetId != null && tweetId.isNotEmpty) {
      final cacheKey = 'x:$tweetId';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://x.com/i/status/$tweetId',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 5. Facebook
  if (host == 'facebook.com' || host.endsWith('.facebook.com')) {
    final reelMatch = RegExp(
      r'^/(?:reel|videos)/(\d+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final userVideoMatch = RegExp(
      r'^/[^/]+/videos/(\d+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final watchV = uri.path.toLowerCase().startsWith('/watch')
        ? uri.queryParameters['v']
        : null;
    final fbId = reelMatch?.group(1) ??
        userVideoMatch?.group(1) ??
        ((watchV != null && RegExp(r'^\d+$').hasMatch(watchV)) ? watchV : null);
    if (fbId != null && fbId.isNotEmpty) {
      final cacheKey = 'facebook:$fbId';
      final cleanFbUrl = reelMatch != null
          ? 'https://www.facebook.com/reel/$fbId/'
          : 'https://www.facebook.com$cleanPath$querySuffix';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: cleanFbUrl,
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 6. Reddit
  if (host == 'reddit.com' || host.endsWith('.reddit.com') || host == 'redd.it') {
    String? redditId;
    if (host == 'redd.it') {
      final match = RegExp(r'^/([A-Za-z0-9]{5,12})/?$').firstMatch(uri.path);
      redditId = match?.group(1);
    } else {
      final match = RegExp(
        r'/comments/([A-Za-z0-9]+)(?:/|$)',
        caseSensitive: false,
      ).firstMatch(uri.path);
      redditId = match?.group(1);
    }
    if (redditId != null && redditId.isNotEmpty) {
      final cacheKey = 'reddit:${redditId.toLowerCase()}';
      final cleanReddit = host == 'redd.it'
          ? 'https://redd.it/$redditId'
          : 'https://www.reddit.com$cleanPath';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: cleanReddit,
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 7. Pinterest
  if (RegExp(r'^pinterest\.[a-z.]+$').hasMatch(host)) {
    final match = RegExp(
      r'^/pin/(?:[^/]+--)?(\d+)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(uri.path);
    final pinId = match?.group(1);
    if (pinId != null && pinId.isNotEmpty) {
      final cacheKey = 'pinterest:$pinId';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://www.pinterest.com/pin/$pinId/',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 8. Vimeo
  if (host == 'vimeo.com' || host == 'player.vimeo.com') {
    final match = RegExp(r'^(?:/video)?/(\d+)(?:/|$)').firstMatch(uri.path);
    final vimeoId = match?.group(1);
    if (vimeoId != null && vimeoId.isNotEmpty) {
      final cacheKey = 'vimeo:$vimeoId';
      return CanonicalRecipeUrl(
        rawUrl: trimmed,
        cleanSourceUrl: 'https://vimeo.com/$vimeoId',
        canonicalCacheKey: cacheKey,
        cacheHash: _sha256Hex(cacheKey),
        legacyHash: legacyHash,
      );
    }
  }

  // 9. Generic Web URL / Unresolved Shortlink
  final hasCustomPort = uri.hasPort &&
      !((scheme == 'http' && uri.port == 80) ||
          (scheme == 'https' && uri.port == 443));
  final portSuffix = hasCustomPort ? ':${uri.port}' : '';
  final cacheKey = 'https://$host$portSuffix$cleanPath$querySuffix';
  final cleanSource = '$scheme://$rawHost$portSuffix$cleanPath$querySuffix';

  return CanonicalRecipeUrl(
    rawUrl: trimmed,
    cleanSourceUrl: cleanSource,
    canonicalCacheKey: cacheKey,
    cacheHash: _sha256Hex(cacheKey),
    legacyHash: legacyHash,
  );
}
