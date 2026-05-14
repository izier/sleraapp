import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class WebRecipeExtraction {
  const WebRecipeExtraction({
    required this.sourceUrl,
    this.title,
    this.author,
    this.recipeJson,
    this.pageText,
    this.videoPlatform,
    this.videoId,
  });

  final String sourceUrl;
  final String? title;
  final String? author;
  final Map<String, dynamic>? recipeJson;
  final String? pageText;
  final String? videoPlatform; // youtube, tiktok, instagram
  final String? videoId;

  bool get hasRecipeEvidence {
    // Video platforms are always forwarded — the AI decides if content is there.
    if (videoPlatform != null) return true;

    final j = recipeJson;
    if (j != null) {
      final ingredients = j['recipeIngredient'];
      final instructions = j['recipeInstructions'];
      if (ingredients is List && ingredients.isNotEmpty) return true;
      if (instructions is List && instructions.isNotEmpty) return true;
    }

    final text = pageText;
    return text != null &&
        RegExp(
          r'\b(ingredient|ingredients|bahan|cara|method|instructions|steps)\b',
          caseSensitive: false,
        ).hasMatch(text);
  }

  /// Builds the evidence block that is passed verbatim to the AI prompt.
  /// Keeping this method here (not in the parser) means the parser never needs
  /// to know about HTML extraction details.
  String toPromptEvidence() {
    final buffer = StringBuffer()
      ..writeln('SOURCE URL: $sourceUrl')
      ..writeln('EXTRACTION RULE: Parse only facts present below.');

    if (videoPlatform != null) {
      buffer.writeln('VIDEO PLATFORM: $videoPlatform');
      if (videoId != null) buffer.writeln('VIDEO ID: $videoId');
    }

    if (title != null) buffer.writeln('PAGE TITLE: $title');
    if (author != null) buffer.writeln('SOURCE AUTHOR: $author');

    if (recipeJson != null) {
      buffer
        ..writeln('STRUCTURED RECIPE JSON-LD:')
        ..writeln(json.encode(recipeJson));
    }

    if (pageText != null) {
      buffer
        ..writeln('VISIBLE PAGE TEXT / CAPTION EXCERPT:')
        ..writeln(pageText);
    }

    return buffer.toString();
  }
}

class WebRecipeExtractor {
  WebRecipeExtractor(this._dio);

  final Dio _dio;

  // Maximum characters of visible page text forwarded to the AI.
  // 4 000 chars ≈ ~1 000 tokens — enough for any recipe description while
  // halving the token cost vs the previous 8 000-char limit.
  static const _maxPageTextLength = 4000;

  Future<WebRecipeExtraction?> extract(String url) async {
    String fetchUrl = url;
    if (kIsWeb) {
      // CORS proxy required for browser environments.
      fetchUrl = 'https://corsproxy.io/?${Uri.encodeComponent(url)}';
    }

    try {
      final platform = _detectPlatform(url);
      final videoId = platform == 'youtube' ? _extractYouTubeId(url) : null;

      final response = await _dio.get<String>(
        fetchUrl,
        options: Options(
          followRedirects: true,
          responseType: ResponseType.plain,
          headers: kIsWeb
              ? null
              : const {
            'accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
            'user-agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
                'AppleWebKit/537.36 (KHTML, like Gecko) '
                'Chrome/120.0.0.0 Safari/537.36',
          },
        ),
      );

      final html = response.data;
      if (html == null || html.trim().isEmpty) return null;

      final title = _firstNonEmpty([
        _metaContent(html, 'og:title'),
        _tagText(html, 'title'),
      ]);
      final author = _firstNonEmpty([
        _metaContent(html, 'article:author'),
        _metaNameContent(html, 'author'),
        _metaNameContent(html, 'parsely-author'),
      ]);
      final recipeJson = _extractRecipeJsonLd(html);
      final pageText = _visibleText(html);

      final extraction = WebRecipeExtraction(
        sourceUrl: url,
        title: title,
        author: author,
        recipeJson: recipeJson,
        pageText: pageText,
        videoPlatform: platform,
        videoId: videoId,
      );

      return extraction.hasRecipeEvidence ? extraction : null;
    } catch (e) {
      debugPrint('WebRecipeExtractor: fetch failed — $e');

      // Even if the fetch fails, provide platform context so the AI can
      // return a proper needsMoreContent response instead of an error.
      final platform = _detectPlatform(url);
      if (platform != null) {
        return WebRecipeExtraction(
          sourceUrl: url,
          videoPlatform: platform,
          videoId: platform == 'youtube' ? _extractYouTubeId(url) : null,
        );
      }
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Platform detection
  // ---------------------------------------------------------------------------

  String? _detectPlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('youtube.com') || lower.contains('youtu.be')) return 'youtube';
    if (lower.contains('tiktok.com')) return 'tiktok';
    if (lower.contains('instagram.com')) return 'instagram';
    return null;
  }

  String? _extractYouTubeId(String url) {
    final match = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    ).firstMatch(url);
    return match?.group(1);
  }

  // ---------------------------------------------------------------------------
  // HTML parsing
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? _extractRecipeJsonLd(String html) {
    final matches = RegExp(
      r'''<script[^>]+type=["']application/ld\+json["'][^>]*>(.*?)</script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final match in matches) {
      final raw = _decodeHtml(match.group(1) ?? '').trim();
      if (raw.isEmpty) continue;
      try {
        final decoded = json.decode(raw);
        final recipe = _findRecipeNode(decoded);
        if (recipe != null) return recipe;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Map<String, dynamic>? _findRecipeNode(dynamic value) {
    if (value is List) {
      for (final item in value) {
        final recipe = _findRecipeNode(item);
        if (recipe != null) return recipe;
      }
      return null;
    }
    if (value is Map) {
      final map = value.map((k, v) => MapEntry(k.toString(), v));
      if (_isRecipeType(map['@type'])) return map;
      final graph = map['@graph'];
      if (graph != null) return _findRecipeNode(graph);
    }
    return null;
  }

  bool _isRecipeType(dynamic type) {
    if (type is String) return type.toLowerCase() == 'recipe';
    if (type is List) return type.any((t) => t.toString().toLowerCase() == 'recipe');
    return false;
  }

  /// Strips scripts, styles, and HTML tags, then trims to [_maxPageTextLength].
  /// Trimming here (not in toPromptEvidence) keeps the object lightweight in memory.
  String? _visibleText(String html) {
    var text = html
        .replaceAll(RegExp(r'<script[\s\S]*?<\/script>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<style[\s\S]*?<\/style>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<noscript[\s\S]*?<\/noscript>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = _decodeHtml(text).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return null;
    return text.length > _maxPageTextLength
        ? text.substring(0, _maxPageTextLength)
        : text;
  }

  // ---------------------------------------------------------------------------
  // Meta / tag helpers
  // ---------------------------------------------------------------------------

  String? _tagText(String html, String tagName) {
    final match = RegExp(
      '<$tagName[^>]*>(.*?)</$tagName>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    return _cleanText(match?.group(1));
  }

  String? _metaContent(String html, String property) {
    final match = RegExp(
      '<meta[^>]+property=["\']${RegExp.escape(property)}["\'][^>]+content=["\']([^"\']+)["\'][^>]*>',
      caseSensitive: false,
    ).firstMatch(html);
    return _cleanText(match?.group(1));
  }

  String? _metaNameContent(String html, String name) {
    final match = RegExp(
      '<meta[^>]+name=["\']${RegExp.escape(name)}["\'][^>]+content=["\']([^"\']+)["\'][^>]*>',
      caseSensitive: false,
    ).firstMatch(html);
    return _cleanText(match?.group(1));
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  String? _cleanText(String? value) {
    if (value == null) return null;
    final text = _decodeHtml(value).replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.isEmpty ? null : text;
  }

  String _decodeHtml(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#x27;', "'")
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ');
}