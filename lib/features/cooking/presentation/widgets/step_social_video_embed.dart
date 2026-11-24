import 'package:material_ui/material_ui.dart';

import 'step_social_video_embed_stub.dart'
    if (dart.library.js_interop) 'step_social_video_embed_web.dart' as impl;

enum SocialVideoPlatform { tiktok, instagram }

@immutable
class SocialVideoRef {
  const SocialVideoRef({
    required this.platform,
    required this.id,
    required this.originalUrl,
    this.isInstagramReel = true,
  });

  final SocialVideoPlatform platform;
  final String id;
  final String originalUrl;
  final bool isInstagramReel;

  bool get supportsJsTimestampSeek => platform == SocialVideoPlatform.tiktok;
}

final RegExp _tikTokVideoIdRegex = RegExp(
  r'(?:tiktok\.com\/(?:@[^/?#\s]+\/video|v|embed\/v2)|tiktok\.com\/player\/v1)\/(\d{8,25})',
  caseSensitive: false,
);
final RegExp _instagramShortcodeRegex = RegExp(
  r'instagram\.com\/(?:(reel|reels|tv)|(p))\/([A-Za-z0-9_-]{5,30})',
  caseSensitive: false,
);

/// Extracts a canonical [SocialVideoRef] from TikTok or Instagram URLs when
/// an official embed ID/shortcode is present. Returns null for opaque shortlinks
/// or non-social URLs.
SocialVideoRef? extractSocialVideoRef(String? url) {
  final trimmed = url?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;

  final tikTokMatch = _tikTokVideoIdRegex.firstMatch(trimmed);
  final tikTokId = tikTokMatch?.group(1);
  if (tikTokId != null && tikTokId.isNotEmpty) {
    return SocialVideoRef(
      platform: SocialVideoPlatform.tiktok,
      id: tikTokId,
      originalUrl: trimmed,
    );
  }

  final igMatch = _instagramShortcodeRegex.firstMatch(trimmed);
  final igCode = igMatch?.group(3);
  if (igCode != null && igCode.isNotEmpty) {
    final isPostOnly = igMatch?.group(2)?.toLowerCase() == 'p';
    return SocialVideoRef(
      platform: SocialVideoPlatform.instagram,
      id: igCode,
      originalUrl: trimmed,
      isInstagramReel: !isPostOnly,
    );
  }

  return null;
}

/// Builds the official TikTok v1 embed player URL.
String buildTikTokPlayerEmbedUrl(String videoId, {bool autoplay = false}) {
  final query = <String, String>{
    'controls': '1',
    'rel': '0',
    'music_info': '0',
    'description': '0',
    if (autoplay) 'autoplay': '1',
  };
  return Uri.https('www.tiktok.com', '/player/v1/$videoId', query).toString();
}

/// Builds the official Instagram embed URL for Reels or posts.
String buildInstagramEmbedUrl(String shortcode, {bool isReel = true}) {
  final segment = isReel ? 'reel' : 'p';
  return Uri.https(
    'www.instagram.com',
    '/$segment/$shortcode/embed/captioned/',
  ).toString();
}

class StepSocialVideoEmbed extends StatelessWidget {
  const StepSocialVideoEmbed({
    super.key,
    required this.videoRef,
    this.startSeconds,
    this.endSeconds,
    this.autoplay = false,
    this.replayToken = 0,
    this.pauseToken = 0,
    this.enforceClipEnd = true,
    this.autoActivate = false,
    this.fullscreenMode = false,
    this.allowHorizontalDragGestures = true,
    this.showTimestampBadge = true,
    this.borderRadius,
    this.onActivated,
  });

  final SocialVideoRef videoRef;
  final int? startSeconds;
  final int? endSeconds;
  final bool autoplay;
  final int replayToken;
  final int pauseToken;
  final bool enforceClipEnd;
  final bool autoActivate;
  final bool fullscreenMode;
  final bool allowHorizontalDragGestures;
  final bool showTimestampBadge;
  final BorderRadius? borderRadius;
  final VoidCallback? onActivated;

  @override
  Widget build(BuildContext context) {
    return impl.StepSocialVideoEmbedImpl(
      videoRef: videoRef,
      startSeconds: startSeconds,
      endSeconds: endSeconds,
      autoplay: autoplay,
      replayToken: replayToken,
      pauseToken: pauseToken,
      enforceClipEnd: enforceClipEnd,
      autoActivate: autoActivate,
      fullscreenMode: fullscreenMode,
      allowHorizontalDragGestures: allowHorizontalDragGestures,
      showTimestampBadge: showTimestampBadge,
      borderRadius: borderRadius,
      onActivated: onActivated,
    );
  }
}
