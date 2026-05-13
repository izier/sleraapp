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
  });

  final String sourceUrl;
  final String? title;
  final String? author;
  final Map<String, dynamic>? recipeJson;
  final String? pageText;

  bool get hasRecipeEvidence {
    final json = recipeJson;
    if (json != null) {
      final ingredients = json['recipeIngredient'];
      final instructions = json['recipeInstructions'];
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

  String toPromptEvidence() {
    final buffer = StringBuffer()
      ..writeln('SOURCE URL: $sourceUrl')
      ..writeln('EXTRACTION RULE: Parse only facts present below.');

    if (title != null) buffer.writeln('PAGE TITLE: $title');
    if (author != null) buffer.writeln('SOURCE AUTHOR: $author');
    if (recipeJson != null) {
      buffer
        ..writeln('STRUCTURED RECIPE JSON-LD:')
        ..writeln(json.encode(recipeJson));
    }
    if (pageText != null) {
      buffer
        ..writeln('VISIBLE PAGE TEXT EXCERPT:')
        ..writeln(pageText);
    }

    return buffer.toString();
  }
}

class WebRecipeExtractor {
  WebRecipeExtractor(this._dio);

  final Dio _dio;

  Future<WebRecipeExtraction?> extract(String url) async {
    String finalUrl = url;

    // Use a more reliable CORS proxy for Web development.
    // direct fetch to most recipe sites is blocked by CORS in the browser.
    if (kIsWeb) {
      finalUrl = 'https://corsproxy.io/?${Uri.encodeComponent(url)}';
    }

    try {
      final response = await _dio.get<String>(
        finalUrl,
        options: Options(
          followRedirects: true,
          responseType: ResponseType.plain,
          // Browsers enforce CORS and forbid some headers in direct cross-origin calls.
          // When using a proxy, we want to keep it simple.
          headers: kIsWeb
              ? null
              : const {
                  'accept':
                      'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                  'user-agent':
                      'Mozilla/5.0 (compatible; BUMBURecipeBot/0.1; +https://bumbu.app)',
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
      );

      return extraction.hasRecipeEvidence ? extraction : null;
    } catch (e) {
      debugPrint('WebRecipeExtractor: Fetch failed via proxy - $e');
      // If proxy fails, we return null to allow the AI to try parsing the URL directly
      // based on its internal training data (common for popular sites).
      return null;
    }
  }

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
      final map = value.map((key, value) => MapEntry(key.toString(), value));
      if (_isRecipeType(map['@type'])) return map;

      final graph = map['@graph'];
      if (graph != null) {
        final recipe = _findRecipeNode(graph);
        if (recipe != null) return recipe;
      }
    }

    return null;
  }

  bool _isRecipeType(dynamic type) {
    if (type is String) return type.toLowerCase() == 'recipe';
    if (type is List) {
      return type.any((item) => item.toString().toLowerCase() == 'recipe');
    }
    return false;
  }

  String? _visibleText(String html) {
    var text = html
        .replaceAll(RegExp(r'<script[\s\S]*?<\/script>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<style[\s\S]*?<\/style>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<noscript[\s\S]*?<\/noscript>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = _decodeHtml(text)
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isEmpty) return null;
    return text.length > 8000 ? text.substring(0, 8000) : text;
  }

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

  String _decodeHtml(String value) {
    return value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#x27;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
  }
}
