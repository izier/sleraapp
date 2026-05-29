import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:flutter/foundation.dart';

class YouTubeVideoData {
  YouTubeVideoData({
    required this.title,
    required this.description,
    this.transcript = '',
  });
  final String title;
  final String description;
  final String transcript;

  String get combinedContent =>
      'Title: $title\n\nDescription: $description\n\nTranscript:\n$transcript';
}

class YouTubeService {
  final _yt = YoutubeExplode();

  Future<YouTubeVideoData> getVideoData(String urlOrId) async {
    final videoId = _extractId(urlOrId) ?? urlOrId;

    try {
      final video = await _yt.videos.get(videoId);
      String transcript = '';

      try {
        final manifest = await _yt.videos.closedCaptions.getManifest(video.id);
        if (manifest.tracks.isNotEmpty) {
          final track = manifest.tracks.firstWhere(
            (t) => t.language.code == 'en' || t.language.code == 'id',
            orElse: () => manifest.tracks.first,
          );
          final captions = await _yt.videos.closedCaptions.get(track);
          transcript = captions.captions
              .map((c) => '[${c.offset.inSeconds}s] ${c.text}')
              .join('\n');
        }
      } catch (_) {}

      return YouTubeVideoData(
        title: video.title,
        description: video.description,
        transcript: transcript,
      );
    } catch (e) {
      if (kDebugMode) {
        print('YouTubeService: Internal fetch failed for $videoId: $e');
      }
      // Return a basic object with just the title if possible, or empty
      // so the AI can use its internal knowledge.
      return YouTubeVideoData(
        title: 'YouTube Video ($videoId)',
        description:
            'Metadata extraction failed. Please use your internal knowledge for this video ID or URL.',
      );
    }
  }

  String? _extractId(String url) {
    final match = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?|shorts)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    ).firstMatch(url);
    return match?.group(1);
  }

  void dispose() {
    _yt.close();
  }
}
