import 'package:material_ui/material_ui.dart';

import 'step_youtube_embed_stub.dart'
    if (dart.library.js_interop) 'step_youtube_embed_web.dart' as impl;

final RegExp _youtubeIdRegex = RegExp(r'^[A-Za-z0-9_-]{6,20}$');
final RegExp _youtubeUrlIdRegex = RegExp(
  r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:[^#\s]*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,20})',
  caseSensitive: false,
);
final RegExp _youtubeShortsRegex = RegExp(
  r'youtube\.com\/shorts\/',
  caseSensitive: false,
);
final RegExp _portraitSocialVideoRegex = RegExp(
  r'(?:tiktok\.com|instagram\.com\/(?:reel|reels|share\/reel)|facebook\.com\/(?:reel|share\/r)|xiaohongshu\.com|xhslink\.com|lemon8-app\.com|snackvideo\.com|likee\.video)',
  caseSensitive: false,
);

/// Extracts a YouTube video ID from watch, share, shorts, live, or embed URLs.
String? extractYouTubeVideoId(String url) {
  final trimmed = url.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri != null) {
    final host = uri.host.toLowerCase();
    if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      if (seg != null && _youtubeIdRegex.hasMatch(seg)) {
        return seg;
      }
    }
    if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
      final vParam = uri.queryParameters['v'];
      if (vParam != null && _youtubeIdRegex.hasMatch(vParam)) {
        return vParam;
      }
    }
  }
  final match = _youtubeUrlIdRegex.firstMatch(trimmed);
  final id = match?.group(1);
  return (id == null || id.isEmpty) ? null : id;
}

/// Returns true when [url] targets a vertical YouTube Shorts format.
bool isPortraitYouTubeUrl(String url) {
  return _youtubeShortsRegex.hasMatch(url.trim());
}

/// Returns true when [url] targets a vertical short-form video platform or
/// format (YouTube Shorts, TikTok, Instagram Reels, Facebook Reels, Xiaohongshu, Lemon8).
bool isPortraitSocialVideoUrl(String url) {
  final trimmed = url.trim();
  if (isPortraitYouTubeUrl(trimmed)) return true;
  return _portraitSocialVideoRegex.hasMatch(trimmed);
}

/// Returns the canonical YouTube thumbnail URL when [url] references a YouTube
/// watch, share, embed, or Shorts video; otherwise returns null.
String? youtubeVideoThumbnailUrl(String? url) {
  final trimmed = url?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final id = extractYouTubeVideoId(trimmed);
  if (id == null) return null;
  return 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}

/// Builds a YouTube embed URL scoped to `[startSeconds, endSeconds]` (when
/// `enforceClipEnd` is true) with `enablejsapi=1` for seamless timestamp seeks.
String buildYouTubeClipEmbedUrl({
  required String videoId,
  int? startSeconds,
  int? endSeconds,
  bool autoplay = false,
  bool enforceClipEnd = true,
  String? origin,
}) {
  final trimmedOrigin = origin?.trim();
  final query = <String, String>{
    'playsinline': '1',
    'rel': '0',
    'fs': '1',
    'enablejsapi': '1',
    if (autoplay) 'autoplay': '1',
    if (startSeconds != null && startSeconds > 0)
      'start': startSeconds.toString(),
    if (enforceClipEnd &&
        endSeconds != null &&
        endSeconds > (startSeconds ?? 0))
      'end': endSeconds.toString(),
    if (trimmedOrigin != null && trimmedOrigin.isNotEmpty)
      'origin': trimmedOrigin,
  };
  return Uri.https('www.youtube.com', '/embed/$videoId', query).toString();
}

/// Builds a standard YouTube watch URL jumping to `startSeconds`.
String buildYouTubeClipWatchUrl({
  required String videoId,
  int? startSeconds,
}) {
  final query = <String, String>{
    'v': videoId,
    if (startSeconds != null && startSeconds > 0) 't': '${startSeconds}s',
  };
  return Uri.https('www.youtube.com', '/watch', query).toString();
}

/// Formats clip bounds as `MM:SS` or `MM:SS – MM:SS`.
String formatClipTimestampRange(int? startSeconds, int? endSeconds) {
  String fmt(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  final start = startSeconds ?? 0;
  if (endSeconds != null && endSeconds > start) {
    return '${fmt(start)} – ${fmt(endSeconds)}';
  }
  return fmt(start);
}

class StepYouTubeEmbed extends StatelessWidget {
  const StepYouTubeEmbed({
    super.key,
    required this.videoId,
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

  final String videoId;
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
    return impl.StepYouTubeEmbedImpl(
      videoId: videoId,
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
