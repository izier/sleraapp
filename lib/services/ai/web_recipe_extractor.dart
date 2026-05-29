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
    this.transcript,
    this.metaImages,
    this.pageImages,
  });

  final String sourceUrl;
  final String? title;
  final String? author;
  final Map<String, dynamic>? recipeJson;
  final String? pageText;
  final String? videoPlatform;
  final String? videoId;
  final String? transcript;
  final List<String>? metaImages;
  final List<Map<String, String>>? pageImages;

  bool get hasRecipeEvidence {
    if (videoPlatform != null) return true;

    final j = recipeJson;
    if (j != null) {
      final ingredients = j['recipeIngredient'];
      final instructions = j['recipeInstructions'];
      if (ingredients is List && ingredients.isNotEmpty) return true;
      if (instructions is List && instructions.isNotEmpty) return true;
    }

    final text = pageText;
    if (text == null) return false;

    // Strict evidence check: require at least one keyword from both groups
    // or multiple occurrences of recipe keywords.
    final hasIngredientKeyword = RegExp(
      r'\b(ingredient|ingredients|bahan|bahan-bahan|composition)\b',
      caseSensitive: false,
    ).hasMatch(text);

    final hasInstructionKeyword = RegExp(
      r'\b(cara|method|instructions|steps|langkah|directions|preparation|pembuatan|langkah-langkah)\b',
      caseSensitive: false,
    ).hasMatch(text);

    final hasRecipeKeyword = RegExp(
      r'\b(resep|recipe|serves|servings|prep\s*time|cook\s*time|total\s*time)\b',
      caseSensitive: false,
    ).hasMatch(text);

    return (hasIngredientKeyword && hasInstructionKeyword) ||
        (hasRecipeKeyword && (hasIngredientKeyword || hasInstructionKeyword));
  }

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

    if (pageText != null && recipeJson == null) {
      buffer
        ..writeln('VISIBLE PAGE TEXT / CAPTION EXCERPT:')
        ..writeln(pageText);
    }

    if (transcript != null && transcript!.trim().isNotEmpty) {
      buffer
        ..writeln('VIDEO TRANSCRIPT:')
        ..writeln(transcript);
    }

    if (metaImages != null && metaImages!.isNotEmpty) {
      buffer
        ..writeln('META/OG IMAGES:')
        ..writeln(json.encode(metaImages));
    }

    if (pageImages != null && pageImages!.isNotEmpty) {
      buffer
        ..writeln('PAGE IMAGES:')
        ..writeln(json.encode(pageImages));
    }

    return buffer.toString();
  }
}

class WebRecipeExtractor {
  WebRecipeExtractor(this._dio);

  final Dio _dio;

  // Increased to capture more recipe content from larger pages like AllRecipes, Epicurious
  static const _maxPageTextLength = 8000;

  Future<WebRecipeExtraction?> extract(String url) async {
    try {
      if (kDebugMode) {
        print('PARSER: Scraping URL — $url');
      }

      final isYouTube = url.contains('youtube.com') || url.contains('youtu.be');
      String? videoId;
      String? videoPlatform;

      if (isYouTube) {
        videoPlatform = 'youtube';
        try {
          const pat =
              r'(?:youtube\.com\/(?:watch\?v=|embed\/|v\/|shorts\/)|youtu\.be\/)([^?&#\s]+)';
          final match = RegExp(pat).firstMatch(url);
          if (match != null) {
            videoId = match.group(1);
          }
        } catch (_) {}
      }

      // ── YouTube fast-path via Invidious API (Web only) ──────────────────
      // On Android/iOS the device uses the user's real IP, so m.youtube.com
      // serves the full page directly — Invidious is unnecessary overhead.
      // On Web, every request goes through a shared proxy IP that YouTube
      // blocks with a GDPR consent page, so we need Invidious as a bypass.
      if (isYouTube && videoId != null && kIsWeb) {
        final invidiousResult = await _tryInvidiousApi(
          videoId,
          url,
          videoPlatform,
        );
        if (invidiousResult != null) return invidiousResult;
        if (kDebugMode) {
          print(
            'PARSER: All Invidious instances failed. '
            'Falling back to proxy HTML scraping…',
          );
        }
      }

      // ── Standard HTML scraping (non-YouTube, or Invidious fallback) ─────
      // For YouTube we still try the candidate chain so that the proxy-based
      // path is available as a last resort.
      final candidates = (isYouTube && videoId != null)
          ? [
              'https://m.youtube.com/watch?v=$videoId',
              'https://www.youtube.com/watch?v=$videoId',
            ]
          : <String>[url];

      String? html;
      String? youtubeTitle;
      String? youtubeDescription;

      for (final candidate in candidates) {
        var requestUrl = candidate;
        if (kIsWeb) {
          requestUrl =
              'https://corsproxy.io/?${Uri.encodeComponent(candidate)}';
        }

        try {
          final response = await _dio.get<String>(
            requestUrl,
            options: Options(
              followRedirects: true,
              responseType: ResponseType.plain,
              validateStatus: (status) => status != null && status < 500,
              headers: kIsWeb
                  ? null
                  : {
                      'Accept':
                          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                      'Accept-Language': 'en-US,en;q=0.5',
                      'Cache-Control': 'no-cache',
                    },
            ),
          );

          if (response.statusCode != 200) {
            if (kDebugMode) {
              print('PARSER: HTTP ${response.statusCode} for $candidate');
            }
            continue;
          }

          final body = response.data;
          if (body == null || body.trim().isEmpty) continue;

          if (isYouTube) {
            // Only accept pages that actually contain ytInitialPlayerResponse.
            // Consent / error pages lack it and must be skipped.
            final playerMatch = RegExp(
              r'ytInitialPlayerResponse\s*=\s*({.+?});',
              dotAll: true,
            ).firstMatch(body);

            if (playerMatch != null) {
              try {
                final playerJson = json.decode(playerMatch.group(1)!);
                final details =
                    (playerJson['videoDetails'] as Map?)
                        ?.cast<String, dynamic>() ??
                    {};
                youtubeTitle = details['title']?.toString();
                youtubeDescription = details['shortDescription']?.toString();
                if (kDebugMode) {
                  print(
                    'PARSER: ytInitialPlayerResponse found via $candidate — '
                    'descLen=${youtubeDescription?.length ?? 0}',
                  );
                }
                html = body;
                break;
              } catch (_) {}
            } else {
              if (kDebugMode) {
                print(
                  'PARSER: ytInitialPlayerResponse NOT found via $candidate '
                  '(consent/error page, textLen=${body.length}). '
                  'Trying next candidate…',
                );
              }
              continue;
            }
          } else {
            html = body;
            break;
          }
        } catch (_) {
          continue;
        }
      }

      if (html == null || html.trim().isEmpty) return null;

      // Extract all evidence layers from the HTML
      final jsonLd = _extractRecipeJsonLd(html);
      final metaImages = _extractMetaImages(html);
      final pageImages = _extractPageImages(html);
      final title = _firstNonEmpty([
        youtubeTitle,
        _metaContent(html, 'og:title'),
        _tagText(html, 'title'),
      ]);
      final author = _firstNonEmpty([
        _metaContent(html, 'article:author'),
        _metaNameContent(html, 'author'),
        _schemaAuthor(jsonLd),
      ]);
      final pageText = _firstNonEmpty([
        youtubeDescription,
        _extractRecipeRegionText(html),
        _visibleText(html),
        _metaNameContent(html, 'description'),
      ]);

      if (kDebugMode) {
        print(
          'PARSER: Scrape complete — jsonLd=${jsonLd != null}, '
          'ytDesc=${youtubeDescription != null}, '
          'textLen=${pageText?.length ?? 0}, '
          'metaImages=${metaImages.length}, '
          'pageImages=${pageImages.length}',
        );
        if (pageText != null && pageText.isNotEmpty) {
          final preview = pageText.length > 300
              ? '${pageText.substring(0, 300)}…'
              : pageText;
          print('PARSER: Page text preview: $preview');
        }
      }

      return WebRecipeExtraction(
        sourceUrl: url,
        title: title,
        author: author,
        recipeJson: jsonLd,
        pageText: pageText,
        videoPlatform: videoPlatform,
        videoId: videoId,
        metaImages: metaImages,
        pageImages: pageImages,
      );
    } catch (e) {
      debugPrint('WebRecipeExtractor: Pipeline extraction failed — $e');
      return null;
    }
  }

  /// Fetches YouTube video metadata (title, description, author) from a
  /// public Invidious instance's JSON API.
  ///
  /// Invidious is CORS-friendly and does not serve GDPR consent pages,
  /// making it the most reliable YouTube metadata source for web clients.
  /// Multiple instances are tried in sequence so a single outage doesn't
  /// break parsing.
  Future<WebRecipeExtraction?> _tryInvidiousApi(
    String videoId,
    String originalUrl,
    String? videoPlatform,
  ) async {
    // Public Invidious instances ordered by reliability.
    // See https://api.invidious.io for the full list of active instances.
    const instances = [
      'https://inv.tux.pizza',
      'https://invidious.projectsegfau.lt',
      'https://iv.ggtyler.dev',
      'https://yt.artemislena.eu',
      'https://invidious.nerdvpn.de',
    ];

    for (final instance in instances) {
      try {
        final directApiUrl =
            '$instance/api/v1/videos/$videoId'
            '?fields=title,description,author';

        // Invidious instances don't include Access-Control-Allow-Origin
        // headers, so Chrome blocks direct XHR calls from a web app.
        // corsproxy.io → Invidious is a server-to-server request (no CORS
        // restriction, no GDPR consent wall), and corsproxy.io injects the
        // required CORS headers so the browser accepts the response.
        final apiUrl = kIsWeb
            ? 'https://corsproxy.io/?${Uri.encodeComponent(directApiUrl)}'
            : directApiUrl;

        if (kDebugMode) {
          print('PARSER: Trying Invidious API → $instance');
        }

        final response = await _dio.get<String>(
          apiUrl,
          options: Options(
            responseType: ResponseType.plain,
            // Short per-instance timeouts so a dead instance doesn't stall
            // the entire fallback chain. 8 s connect + 12 s receive.
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 12),
          ),
        );

        final body = response.data;
        if (body == null || body.trim().isEmpty) continue;

        final data = json.decode(body) as Map<String, dynamic>;
        final title = data['title']?.toString();
        final description = data['description']?.toString();
        final author = data['author']?.toString();

        if (kDebugMode) {
          print(
            'PARSER: Invidious success via $instance — '
            'title="$title", descLen=${description?.length ?? 0}',
          );
        }

        // A non-empty description is the minimum bar for a useful extraction.
        if (description != null && description.isNotEmpty) {
          return WebRecipeExtraction(
            sourceUrl: originalUrl,
            title: title,
            author: author,
            recipeJson: null,
            pageText: description,
            videoPlatform: videoPlatform,
            videoId: videoId,
            metaImages: const [],
            pageImages: const [],
          );
        }
      } catch (e) {
        if (kDebugMode) {
          print('PARSER: Invidious instance $instance failed — $e');
        }
        continue;
      }
    }

    return null; // All instances exhausted
  }

  // ─── JSON-LD ─────────────────────────────────────────────────────────────

  Map<String, dynamic>? _extractRecipeJsonLd(String html) {
    final matches = RegExp(
      r'''<script[^>]+type=["']application/ld\+json["'][^>]*>(.*?)<\/script>''',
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
    if (type is String) {
      final t = type.toLowerCase();
      return t == 'recipe' ||
          t == 'http://schema.org/recipe' ||
          t == 'https://schema.org/recipe';
    }
    if (type is List) {
      return type.any((t) => _isRecipeType(t));
    }
    return false;
  }

  // ─── Author from JSON-LD ─────────────────────────────────────────────────

  String? _schemaAuthor(Map<String, dynamic>? jsonLd) {
    if (jsonLd == null) return null;
    final author = jsonLd['author'];
    if (author is String) {
      return author.trim().isNotEmpty ? author.trim() : null;
    }
    if (author is Map) {
      final name = author['name']?.toString().trim();
      return (name != null && name.isNotEmpty) ? name : null;
    }
    if (author is List && author.isNotEmpty) {
      final first = author.first;
      if (first is String) return first.trim().isNotEmpty ? first.trim() : null;
      if (first is Map) {
        final name = first['name']?.toString().trim();
        return (name != null && name.isNotEmpty) ? name : null;
      }
    }
    return null;
  }

  // ─── Recipe-Region Text Extraction ───────────────────────────────────────
  // Attempts to isolate the recipe body region on sites like AllRecipes,
  // Food.com, Epicurious, etc. by looking for known semantic containers
  // before falling back to generic visible-text extraction.

  String? _extractRecipeRegionText(String html) {
    // Look for schema.org itemtype="Recipe" or common recipe CSS class/id names
    // These patterns use simple character classes to avoid Dart raw-string escape issues.
    final itemtypePattern = RegExp(
      '<[^>]+itemtype=[^>]*schema.org/Recipe[^>]*>',
      caseSensitive: false,
    );
    final classIdKeywords = [
      'wprm-recipe',
      'tasty-recipe',
      'mv-recipe',
      'recipe-card',
      'recipe-body',
      'recipe-content',
      'recipe-container',
      'recipe-detail',
      'recipe-show',
      'recipe-main',
      'recipe_image',
      'ingredients',
      'steps',
      'recipe__ingredients',
      'recipe__directions',
      'recipe-instructions',
      'ingredients-section',
      'ingredients-list',
      'directions-section',
    ];

    // Try schema.org itemtype first
    final itemtypeMatch = itemtypePattern.firstMatch(html);
    if (itemtypeMatch != null) {
      final start = itemtypeMatch.start;
      // Take up to 20000 chars after the opening tag as the recipe region
      final end = (start + 20000).clamp(0, html.length);
      final region = html.substring(start, end);
      if (region.length > 200) {
        final text = _stripTagsToText(region);
        if (text.length > 100) {
          return text.length > _maxPageTextLength
              ? text.substring(0, _maxPageTextLength)
              : text;
        }
      }
    }

    // Try class/id keyword matching
    for (final keyword in classIdKeywords) {
      final idx = html.indexOf(keyword);
      if (idx == -1) continue;
      // Find the start of the enclosing tag (search backwards for '<')
      final tagStart = html.lastIndexOf('<', idx);
      if (tagStart == -1) continue;
      // Take up to 20000 chars from the tag start
      final end = (tagStart + 20000).clamp(0, html.length);
      final region = html.substring(tagStart, end);
      if (region.length > 200) {
        final text = _stripTagsToText(region);
        if (text.length > 100) {
          return text.length > _maxPageTextLength
              ? text.substring(0, _maxPageTextLength)
              : text;
        }
      }
    }

    return null;
  }

  // ─── Generic Visible Text ─────────────────────────────────────────────────

  String? _visibleText(String html) {
    final text = _stripTagsToText(html);
    if (text.isEmpty) return null;
    return text.length > _maxPageTextLength
        ? text.substring(0, _maxPageTextLength)
        : text;
  }

  String _stripTagsToText(String html) {
    var text = html
        .replaceAll(
          RegExp(r'<script[\s\S]*?<\/script>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<style[\s\S]*?<\/style>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<noscript[\s\S]*?<\/noscript>', caseSensitive: false),
          ' ',
        )
        // Turn block-level elements into newlines for readability
        .replaceAll(
          RegExp(
            r'<(?:br|\/p|\/div|\/li|\/h[1-6]|\/tr|\/td)[^>]*>',
            caseSensitive: false,
          ),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = _decodeHtml(text)
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return text;
  }

  // ─── HTML Helpers ─────────────────────────────────────────────────────────

  String? _tagText(String html, String tagName) {
    final match = RegExp(
      '<$tagName[^>]*>(.*?)</$tagName>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    return _cleanText(match?.group(1));
  }

  String? _metaContent(String html, String property) {
    // Handle both attribute orders: property="…" content="…" and content="…" property="…"
    final patterns = [
      RegExp(
        '<meta[^>]+property=["\']${RegExp.escape(property)}["\'][^>]+content=["\']([^"\']+)["\'][^>]*>',
        caseSensitive: false,
      ),
      RegExp(
        '<meta[^>]+content=["\']([^"\']+)["\'][^>]+property=["\']${RegExp.escape(property)}["\'][^>]*>',
        caseSensitive: false,
      ),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(html);
      if (m != null) return _cleanText(m.group(1));
    }
    return null;
  }

  String? _metaNameContent(String html, String name) {
    final patterns = [
      RegExp(
        '<meta[^>]+name=["\']${RegExp.escape(name)}["\'][^>]+content=["\']([^"\']+)["\'][^>]*>',
        caseSensitive: false,
      ),
      RegExp(
        '<meta[^>]+content=["\']([^"\']+)["\'][^>]+name=["\']${RegExp.escape(name)}["\'][^>]*>',
        caseSensitive: false,
      ),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(html);
      if (m != null) return _cleanText(m.group(1));
    }
    return null;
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
    if (value.isEmpty) return value;
    return value
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#x27;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&apos;', "'")
        .replaceAll('&rsquo;', "'")
        .replaceAll('&lsquo;', "'")
        .replaceAll('&rdquo;', '"')
        .replaceAll('&ldquo;', '"')
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–')
        .replaceAll('&frac12;', '1/2')
        .replaceAll('&frac14;', '1/4')
        .replaceAll('&frac34;', '3/4')
        .replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
          final code = int.parse(match.group(1)!);
          return String.fromCharCode(code);
        })
        .replaceAllMapped(RegExp(r'&#x([a-fA-F0-9]+);'), (match) {
          final code = int.parse(match.group(1)!, radix: 16);
          return String.fromCharCode(code);
        });
  }

  // ─── Image Extraction ─────────────────────────────────────────────────────

  List<String> _extractMetaImages(String html) {
    final images = <String>[];

    final patterns = [
      RegExp(
        r"""<meta[^>]+(?:property|name)=["'](?:og:image|twitter:image)["'][^>]+content=["']([^"']+)["']""",
        caseSensitive: false,
      ),
      RegExp(
        r"""<meta[^>]+content=["']([^"']+)["'][^>]+(?:property|name)=["'](?:og:image|twitter:image)["']""",
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(html)) {
        final val = match.group(1);
        if (val != null && val.startsWith('http') && !images.contains(val)) {
          images.add(val);
        }
      }
    }
    return images;
  }

  List<Map<String, String>> _extractPageImages(String html) {
    final images = <Map<String, String>>[];
    final matches = RegExp(
      r"""<img[^>]+src=["']([^"']+)["']""",
      caseSensitive: false,
    ).allMatches(html);
    for (final match in matches) {
      final src = match.group(1);
      if (src != null && src.startsWith('http')) {
        var alt = '';
        final imgTag = match.group(0) ?? '';
        final altMatch = RegExp(
          r"""alt=["']([^"']*)["']""",
          caseSensitive: false,
        ).firstMatch(imgTag);
        if (altMatch != null) {
          alt = altMatch.group(1) ?? '';
        }
        images.add({'src': src, 'alt': alt});
      }
    }
    return images.take(30).toList();
  }
}
