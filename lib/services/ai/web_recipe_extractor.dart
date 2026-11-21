import 'dart:convert';

import 'package:slera/core/utils/logger.dart';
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
    this.videoUrl,
    this.additionalVideoUrls,
    this.embeddedYouTubeUrl,
    this.outboundUrl,
    this.transcript,
    this.metaImages,
    this.carouselImages,
    this.pageImages,
  });

  final String sourceUrl;
  final String? title;
  final String? author;
  final Map<String, dynamic>? recipeJson;
  final String? pageText;
  final String? videoPlatform;
  final String? videoId;
  final String? videoUrl;
  final List<String>? additionalVideoUrls;
  final String? embeddedYouTubeUrl;
  final String? outboundUrl;
  final String? transcript;
  final List<String>? metaImages;
  final List<String>? carouselImages;
  final List<Map<String, String>>? pageImages;

  bool get hasMultimodalMedia =>
      (videoUrl != null && videoUrl!.trim().isNotEmpty) ||
      (additionalVideoUrls != null && additionalVideoUrls!.isNotEmpty) ||
      (carouselImages != null && carouselImages!.isNotEmpty) ||
      (embeddedYouTubeUrl != null && embeddedYouTubeUrl!.trim().isNotEmpty);

  bool get hasRecipeEvidence {
    final j = recipeJson;
    if (j != null) {
      final ingredients =
          _listValue(j, 'recipeIngredient') ?? _listValue(j, 'ingredients');
      final instructions =
          _listValue(j, 'recipeInstructions') ??
          _listValue(j, 'instructions') ??
          _listValue(j, 'directions') ??
          _listValue(j, 'steps');
      if (ingredients != null &&
          ingredients.isNotEmpty &&
          instructions != null &&
          instructions.isNotEmpty) {
        return true;
      }
    }

    final evidenceText = [
      pageText,
      transcript,
    ].whereType<String>().where((text) => text.trim().isNotEmpty).join('\n');
    if (evidenceText.isEmpty) return false;

    final hasIngredientKeyword = RegExp(
      r'\b(ingredient|ingredients|bahan|bahan-bahan|komposisi|composition)\b',
      caseSensitive: false,
    ).hasMatch(evidenceText);

    final hasInstructionKeyword = RegExp(
      r'\b(cara|method|instructions|steps|langkah|directions|preparation|pembuatan|langkah-langkah|how to make)\b',
      caseSensitive: false,
    ).hasMatch(evidenceText);

    final hasRecipeKeyword = RegExp(
      r'\b(resep|recipe|serves|servings|yield|prep\s*time|cook\s*time|total\s*time)\b',
      caseSensitive: false,
    ).hasMatch(evidenceText);

    final hasMeasurementPattern = RegExp(
      r'\b\d+(?:[.,/]\d+)?\s*(?:g|gr|gram|kg|ml|l|liter|oz|lb|tbsp|tsp|tablespoons?|teaspoons?|cups?|cloves?|sdm|sdt|siung|buah|butir|bungkus|lembar|batang|potong)\b',
      caseSensitive: false,
    ).hasMatch(evidenceText);

    final hasCookingActionVerb = RegExp(
      r'\b(fry|bake|boil|simmer|saute|whisk|chop|slice|mince|preheat|marinate|blend|stir|roast|grill|steam|goreng|rebus|tumis|campur|masak|panggang|kukus|aduk|haluskan|potong|iris|marinasi)\b',
      caseSensitive: false,
    ).hasMatch(evidenceText);

    return (hasIngredientKeyword && hasInstructionKeyword) ||
        (hasRecipeKeyword && (hasIngredientKeyword || hasInstructionKeyword)) ||
        (hasMeasurementPattern && hasCookingActionVerb);
  }

  String toPromptEvidence() {
    final buffer = StringBuffer()
      ..writeln('SOURCE URL: $sourceUrl')
      ..writeln('EXTRACTION RULE: Parse only facts present below.');

    if (videoPlatform != null) {
      buffer.writeln('VIDEO PLATFORM: $videoPlatform');
      if (videoId != null) buffer.writeln('VIDEO ID: $videoId');
    }
    if (videoUrl != null && videoUrl!.trim().isNotEmpty) {
      buffer.writeln('DIRECT VIDEO URL: ${videoUrl!.trim()}');
    }
    if (additionalVideoUrls != null && additionalVideoUrls!.isNotEmpty) {
      for (final alt in additionalVideoUrls!) {
        final trimmed = alt.trim();
        if (trimmed.isNotEmpty && trimmed != videoUrl?.trim()) {
          buffer.writeln('ALTERNATE VIDEO URL: $trimmed');
        }
      }
    }
    if (embeddedYouTubeUrl != null && embeddedYouTubeUrl!.trim().isNotEmpty) {
      buffer.writeln('EMBEDDED VIDEO URL: ${embeddedYouTubeUrl!.trim()}');
    }

    if (title != null) buffer.writeln('PAGE TITLE: $title');
    if (author != null) buffer.writeln('SOURCE AUTHOR: $author');

    if (recipeJson != null) {
      buffer
        ..writeln('STRUCTURED RECIPE DATA:')
        ..writeln(json.encode(recipeJson));
    }

    if (pageText != null && pageText!.trim().isNotEmpty) {
      buffer
        ..writeln('VISIBLE PAGE TEXT / RECIPE EXCERPT:')
        ..writeln(pageText);
    }

    if (transcript != null && transcript!.trim().isNotEmpty) {
      buffer
        ..writeln('VIDEO TRANSCRIPT:')
        ..writeln(transcript);
    }

    if (carouselImages != null && carouselImages!.isNotEmpty) {
      buffer
        ..writeln('CAROUSEL IMAGES:')
        ..writeln(json.encode(carouselImages));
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

  static List<dynamic>? _listValue(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is List ? value : null;
  }
}

class WebRecipeExtractor {
  WebRecipeExtractor(this._dio);

  final Dio _dio;

  static const _maxPageTextLength = 12000;
  static const _maxRegionLength = 36000;

  Future<WebRecipeExtraction?> extract(String url) async {
    try {
      final sourceUri = Uri.tryParse(url);
      if (sourceUri == null || !sourceUri.hasScheme) return null;

      Logger.log('PARSER: Scraping URL - $url');

      if (isDirectVideoUrl(url)) {
        return WebRecipeExtraction(
          sourceUrl: url,
          videoPlatform: 'direct',
          videoUrl: url,
        );
      }

      if (isVideoPlatformUrl(url)) {
        final videoPlatform = videoPlatformForUrl(url);
        final videoId = _videoIdFromUrl(url);

        if (videoPlatform == 'youtube' && videoId != null) {
          final ytData = await _extractYouTubeData(url, videoId);
          if (ytData != null) {
            return ytData;
          }
        } else if (videoPlatform == 'tiktok') {
          final ttData = await _extractTikTokData(url, videoId);
          if (ttData != null) {
            return ttData;
          }
        } else if (videoPlatform == 'instagram') {
          final igData = await _extractInstagramData(url, videoId);
          if (igData != null) {
            return igData;
          }
        } else if (videoPlatform == 'x') {
          final xData = await _extractTwitterData(url, videoId);
          if (xData != null) {
            return xData;
          }
        } else if (videoPlatform == 'reddit') {
          final redditData = await _extractRedditData(url, videoId);
          if (redditData != null) {
            return redditData;
          }
        } else if (videoPlatform == 'facebook') {
          final fbData = await _extractFacebookData(url, videoId);
          if (fbData != null) {
            return fbData;
          }
        } else if (videoPlatform != null) {
          final genericData = await _extractGenericVideoPlatformData(
            url,
            videoPlatform,
            videoId,
          );
          if (genericData != null) {
            return genericData;
          }
        }

        return WebRecipeExtraction(
          sourceUrl: url,
          videoPlatform: videoPlatform,
          videoId: videoId,
        );
      }

      final List<String> candidateUrls;
      if (kIsWeb) {
        final encoded = Uri.encodeComponent(url);
        candidateUrls = [
          'https://corsproxy.io/?$encoded',
          'https://api.codetabs.com/v1/proxy?quest=$encoded',
          'https://api.allorigins.win/raw?url=$encoded',
        ];
      } else {
        candidateUrls = [url];
      }

      String? html;
      for (final requestUrl in candidateUrls) {
        try {
          final response = await _dio.get<String>(
            requestUrl,
            options: Options(
              followRedirects: true,
              responseType: ResponseType.plain,
              receiveTimeout: kIsWeb ? const Duration(seconds: 10) : null,
              validateStatus: (status) => status != null && status < 500,
              headers: kIsWeb
                  ? null
                  : {
                      'User-Agent':
                          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                      'Accept':
                          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                      'Accept-Language': 'en-US,en;q=0.8,id;q=0.7',
                      'Cache-Control': 'no-cache',
                    },
            ),
          );

          if (response.statusCode == 200 &&
              response.data != null &&
              response.data!.trim().isNotEmpty) {
            html = response.data;
            break;
          } else {
            Logger.log(
              'PARSER: HTTP ${response.statusCode} from $requestUrl for $url',
            );
          }
        } catch (candidateError) {
          Logger.log(
            'PARSER: Proxy attempt failed for $requestUrl: $candidateError',
          );
        }
      }

      if (html == null || html.trim().isEmpty) {
        if (kIsWeb) {
          final jinaText = await _fetchJinaReaderText(url);
          if (jinaText != null) {
            return WebRecipeExtraction(
              sourceUrl: url,
              title: _extractJinaTitle(jinaText),
              pageText: jinaText.length > _maxPageTextLength
                  ? jinaText.substring(0, _maxPageTextLength)
                  : jinaText,
            );
          }
        }
        return null;
      }
      final extracted = extractFromHtml(url, html);
      if (kIsWeb && (extracted == null || !extracted.hasRecipeEvidence)) {
        final jinaText = await _fetchJinaReaderText(url);
        if (jinaText != null) {
          return _mergeExtractions(
            extracted,
            WebRecipeExtraction(
              sourceUrl: url,
              title: _extractJinaTitle(jinaText),
              pageText: jinaText.length > _maxPageTextLength
                  ? jinaText.substring(0, _maxPageTextLength)
                  : jinaText,
            ),
          );
        }
      }
      return extracted;
    } catch (e, st) {
      Logger.error('WebRecipeExtractor: extraction failed', e, st);
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? extractFromHtml(String sourceUrl, String html) {
    if (html.trim().isEmpty) return null;

    final baseUri = Uri.tryParse(sourceUrl);
    final title = _firstNonEmpty([
      _metaContent(html, 'og:title'),
      _metaNameContent(html, 'twitter:title'),
      _tagText(html, 'title'),
    ]);
    final recipeJson = _extractStructuredRecipeData(html, title: title);
    final author = _firstNonEmpty([
      _metaContent(html, 'article:author'),
      _metaNameContent(html, 'author'),
      _schemaAuthor(recipeJson),
      _firstOrNull(_extractItemPropValues(html, const ['author'])),
    ]);
    final pageText = _firstNonEmpty([
      _extractRecipeRegionText(html),
      _visibleText(html),
      _metaNameContent(html, 'description'),
      _metaContent(html, 'og:description'),
    ]);
    final metaImages = _extractMetaImages(html, baseUri);
    final pageImages = _extractPageImages(html, baseUri);
    final videoUrl = _extractVideoUrlFromHtml(html, baseUri);
    final embeddedYouTubeUrl = _extractEmbeddedYouTubeFromHtml(html, baseUri);

    Logger.log(
      'PARSER: Scrape complete - structured=${recipeJson != null}, '
      'textLen=${pageText?.length ?? 0}, '
      'metaImages=${metaImages.length}, pageImages=${pageImages.length}',
    );

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      recipeJson: recipeJson,
      pageText: pageText,
      videoUrl: videoUrl,
      embeddedYouTubeUrl: embeddedYouTubeUrl,
      metaImages: metaImages,
      pageImages: pageImages,
    );
  }

  Map<String, dynamic>? _extractStructuredRecipeData(
    String html, {
    String? title,
  }) {
    return _extractRecipeJsonLd(html) ??
        _extractApplicationJsonRecipe(html) ??
        _extractMicrodataRecipe(html, title: title) ??
        _extractHeadingRecipe(html, title: title);
  }

  Map<String, dynamic>? _extractRecipeJsonLd(String html) {
    final matches = RegExp(
      r'''<script[^>]+type=["']application/ld\+json["'][^>]*>(.*?)<\/script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final match in matches) {
      final raw = _cleanJsonScript(match.group(1) ?? '');
      final decoded = _tryDecodeJson(raw);
      final recipe = _findRecipeNode(decoded);
      if (recipe != null) return _normaliseRecipeNode(recipe);
    }
    return null;
  }

  Map<String, dynamic>? _extractApplicationJsonRecipe(String html) {
    final scripts = RegExp(
      r'''<script[^>]*(?:type=["']application\/json["']|id=["']__(?:NEXT|NUXT)_DATA__["'])[^>]*>(.*?)<\/script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final match in scripts) {
      final raw = _cleanJsonScript(match.group(1) ?? '');
      final decoded = _tryDecodeJson(raw);
      final recipe = _findRecipeNode(decoded) ?? _findRecipeLikeMap(decoded);
      if (recipe != null) return _normaliseRecipeNode(recipe);
    }

    final inlineScripts = RegExp(
      r'''<script[^>]*>(.*?)<\/script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final match in inlineScripts) {
      final raw = _decodeHtml(match.group(1) ?? '');
      if (!RegExp(
        r'recipeIngredient|recipeInstructions|ingredients|directions|instructions',
        caseSensitive: false,
      ).hasMatch(raw)) {
        continue;
      }

      final objectStart = raw.indexOf('{');
      if (objectStart == -1) continue;
      final jsonText = _balancedJsonObject(raw, objectStart);
      if (jsonText == null) continue;
      final decoded = _tryDecodeJson(jsonText);
      final recipe = _findRecipeNode(decoded) ?? _findRecipeLikeMap(decoded);
      if (recipe != null) return _normaliseRecipeNode(recipe);
    }

    return null;
  }

  Map<String, dynamic>? _extractMicrodataRecipe(String html, {String? title}) {
    final ingredients = _extractItemPropValues(html, const [
      'recipeIngredient',
      'ingredients',
    ]);
    final instructions = _extractItemPropValues(html, const [
      'recipeInstructions',
      'instructions',
      'directions',
    ]);

    if (ingredients.isEmpty || instructions.isEmpty) return null;

    final name = _firstOrNull(_extractItemPropValues(html, const ['name']));
    final recipeYield = _firstOrNull(
      _extractItemPropValues(html, const ['recipeYield', 'yield']),
    );
    final imageValues = _extractItemPropValues(html, const ['image']);
    final image = _firstOrNull(imageValues);

    return {
      '@type': 'Recipe',
      if ((name ?? title)?.trim().isNotEmpty == true) 'name': name ?? title,
      'recipeIngredient': ingredients,
      'recipeInstructions': instructions,
      ...recipeYield == null ? const {} : {'recipeYield': recipeYield},
      ...image == null ? const {} : {'image': image},
    };
  }

  Map<String, dynamic>? _extractHeadingRecipe(String html, {String? title}) {
    final text = _stripTagsToText(html);
    final sections = _extractRecipeSections(text);
    final ingredients = sections.ingredients;
    final instructions = sections.instructions;
    if (ingredients.isEmpty || instructions.isEmpty) return null;

    return {
      '@type': 'Recipe',
      ...title == null ? const {} : {'name': title},
      'recipeIngredient': ingredients,
      'recipeInstructions': instructions,
    };
  }

  Map<String, dynamic>? _findRecipeNode(dynamic value, [int depth = 0]) {
    if (depth > 30) return null;
    if (value is List) {
      for (final item in value) {
        final recipe = _findRecipeNode(item, depth + 1);
        if (recipe != null) return recipe;
      }
      return null;
    }
    if (value is Map) {
      final map = value.map((k, v) => MapEntry(k.toString(), v));
      if (_isRecipeType(map['@type'])) return map;
      final graph = map['@graph'];
      if (graph != null) {
        final recipe = _findRecipeNode(graph, depth + 1);
        if (recipe != null) return recipe;
      }
      for (final entry in map.entries) {
        final recipe = _findRecipeNode(entry.value, depth + 1);
        if (recipe != null) return recipe;
      }
    }
    return null;
  }

  Map<String, dynamic>? _findRecipeLikeMap(dynamic value, [int depth = 0]) {
    if (depth > 30) return null;
    if (value is List) {
      for (final item in value) {
        final recipe = _findRecipeLikeMap(item, depth + 1);
        if (recipe != null) return recipe;
      }
      return null;
    }
    if (value is Map) {
      final map = value.map((k, v) => MapEntry(k.toString(), v));
      final hasIngredients =
          map['recipeIngredient'] is List || map['ingredients'] is List;
      final hasInstructions =
          map['recipeInstructions'] is List ||
          map['instructions'] is List ||
          map['directions'] is List ||
          map['steps'] is List;
      if (hasIngredients && hasInstructions) return map;
      for (final entry in map.entries) {
        final recipe = _findRecipeLikeMap(entry.value, depth + 1);
        if (recipe != null) return recipe;
      }
    }
    return null;
  }

  Map<String, dynamic> _normaliseRecipeNode(Map<String, dynamic> raw) {
    final ingredients = _stringListFrom(
      raw['recipeIngredient'] ?? raw['ingredients'],
    );
    final instructions = _instructionListFrom(
      raw['recipeInstructions'] ??
          raw['instructions'] ??
          raw['directions'] ??
          raw['steps'],
    );
    final name = _firstNonEmpty([
      raw['name']?.toString(),
      raw['headline']?.toString(),
      raw['title']?.toString(),
    ]);

    return {
      ...raw,
      '@type': raw['@type'] ?? 'Recipe',
      ...name == null ? const {} : {'name': name},
      if (ingredients.isNotEmpty) 'recipeIngredient': ingredients,
      if (instructions.isNotEmpty) 'recipeInstructions': instructions,
      if (raw['recipeYield'] == null && raw['yield'] != null)
        'recipeYield': raw['yield'],
    };
  }

  bool _isRecipeType(dynamic type) {
    if (type is String) {
      final t = type.toLowerCase();
      return t == 'recipe' ||
          t == 'http://schema.org/recipe' ||
          t == 'https://schema.org/recipe';
    }
    if (type is List) return type.any(_isRecipeType);
    return false;
  }

  String? _schemaAuthor(Map<String, dynamic>? jsonLd) {
    if (jsonLd == null) return null;
    final author = jsonLd['author'];
    if (author is String) {
      return author.trim().isNotEmpty ? author.trim() : null;
    }
    if (author is Map) {
      final name = author['name']?.toString().trim();
      return name?.isNotEmpty == true ? name : null;
    }
    if (author is List) {
      for (final item in author) {
        if (item is String && item.trim().isNotEmpty) return item.trim();
        if (item is Map) {
          final name = item['name']?.toString().trim();
          if (name?.isNotEmpty == true) return name;
        }
      }
    }
    return null;
  }

  String? _extractRecipeRegionText(String html) {
    final candidates = <String>[];
    final keywords = [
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
      'recipe__ingredients',
      'recipe__directions',
      'recipe-instructions',
      'ingredients-section',
      'ingredients-list',
      'directions-section',
      'method-section',
      'structured-ingredients',
      'mntl-recipe',
      'allrecipes',
    ];

    final itemtypeMatch = RegExp(
      '<[^>]+itemtype=[^>]*schema.org/Recipe[^>]*>',
      caseSensitive: false,
    ).firstMatch(html);
    if (itemtypeMatch != null) {
      candidates.add(_regionFrom(html, itemtypeMatch.start));
    }

    for (final keyword in keywords) {
      final idx = html.toLowerCase().indexOf(keyword.toLowerCase());
      if (idx == -1) continue;
      final tagStart = html.lastIndexOf('<', idx);
      candidates.add(_regionFrom(html, tagStart == -1 ? idx : tagStart));
    }

    final visible = _stripTagsToText(html);
    final sections = _extractRecipeSections(visible);
    if (sections.ingredients.isNotEmpty || sections.instructions.isNotEmpty) {
      candidates.add(
        [
          if (sections.ingredients.isNotEmpty) 'Ingredients:',
          ...sections.ingredients,
          if (sections.instructions.isNotEmpty) 'Instructions:',
          ...sections.instructions,
        ].join('\n'),
      );
    }

    final useful =
        candidates.map(_stripTagsToText).where(_looksLikeRecipeText).toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    if (useful.isEmpty) return null;

    final best = useful.first;
    return best.length > _maxPageTextLength
        ? best.substring(0, _maxPageTextLength)
        : best;
  }

  String _regionFrom(String html, int start) {
    final safeStart = start.clamp(0, html.length);
    final end = (safeStart + _maxRegionLength).clamp(0, html.length);
    return html.substring(safeStart, end);
  }

  ({List<String> ingredients, List<String> instructions})
  _extractRecipeSections(String text) {
    final lines = text
        .split('\n')
        .map(_cleanSectionLine)
        .where((line) => line.isNotEmpty)
        .toList();

    final ingredientStart = _sectionStart(lines, _ingredientHeading);
    final instructionStart = _sectionStart(lines, _instructionHeading);

    final ingredients = ingredientStart == -1
        ? <String>[]
        : _collectSectionLines(lines, ingredientStart + 1);
    final instructions = instructionStart == -1
        ? <String>[]
        : _collectSectionLines(lines, instructionStart + 1);

    return (
      ingredients: ingredients.take(120).toList(),
      instructions: instructions.take(100).toList(),
    );
  }

  int _sectionStart(List<String> lines, bool Function(String) matcher) {
    for (var i = 0; i < lines.length; i++) {
      if (matcher(lines[i].toLowerCase())) return i;
    }
    return -1;
  }

  List<String> _collectSectionLines(List<String> lines, int start) {
    final values = <String>[];
    for (var i = start; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.toLowerCase();
      if (values.isNotEmpty && _stopHeading(lower)) break;
      if (_boilerplateLine(lower)) continue;
      if (line.length > 240) {
        if (values.length >= 2) break;
        continue;
      }
      values.add(line);
      if (values.length >= 120) break;
    }
    return values;
  }

  bool _ingredientHeading(String line) {
    return RegExp(
      r'^(ingredients?|bahan(?:-bahan)?|komposisi)(\s*:)?$',
      caseSensitive: false,
    ).hasMatch(line);
  }

  bool _instructionHeading(String line) {
    return RegExp(
      r'^(instructions?|directions?|method|preparation|steps?|cara membuat|cara|langkah(?:-langkah)?|metode)(\s*:)?$',
      caseSensitive: false,
    ).hasMatch(line);
  }

  bool _stopHeading(String line) {
    return _ingredientHeading(line) ||
        _instructionHeading(line) ||
        RegExp(
          r'^(nutrition|notes?|tips?|comments?|reviews?|related|recommended|share|rating|storage|equipment|alat)(\s*:)?$',
          caseSensitive: false,
        ).hasMatch(line);
  }

  bool _boilerplateLine(String line) {
    return RegExp(
      r'^(advertisement|ads?|skip to content|jump to recipe|print recipe|save recipe|share|subscribe|login|sign in)$',
      caseSensitive: false,
    ).hasMatch(line);
  }

  String _cleanSectionLine(String value) {
    return _decodeHtml(value)
        .replaceAll(RegExp(r'^\s*(?:[-*•]+|\d+[.)]|step\s+\d+[:.)]?)\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _looksLikeRecipeText(String text) {
    return WebRecipeExtraction(sourceUrl: '', pageText: text).hasRecipeEvidence;
  }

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
        .replaceAll(
          RegExp(
            r'<(?:br|\/p|\/div|\/li|\/ol|\/ul|\/h[1-6]|\/tr|\/td|\/section|\/article)[^>]*>',
            caseSensitive: false,
          ),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ');
    return _decodeHtml(text)
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s+'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  List<String> _extractItemPropValues(String html, List<String> props) {
    final propPattern = props.map(RegExp.escape).join('|');
    final values = <String>[];
    final tagPattern = RegExp(
      '<[^>]+itemprop=["\'](?:$propPattern)["\'][^>]*>',
      caseSensitive: false,
    );

    for (final match in tagPattern.allMatches(html)) {
      final tag = match.group(0) ?? '';
      final attr =
          _attributeValue(tag, 'content') ??
          _attributeValue(tag, 'src') ??
          _attributeValue(tag, 'href');
      if (attr != null && attr.trim().isNotEmpty) {
        values.add(_cleanText(attr)!);
        continue;
      }

      final closeStart = html.indexOf('>', match.end - 1);
      if (closeStart == -1) continue;
      final closeTag = RegExp(
        r'</[^>]+>',
      ).firstMatch(html.substring(closeStart));
      if (closeTag == null) continue;
      final inner = html.substring(closeStart + 1, closeStart + closeTag.start);
      final text = _cleanText(_stripTagsToText(inner));
      if (text != null && text.isNotEmpty) values.add(text);
    }

    return _dedupe(values);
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
    for (final pattern in patterns) {
      final match = pattern.firstMatch(html);
      if (match != null) return _cleanText(match.group(1));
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
    for (final pattern in patterns) {
      final match = pattern.firstMatch(html);
      if (match != null) return _cleanText(match.group(1));
    }
    return null;
  }

  List<String> _extractMetaImages(String html, Uri? baseUri) {
    final images = <String>[];
    final patterns = [
      RegExp(
        r"""<meta[^>]+(?:property|name)=["'](?:og:image|og:image:url|twitter:image)["'][^>]+content=["']([^"']+)["']""",
        caseSensitive: false,
      ),
      RegExp(
        r"""<meta[^>]+content=["']([^"']+)["'][^>]+(?:property|name)=["'](?:og:image|og:image:url|twitter:image)["']""",
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(html)) {
        final resolved = _resolveUrl(match.group(1), baseUri);
        if (resolved != null) images.add(resolved);
      }
    }
    return _dedupe(images).take(12).toList();
  }

  List<Map<String, String>> _extractPageImages(String html, Uri? baseUri) {
    final images = <Map<String, String>>[];
    final matches = RegExp(
      r'''<(?:img|source)\b[^>]*>''',
      caseSensitive: false,
    ).allMatches(html);

    for (final match in matches) {
      final tag = match.group(0) ?? '';
      final src = _bestImageCandidateFromTag(tag);
      final resolved = _resolveUrl(src, baseUri);
      if (resolved == null) continue;
      final alt = _cleanText(_attributeValue(tag, 'alt')) ?? '';
      if (images.any((image) => image['src'] == resolved)) continue;
      images.add({'src': resolved, 'alt': alt});
      if (images.length >= 30) break;
    }
    return images;
  }

  String? _bestImageCandidateFromTag(String tag) {
    final candidates = <({String? url, double score})>[];

    for (final attr in const [
      'srcset',
      'data-srcset',
      'data-lazy-srcset',
      'imagesrcset',
    ]) {
      final srcSet = _srcFromSrcSet(_attributeValue(tag, attr));
      if (srcSet != null) candidates.add(srcSet);
    }

    void addAttr(String attr, double bonus) {
      final value = _attributeValue(tag, attr);
      if (value == null || value.trim().isEmpty) return;
      candidates.add((url: value, score: bonus + _imageUrlScore(value)));
    }

    addAttr('data-large-file', 1800);
    addAttr('data-orig-file', 1800);
    addAttr('data-full-url', 1700);
    addAttr('data-zoom-src', 1600);
    addAttr('data-hires', 1600);
    addAttr('data-high-res-src', 1600);
    addAttr('data-original', 1400);
    addAttr('data-lazy-src', 1200);
    addAttr('data-src', 1100);
    addAttr('content', 900);
    addAttr('src', 0);

    String? bestUrl;
    var bestScore = double.negativeInfinity;
    for (final candidate in candidates) {
      final url = candidate.url?.trim();
      if (url == null || url.isEmpty || url.startsWith('data:')) continue;
      final score = candidate.score + _imageUrlScore(url);
      if (score >= bestScore) {
        bestScore = score;
        bestUrl = url;
      }
    }
    return bestUrl;
  }

  String? _attributeValue(String tag, String name) {
    final match = RegExp(
      '$name=["\']([^"\']*)["\']',
      caseSensitive: false,
    ).firstMatch(tag);
    return match?.group(1);
  }

  ({String url, double score})? _srcFromSrcSet(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    String? bestUrl;
    var bestScore = -1.0;
    for (final candidate in value.split(',')) {
      final parts = candidate.trim().split(RegExp(r'\s+'));
      if (parts.isEmpty || parts.first.isEmpty) continue;
      var score = 1.0;
      if (parts.length > 1) {
        final descriptor = parts[1].trim().toLowerCase();
        if (descriptor.endsWith('w')) {
          score =
              double.tryParse(descriptor.substring(0, descriptor.length - 1)) ??
              score;
        } else if (descriptor.endsWith('x')) {
          score =
              (double.tryParse(
                    descriptor.substring(0, descriptor.length - 1),
                  ) ??
                  score) *
              1000;
        }
      }
      if (score >= bestScore) {
        bestScore = score;
        bestUrl = parts.first;
      }
    }
    return bestUrl == null
        ? null
        : (url: bestUrl, score: bestScore + _imageUrlScore(bestUrl));
  }

  double _imageUrlScore(String value) {
    final lower = value.toLowerCase();
    var score = 1.0;

    final dimensions = RegExp(
      r'(?<!\d)(\d{2,5})[x_-](\d{2,5})(?!\d)',
    ).allMatches(lower);
    for (final match in dimensions) {
      final width = double.tryParse(match.group(1) ?? '') ?? 0;
      final height = double.tryParse(match.group(2) ?? '') ?? 0;
      score += width > height ? width : height;
    }

    final widthParams = RegExp(
      r'(?:[?&](?:w|width|maxwidth|resize)=)(\d{2,5})',
    ).allMatches(lower);
    for (final match in widthParams) {
      score += double.tryParse(match.group(1) ?? '') ?? 0;
    }

    if (RegExp(
      r'(?:^|[/._-])(?:thumb|thumbnail|small|tiny|lowres|preview)(?:[/._-]|$)',
    ).hasMatch(lower)) {
      score -= 600;
    }
    if (RegExp(
      r'(?:^|[-_])(?:150|200|240|320)x(?:150|200|240|320)(?=\.)',
    ).hasMatch(lower)) {
      score -= 500;
    }
    if (lower.contains('full') ||
        lower.contains('large') ||
        lower.contains('original') ||
        lower.contains('master')) {
      score += 400;
    }

    return score;
  }

  String? _resolveUrl(String? value, Uri? baseUri) {
    final raw = value?.trim();
    if (raw == null || raw.isEmpty || raw.startsWith('data:')) return null;
    final decoded = _decodeHtml(raw);
    if (decoded.startsWith('//')) {
      return '${baseUri?.scheme ?? 'https'}:$decoded';
    }
    final uri = Uri.tryParse(decoded);
    if (uri == null) return null;
    if (uri.hasScheme) return uri.toString();
    if (baseUri == null) return null;
    return baseUri.resolveUri(uri).toString();
  }

  String? _balancedJsonObject(String text, int start) {
    var depth = 0;
    var inString = false;
    var escaped = false;
    String? quote;

    for (var i = start; i < text.length; i++) {
      final char = text[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (char == '\\') {
          escaped = true;
        } else if (char == quote) {
          inString = false;
          quote = null;
        }
        continue;
      }

      if (char == '"' || char == "'") {
        inString = true;
        quote = char;
      } else if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
        if (depth == 0) return text.substring(start, i + 1);
      }
    }
    return null;
  }

  String _cleanJsonScript(String raw) {
    return _decodeHtml(raw)
        .replaceAll(RegExp(r'^\s*<!--'), '')
        .replaceAll(RegExp(r'-->\s*$'), '')
        .trim()
        .replaceAll(RegExp(r';\s*$'), '');
  }

  dynamic _tryDecodeJson(String raw) {
    if (raw.trim().isEmpty) return null;
    try {
      return json.decode(raw);
    } catch (_) {
      return null;
    }
  }

  List<String> _stringListFrom(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item?.toString().trim() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) return [value.trim()];
    return const [];
  }

  List<dynamic> _instructionListFrom(dynamic value) {
    if (value is List) {
      return value
          .map((item) {
            if (item is Map) {
              final text =
                  item['text'] ??
                  item['name'] ??
                  item['description'] ??
                  item['instruction'];
              if (text != null) {
                final image = _imageEvidenceFrom(
                  item['image'] ??
                      item['images'] ??
                      item['thumbnailUrl'] ??
                      item['thumbnail'],
                );
                return {'text': text.toString(), 'image': ?image};
              }
              final nested = _instructionListFrom(item['itemListElement']);
              if (nested.isNotEmpty) return nested;
            }
            return item?.toString().trim();
          })
          .expand((item) => item is List ? item : [item])
          .where((item) => item != null && item.toString().trim().isNotEmpty)
          .toList();
    }
    if (value is Map) return _instructionListFrom(value['itemListElement']);
    if (value is String && value.trim().isNotEmpty) return [value.trim()];
    return const [];
  }

  dynamic _imageEvidenceFrom(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is List) {
      final images = value
          .map(_imageEvidenceFrom)
          .where((item) => item != null)
          .toList(growable: false);
      return images.isEmpty ? null : images;
    }
    if (value is Map) {
      final map = value.map((k, v) => MapEntry(k.toString(), v));
      final direct =
          map['url'] ??
          map['contentUrl'] ??
          map['embedUrl'] ??
          map['thumbnailUrl'];
      if (direct is String && direct.trim().isNotEmpty) return direct.trim();
      return map.isEmpty ? null : map;
    }
    return null;
  }

  List<String> _dedupe(Iterable<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final value in values) {
      final clean = value.trim();
      if (clean.isEmpty) continue;
      final key = clean.toLowerCase();
      if (seen.add(key)) result.add(clean);
    }
    return result;
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  String? _firstOrNull(List<String> values) {
    return values.isEmpty ? null : values.first;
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
        .replaceAll('&mdash;', '-')
        .replaceAll('&ndash;', '-')
        .replaceAll('&frac12;', '1/2')
        .replaceAll('&frac14;', '1/4')
        .replaceAll('&frac34;', '3/4')
        .replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
          final code = int.tryParse(match.group(1)!);
          return code == null ? match.group(0)! : String.fromCharCode(code);
        })
        .replaceAllMapped(RegExp(r'&#x([a-fA-F0-9]+);'), (match) {
          final code = int.tryParse(match.group(1)!, radix: 16);
          return code == null ? match.group(0)! : String.fromCharCode(code);
        });
  }

  static bool isVideoPlatformHost(String host) {
    final lower = host.toLowerCase();
    return lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('tiktok.com') ||
        lower.contains('instagram.com') ||
        lower == 'instagr.am' ||
        lower.endsWith('.instagr.am') ||
        lower.contains('facebook.com') ||
        lower.contains('fb.watch') ||
        lower == 'fb.me' ||
        lower.endsWith('.fb.me') ||
        lower == 'x.com' ||
        lower.endsWith('.x.com') ||
        lower.contains('twitter.com') ||
        lower == 't.co' ||
        lower.contains('fxtwitter.com') ||
        lower.contains('vxtwitter.com') ||
        lower.contains('fixupx.com') ||
        lower.contains('reddit.com') ||
        lower == 'redd.it' ||
        lower.endsWith('.redd.it') ||
        lower.contains('pinterest.') ||
        lower == 'pin.it' ||
        lower.endsWith('.pin.it') ||
        lower.contains('threads.net') ||
        lower.contains('threads.com') ||
        lower.contains('vimeo.com') ||
        lower.contains('dailymotion.com') ||
        lower == 'dai.ly' ||
        lower.endsWith('.dai.ly') ||
        lower.contains('bilibili.com') ||
        lower == 'b23.tv' ||
        lower.endsWith('.b23.tv') ||
        lower.contains('xiaohongshu.com') ||
        lower.contains('xhslink.com') ||
        lower.contains('lemon8-app.com') ||
        lower.contains('snackvideo.com') ||
        lower.contains('likee.video') ||
        lower.contains('streamable.com') ||
        lower.contains('loom.com') ||
        lower.contains('twitch.tv') ||
        lower.contains('rumble.com') ||
        lower.contains('douyin.com') ||
        lower.contains('kwai.com') ||
        lower.contains('kuaishou.com');
  }

  static bool isDirectVideoUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return false;
    }
    final lowerPath = uri.path.toLowerCase();
    if (RegExp(r'\.(mp4|mov|webm|m4v|3gp|mkv|ogv)$').hasMatch(lowerPath)) {
      return true;
    }
    final mimeHint = (uri.queryParameters['mime_type'] ??
            uri.queryParameters['mime'] ??
            '')
        .toLowerCase();
    return mimeHint.startsWith('video/');
  }

  static bool isVideoPlatformUrl(String url) {
    if (isDirectVideoUrl(url)) return true;
    final uri = Uri.tryParse(url.trim());
    if (uri != null && uri.host.isNotEmpty) {
      return isVideoPlatformHost(uri.host);
    }
    return isVideoPlatformHost(url);
  }

  static String? videoPlatformForUrl(String url) {
    if (isDirectVideoUrl(url)) return 'direct';
    final uri = Uri.tryParse(url.trim());
    if (uri != null && uri.host.isNotEmpty) {
      return videoPlatformForHost(uri.host);
    }
    return videoPlatformForHost(url);
  }

  static String? videoPlatformForHost(String host) {
    final lower = host.toLowerCase();
    if (lower.contains('youtube') || lower.contains('youtu.be')) {
      return 'youtube';
    }
    if (lower.contains('tiktok')) return 'tiktok';
    if (lower.contains('instagram') ||
        lower == 'instagr.am' ||
        lower.endsWith('.instagr.am')) {
      return 'instagram';
    }
    if (lower.contains('facebook') ||
        lower.contains('fb.watch') ||
        lower == 'fb.me' ||
        lower.endsWith('.fb.me')) {
      return 'facebook';
    }
    if (lower == 'x.com' ||
        lower.endsWith('.x.com') ||
        lower.contains('twitter') ||
        lower == 't.co' ||
        lower.contains('fixupx.com')) {
      return 'x';
    }
    if (lower.contains('reddit.com') ||
        lower == 'redd.it' ||
        lower.endsWith('.redd.it')) {
      return 'reddit';
    }
    if (lower.contains('pinterest.') ||
        lower == 'pin.it' ||
        lower.endsWith('.pin.it')) {
      return 'pinterest';
    }
    if (lower.contains('threads.net') || lower.contains('threads.com')) {
      return 'threads';
    }
    if (lower.contains('vimeo.com')) return 'vimeo';
    if (lower.contains('dailymotion.com') ||
        lower == 'dai.ly' ||
        lower.endsWith('.dai.ly')) {
      return 'dailymotion';
    }
    if (lower.contains('bilibili.com') ||
        lower == 'b23.tv' ||
        lower.endsWith('.b23.tv')) {
      return 'bilibili';
    }
    if (lower.contains('xiaohongshu.com') || lower.contains('xhslink.com')) {
      return 'xiaohongshu';
    }
    if (lower.contains('lemon8-app.com')) return 'lemon8';
    if (lower.contains('snackvideo.com')) return 'snackvideo';
    if (lower.contains('likee.video')) return 'likee';
    if (lower.contains('streamable.com')) return 'streamable';
    if (lower.contains('loom.com')) return 'loom';
    if (lower.contains('twitch.tv')) return 'twitch';
    if (lower.contains('rumble.com')) return 'rumble';
    if (lower.contains('douyin.com')) return 'douyin';
    if (lower.contains('kwai.com') || lower.contains('kuaishou.com')) {
      return 'kwai';
    }
    return null;
  }

  static String? extractVideoIdFromUrl(String url) {
    final parsedUri = Uri.tryParse(url.trim());
    if (parsedUri != null) {
      final host = parsedUri.host.toLowerCase();
      if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
        final vParam = parsedUri.queryParameters['v'];
        if (vParam != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(vParam)) {
          return vParam;
        }
      }
    }

    final youtube = RegExp(
      r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:[^#\s]*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,20})',
      caseSensitive: false,
    ).firstMatch(url);
    if (youtube != null) return youtube.group(1);

    final tiktok = RegExp(
      r'(?:tiktok\.com\/@[\w.-]+\/(?:video|photo)\/|tiktok\.com\/v\/|vm\.tiktok\.com\/|vt\.tiktok\.com\/|tiktok\.com\/t\/)([^?&#\s\/]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (tiktok != null) return tiktok.group(1);

    final instagram = RegExp(
      r'(?:instagram\.com|instagr\.am)\/(?:(?:[\w.-]+\/)?(?:reel|reels|p|tv)\/|share\/(?:reel|p)\/)?([^?&#\s\/]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (instagram != null) {
      final candidate = instagram.group(1);
      if (candidate != null &&
          !const {
            'reel',
            'reels',
            'p',
            'tv',
            'share',
            'explore',
            'stories',
          }.contains(candidate.toLowerCase())) {
        return candidate;
      }
    }

    final twitter = RegExp(
      r'(?:x\.com|twitter\.com|fxtwitter\.com|vxtwitter\.com|fixupx\.com)\/(?:[\w.]+\/status(?:es)?|i\/web\/status|i\/status)\/(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (twitter != null) return twitter.group(1);

    final facebook = RegExp(
      r'(?:facebook\.com\/(?:reel\/|watch\/?\?v=|[\w.-]+\/videos\/|share\/(?:r|v)\/)|fb\.watch\/)([A-Za-z0-9_-]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (facebook != null) return facebook.group(1);

    final reddit = RegExp(
      r'(?:reddit\.com\/r\/[\w_]+\/(?:comments|s)\/|redd\.it\/|v\.redd\.it\/)([A-Za-z0-9_-]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (reddit != null) return reddit.group(1);

    final vimeo = RegExp(
      r'vimeo\.com\/(?:video\/|channels\/[\w-]+\/)?(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (vimeo != null) return vimeo.group(1);

    final dailymotion = RegExp(
      r'(?:dailymotion\.com\/video\/|dai\.ly\/)([A-Za-z0-9]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (dailymotion != null) return dailymotion.group(1);

    final pinterest = RegExp(
      r'pinterest\.[\w.]+\/pin\/(?:[\w-]+--)?(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (pinterest != null) return pinterest.group(1);

    return null;
  }

  String? _videoIdFromUrl(String url) => extractVideoIdFromUrl(url);

  Future<WebRecipeExtraction?> _extractYouTubeData(
    String url,
    String videoId,
  ) async {
    try {
      final requestUrl = kIsWeb
          ? 'https://api.allorigins.win/raw?url=${Uri.encodeComponent(url)}'
          : url;

      final response = await _dio.get<String>(
        requestUrl,
        options: Options(
          followRedirects: true,
          responseType: ResponseType.plain,
          headers: kIsWeb
              ? null
              : {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
                  'Accept-Language': 'en-US,en;q=0.8,id;q=0.7',
                },
        ),
      );

      if (response.statusCode != 200) return null;
      final html = response.data;
      if (html == null || html.isEmpty) return null;

      final metaTitle = _firstNonEmpty([
        _metaContent(html, 'og:title'),
        _metaNameContent(html, 'twitter:title'),
        _tagText(html, 'title'),
      ]);

      final metaDescription = _firstNonEmpty([
        _metaNameContent(html, 'description'),
        _metaContent(html, 'og:description'),
      ]);

      final defaultImages = <String>[
        'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg',
        'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
      ];

      const marker = 'ytInitialPlayerResponse';
      final markerIndex = html.indexOf(marker);
      if (markerIndex == -1) {
        return WebRecipeExtraction(
          sourceUrl: url,
          title: metaTitle,
          pageText: metaDescription,
          videoPlatform: 'youtube',
          videoId: videoId,
          metaImages: defaultImages,
        );
      }

      final start = html.indexOf('{', markerIndex);
      if (start == -1) {
        return WebRecipeExtraction(
          sourceUrl: url,
          title: metaTitle,
          pageText: metaDescription,
          videoPlatform: 'youtube',
          videoId: videoId,
          metaImages: defaultImages,
        );
      }

      int depth = 0;
      bool inString = false;
      bool escape = false;
      String? jsonStr;

      for (int i = start; i < html.length; i++) {
        final char = html[i];

        if (escape) {
          escape = false;
          continue;
        }

        if (char == '\\') {
          escape = true;
          continue;
        }

        if (char == '"') {
          inString = !inString;
          continue;
        }

        if (inString) continue;

        if (char == '{') depth++;
        if (char == '}') depth--;

        if (depth == 0) {
          jsonStr = html.substring(start, i + 1);
          break;
        }
      }

      if (jsonStr == null) {
        return WebRecipeExtraction(
          sourceUrl: url,
          title: metaTitle,
          pageText: metaDescription,
          videoPlatform: 'youtube',
          videoId: videoId,
          metaImages: defaultImages,
        );
      }

      final playerResponse = json.decode(jsonStr) as Map<String, dynamic>;
      final details = playerResponse['videoDetails'] as Map<String, dynamic>?;
      final title = _firstNonEmpty([
        details?['title']?.toString(),
        metaTitle,
      ]);
      final author = _firstNonEmpty([
        details?['author']?.toString(),
      ]);
      final description = _firstNonEmpty([
        details?['shortDescription']?.toString(),
        metaDescription,
      ]);
      final captions = playerResponse['captions'];
      final renderer = captions?['playerCaptionsTracklistRenderer'];
      final tracks = renderer?['captionTracks'];

      String transcript = '';

      if (tracks is List && tracks.isNotEmpty) {
        var chosenTrack = tracks.firstWhere(
          (t) => t['languageCode'] == 'id',
          orElse: () => tracks.firstWhere(
            (t) => t['languageCode'] == 'en',
            orElse: () => tracks.first,
          ),
        );

        final baseUrl = chosenTrack?['baseUrl']?.toString();
        if (baseUrl != null) {
          try {
            final captionUrl = Uri.parse(baseUrl)
                .replace(
                  queryParameters: {
                    ...Uri.parse(baseUrl).queryParameters,
                    'fmt': 'json3',
                  },
                )
                .toString();

            final captionRequestUrl = kIsWeb
                ? 'https://api.allorigins.win/raw?url=${Uri.encodeComponent(captionUrl)}'
                : captionUrl;

            final captionResponse = await _dio.get<Map<String, dynamic>>(
              captionRequestUrl,
              options: Options(responseType: ResponseType.json),
            );

            final events = captionResponse.data?['events'];
            if (events is List) {
              final parts = <String>[];
              for (final event in events) {
                if (event is! Map) continue;
                final segs = event['segs'];
                if (segs is List) {
                  final startMs = event['tStartMs'] ?? 0;
                  final timestampLabel = '[${(startMs ~/ 1000)}s]';
                  final segText = segs.map((s) => s['utf8'] ?? '').join('');
                  if (segText.trim().isNotEmpty) {
                    parts.add('$timestampLabel $segText');
                  }
                }
              }
              transcript = parts.join('\n');
            }
          } catch (captionError) {
            Logger.warn(
              'WebRecipeExtractor: YouTube caption track fetch failed: $captionError',
            );
          }
        }
      }

      return WebRecipeExtraction(
        sourceUrl: url,
        title: title,
        author: author,
        pageText: description,
        videoPlatform: 'youtube',
        videoId: videoId,
        transcript: transcript,
        metaImages: defaultImages,
      );
    } catch (e) {
      Logger.error('WebRecipeExtractor: _extractYouTubeData failed', e);
      return null;
    }
  }

  List<String> _webCandidateUrls(String targetUrl) {
    if (!kIsWeb) return [targetUrl];
    final encoded = Uri.encodeComponent(targetUrl);
    return [
      'https://corsproxy.io/?$encoded',
      'https://api.codetabs.com/v1/proxy?quest=$encoded',
      'https://api.allorigins.win/raw?url=$encoded',
    ];
  }

  Future<String?> _fetchTextWithWebProxies(
    String targetUrl, {
    Map<String, String>? nonWebHeaders,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    for (final requestUrl in _webCandidateUrls(targetUrl)) {
      try {
        final response = await _dio.get<String>(
          requestUrl,
          options: Options(
            followRedirects: true,
            responseType: ResponseType.plain,
            receiveTimeout: timeout,
            validateStatus: (s) => s != null && s < 500,
            headers: kIsWeb
                ? null
                : (nonWebHeaders ??
                      const {
                        'User-Agent':
                            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
                        'Accept-Language': 'en-US,en;q=0.9,id;q=0.8',
                      }),
          ),
        );
        if (response.statusCode == 200 &&
            response.data != null &&
            response.data!.trim().isNotEmpty) {
          return response.data;
        }
      } catch (_) {}
    }
    return null;
  }

  Future<dynamic> _fetchJsonWithWebProxies(
    String targetUrl, {
    Map<String, String>? nonWebHeaders,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    for (final requestUrl in _webCandidateUrls(targetUrl)) {
      try {
        final response = await _dio.get<dynamic>(
          requestUrl,
          options: Options(
            responseType: ResponseType.json,
            receiveTimeout: timeout,
            validateStatus: (s) => s != null && s < 500,
            headers: kIsWeb ? null : nonWebHeaders,
          ),
        );
        if (response.statusCode == 200 && response.data != null) {
          return response.data is String
              ? _tryDecodeJson(response.data as String)
              : response.data;
        }
      } catch (_) {}
    }
    return null;
  }

  static String unwrapLoginRedirectUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return trimmed;
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return trimmed;
    final lowerPath = parsed.path.toLowerCase();
    final isLoginGate =
        lowerPath.contains('/login') ||
        lowerPath.contains('/accounts/login') ||
        lowerPath.contains('/signin') ||
        lowerPath.contains('/checkpoint');
    if (!isLoginGate) return trimmed;

    for (final key in const ['next', 'redirect_url', 'redirect', 'url', 'u']) {
      final target = parsed.queryParameters[key]?.trim();
      if (target == null || target.isEmpty) continue;
      if (target.startsWith('http://') || target.startsWith('https://')) {
        return target;
      }
      if (target.startsWith('/')) {
        return '${parsed.scheme}://${parsed.host}$target';
      }
    }
    return trimmed;
  }

  Future<String> _resolveRedirectUrl(String url) async {
    if (kIsWeb) return unwrapLoginRedirectUrl(url);
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(
          followRedirects: true,
          maxRedirects: 6,
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 8),
          validateStatus: (status) => status != null && status < 500,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1',
            'Accept':
                'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
          },
        ),
      );
      final realUri = unwrapLoginRedirectUrl(response.realUri.toString());
      if (realUri.isNotEmpty && realUri != url) {
        return realUri;
      }
      final html = response.data;
      if (html != null && html.isNotEmpty) {
        final canonical =
            _metaContent(html, 'og:url') ??
            RegExp(
              r'''<link[^>]+rel=["']canonical["'][^>]+href=["']([^"']+)["']''',
              caseSensitive: false,
            ).firstMatch(html)?.group(1);
        if (canonical != null && canonical.startsWith('http')) {
          return unwrapLoginRedirectUrl(_decodeHtml(canonical.trim()));
        }
      }
    } catch (_) {}
    return unwrapLoginRedirectUrl(url);
  }

  Future<WebRecipeExtraction?> _extractTikTokData(
    String url,
    String? videoId,
  ) async {
    try {
      var targetUrl = url;
      if (url.contains('vm.tiktok.com') ||
          url.contains('vt.tiktok.com') ||
          url.contains('/t/')) {
        targetUrl = await _resolveRedirectUrl(url);
      }
      final resolvedId = _videoIdFromUrl(targetUrl) ?? videoId;

      Map<String, dynamic>? tikwmData;
      try {
        final tikwmUrl =
            'https://www.tikwm.com/api/?url=${Uri.encodeComponent(targetUrl)}';
        final raw = await _fetchJsonWithWebProxies(tikwmUrl);
        if (raw is Map && raw['data'] is Map) {
          tikwmData = (raw['data'] as Map).map(
            (k, v) => MapEntry(k.toString(), v),
          );
        }
      } catch (e) {
        Logger.warn('WebRecipeExtractor: TikWM lookup failed: $e');
      }

      Map<String, dynamic>? oembedData;
      if (tikwmData == null ||
          (tikwmData['title']?.toString().trim().isEmpty ?? true)) {
        try {
          final oembedUrl =
              'https://www.tiktok.com/oembed?url=${Uri.encodeComponent(targetUrl)}';
          final raw = await _fetchJsonWithWebProxies(
            oembedUrl,
            timeout: const Duration(seconds: 8),
          );
          if (raw is Map) {
            oembedData = raw.map((k, v) => MapEntry(k.toString(), v));
          }
        } catch (e) {
          Logger.warn('WebRecipeExtractor: TikTok oEmbed failed: $e');
        }
      }

      String? html;
      if (tikwmData == null && oembedData == null) {
        html = await _fetchTextWithWebProxies(targetUrl);
      }

      var parsed = parseTikTokData(
        sourceUrl: url,
        tikwmData: tikwmData,
        oembedData: oembedData,
        html: html,
        videoId: resolvedId,
      );
      if (parsed == null || (parsed.pageText?.trim().isEmpty ?? true)) {
        final jinaText = await _fetchJinaReaderText(targetUrl);
        if (jinaText != null) {
          parsed = _mergeExtractions(
            parsed,
            WebRecipeExtraction(
              sourceUrl: url,
              title: _extractJinaTitle(jinaText),
              pageText: jinaText,
              videoPlatform: 'tiktok',
              videoId: resolvedId,
            ),
          );
        }
      }
      return parsed;
    } catch (e) {
      Logger.warn('WebRecipeExtractor: _extractTikTokData failed: $e');
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? parseTikTokData({
    required String sourceUrl,
    Map<String, dynamic>? tikwmData,
    Map<String, dynamic>? oembedData,
    String? html,
    String? videoId,
  }) {
    String? caption;
    String? author;
    String? videoUrl;
    final videoUrls = <String>[];
    final images = <String>[];
    final carouselImages = <String>[];
    var resolvedId = videoId;

    String? absTikWm(String? raw) {
      final trimmed = raw?.trim();
      if (trimmed == null || trimmed.isEmpty) return null;
      return trimmed.startsWith('http')
          ? trimmed
          : 'https://www.tikwm.com$trimmed';
    }

    if (tikwmData != null) {
      resolvedId ??= tikwmData['id']?.toString();
      caption = _cleanText(tikwmData['title']?.toString());
      final authorMap = tikwmData['author'];
      if (authorMap is Map) {
        author = _firstNonEmpty([
          authorMap['nickname']?.toString(),
          authorMap['unique_id']?.toString(),
        ]);
      }
      for (final key in const ['play', 'hdplay', 'wmplay']) {
        final candidate = absTikWm(tikwmData[key]?.toString());
        if (candidate != null) {
          videoUrls.add(candidate);
          videoUrl ??= candidate;
        }
      }
      for (final key in const ['origin_cover', 'cover', 'ai_dynamic_cover']) {
        final img = absTikWm(tikwmData[key]?.toString());
        if (img != null) images.add(img);
      }
      final rawCarousel = tikwmData['images'];
      if (rawCarousel is List) {
        for (final slide in rawCarousel) {
          final slideUrl = absTikWm(slide?.toString());
          if (slideUrl != null) {
            carouselImages.add(slideUrl);
            images.add(slideUrl);
          }
        }
      }
    }

    if (oembedData != null) {
      caption ??= _cleanText(oembedData['title']?.toString());
      author ??= _cleanText(oembedData['author_name']?.toString());
      final thumb = oembedData['thumbnail_url']?.toString().trim();
      if (thumb != null && thumb.isNotEmpty) {
        images.add(thumb);
      }
    }

    if (html != null && html.trim().isNotEmpty) {
      final hydrationMatch = RegExp(
        r'<script[^>]+id=["\x27]__UNIVERSAL_DATA_FOR_REHYDRATION__["\x27][^>]*>(.*?)<\/script>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      if (hydrationMatch != null) {
        final decoded = _tryDecodeJson(
          _cleanJsonScript(hydrationMatch.group(1) ?? ''),
        );
        if (decoded is Map) {
          final scope = decoded['__DEFAULT_SCOPE__'];
          final detail = scope is Map ? scope['webapp.video-detail'] : null;
          final itemInfo = detail is Map ? detail['itemInfo'] : null;
          final itemStruct = itemInfo is Map ? itemInfo['itemStruct'] : null;
          if (itemStruct is Map) {
            resolvedId ??= itemStruct['id']?.toString();
            caption ??= _cleanText(itemStruct['desc']?.toString());
            final itemAuthor = itemStruct['author'];
            if (itemAuthor is Map) {
              author ??= _firstNonEmpty([
                itemAuthor['nickname']?.toString(),
                itemAuthor['uniqueId']?.toString(),
              ]);
            }
            final itemVideo = itemStruct['video'];
            if (itemVideo is Map) {
              for (final vk in const ['playAddr', 'downloadAddr']) {
                final v = itemVideo[vk]?.toString().trim();
                if (v != null && v.startsWith('http')) {
                  videoUrls.add(v);
                  videoUrl ??= v;
                }
              }
              for (final k in const ['originCover', 'cover', 'dynamicCover']) {
                final c = itemVideo[k]?.toString().trim();
                if (c != null && c.startsWith('http')) images.add(c);
              }
            }
            final imagePost = itemStruct['imagePost'];
            if (imagePost is Map && imagePost['images'] is List) {
              for (final entry in imagePost['images'] as List) {
                if (entry is Map && entry['imageURL'] is Map) {
                  final urlList = (entry['imageURL'] as Map)['urlList'];
                  if (urlList is List && urlList.isNotEmpty) {
                    final u = urlList.first?.toString().trim();
                    if (u != null && u.startsWith('http')) {
                      carouselImages.add(u);
                      images.add(u);
                    }
                  }
                }
              }
            }
          }
        }
      }
      caption ??= _firstNonEmpty([
        _metaContent(html, 'og:description'),
        _metaNameContent(html, 'description'),
      ]);
      images.addAll(_extractMetaImages(html, Uri.tryParse(sourceUrl)));
    }

    if (caption == null &&
        videoUrl == null &&
        images.isEmpty &&
        carouselImages.isEmpty) {
      return null;
    }

    final cleanTitle = caption != null
        ? (caption.length > 120 ? '${caption.substring(0, 120)}...' : caption)
        : null;

    final dedupedVideos = _dedupe(videoUrls);
    final dedupedCarousel = _dedupe(carouselImages);

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: cleanTitle,
      author: author,
      pageText: caption,
      videoPlatform: 'tiktok',
      videoId: resolvedId,
      videoUrl: videoUrl,
      additionalVideoUrls: dedupedVideos.length > 1
          ? dedupedVideos.sublist(1)
          : null,
      metaImages: _dedupe(images),
      carouselImages: dedupedCarousel.isEmpty ? null : dedupedCarousel,
    );
  }

  Future<WebRecipeExtraction?> _extractInstagramData(
    String url,
    String? shortcode,
  ) async {
    try {
      var targetUrl = url;
      var code = shortcode;
      if (code == null || url.contains('/share/')) {
        targetUrl = await _resolveRedirectUrl(url);
        code = _videoIdFromUrl(targetUrl) ?? shortcode;
      }

      WebRecipeExtraction? best;

      if (code != null && code.isNotEmpty) {
        final candidateEmbedUrls = <String>[
          'https://www.instagram.com/p/$code/embed/captioned/',
          'https://www.instagram.com/reel/$code/embed/captioned/',
          'https://www.ddinstagram.com/reels/$code',
          'https://www.kkinstagram.com/reel/$code',
        ];

        for (final candidateUrl in candidateEmbedUrls) {
          final html = await _fetchTextWithWebProxies(
            candidateUrl,
            timeout: const Duration(seconds: 9),
          );
          if (html == null || html.trim().isEmpty) continue;
          final parsed = parseInstagramEmbedHtml(
            url,
            html,
            shortcode: code,
          );
          if (parsed != null) {
            best = _mergeExtractions(best, parsed);
            if ((best.pageText?.trim().isNotEmpty ?? false) &&
                best.videoUrl != null) {
              Logger.log(
                'PARSER: Instagram extraction complete - captionLen=${best.pageText?.length ?? 0}, hasVideoUrl=${best.videoUrl != null}',
              );
              return best;
            }
          }
        }

        // Public Instagram GraphQL shortcode query fallback for video_url & caption
        if (best?.videoUrl == null ||
            best?.pageText == null ||
            best!.pageText!.trim().isEmpty) {
          try {
            final gqlUrl =
                'https://www.instagram.com/graphql/query/?doc_id=8845758582119845&variables=${Uri.encodeComponent('{"shortcode":"$code"}')}';
            final gqlRaw = await _fetchJsonWithWebProxies(
              gqlUrl,
              nonWebHeaders: const {
                'User-Agent':
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
                'X-IG-App-ID': '936619743392459',
                'Accept': 'application/json',
              },
              timeout: const Duration(seconds: 8),
            );
            if (gqlRaw is Map) {
              final data = gqlRaw['data'];
              final media = data is Map
                  ? (data['xdt_shortcode_media'] ?? data['shortcode_media'])
                  : null;
              if (media is Map) {
                final vUrl = media['video_url']?.toString().trim();
                final dUrl = media['display_url']?.toString().trim();
                final owner = media['owner'];
                final user = owner is Map
                    ? owner['username']?.toString().trim()
                    : null;
                String? gqlCaption;
                final edgeCap = media['edge_media_to_caption'];
                if (edgeCap is Map &&
                    edgeCap['edges'] is List &&
                    (edgeCap['edges'] as List).isNotEmpty) {
                  final firstEdge = (edgeCap['edges'] as List).first;
                  if (firstEdge is Map && firstEdge['node'] is Map) {
                    gqlCaption = (firstEdge['node'] as Map)['text']
                        ?.toString()
                        .trim();
                  }
                }
                best = _mergeExtractions(
                  best,
                  WebRecipeExtraction(
                    sourceUrl: url,
                    author: user,
                    pageText: _isSocialLoginBoilerplate(gqlCaption)
                        ? null
                        : gqlCaption,
                    videoPlatform: 'instagram',
                    videoId: code,
                    videoUrl: (vUrl != null && vUrl.startsWith('http'))
                        ? vUrl
                        : null,
                    metaImages: [
                      if (dUrl != null && dUrl.startsWith('http')) dUrl,
                    ],
                  ),
                );
              }
            }
          } catch (_) {}
        }

        // Native CORS-enabled Jina reader fallback (target captioned embed first!)
        if (best?.pageText == null || best!.pageText!.trim().isEmpty) {
          for (final jinaTarget in [
            'https://r.jina.ai/https://www.instagram.com/p/$code/embed/captioned/',
            'https://r.jina.ai/https://www.instagram.com/reel/$code/',
          ]) {
            try {
              final jinaRes = await _dio.get<String>(
                jinaTarget,
                options: Options(
                  responseType: ResponseType.plain,
                  receiveTimeout: const Duration(seconds: 8),
                  validateStatus: (s) => s != null && s < 500,
                ),
              );
              final jinaText = jinaRes.data?.trim();
              if (jinaRes.statusCode == 200 &&
                  jinaText != null &&
                  jinaText.isNotEmpty &&
                  !_isSocialLoginBoilerplate(jinaText)) {
                best = _mergeExtractions(
                  best,
                  WebRecipeExtraction(
                    sourceUrl: url,
                    pageText: jinaText,
                    videoPlatform: 'instagram',
                    videoId: code,
                  ),
                );
                break;
              }
            } catch (_) {}
          }
        }
      }

      if (!kIsWeb) {
        for (final ua in const [
          'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)',
          'TelegramBot (like TwitterBot)',
        ]) {
          try {
            final response = await _dio.get<String>(
              targetUrl,
              options: Options(
                followRedirects: true,
                responseType: ResponseType.plain,
                receiveTimeout: const Duration(seconds: 8),
                validateStatus: (s) => s != null && s < 500,
                headers: {'User-Agent': ua},
              ),
            );
            final html = response.data;
            if (html != null && html.trim().isNotEmpty) {
              final parsed = parseInstagramEmbedHtml(
                url,
                html,
                shortcode: code,
              );
              if (parsed != null) {
                best = _mergeExtractions(best, parsed);
                if ((best.pageText?.trim().isNotEmpty ?? false) &&
                    best.videoUrl != null) {
                  return best;
                }
              }
            }
          } catch (_) {}
        }
      }
      Logger.log(
        'PARSER: Instagram extraction summary - captionLen=${best?.pageText?.length ?? 0}, hasVideoUrl=${best?.videoUrl != null}',
      );
      return best;
    } catch (e) {
      Logger.warn('WebRecipeExtractor: _extractInstagramData failed: $e');
      return null;
    }
  }

  bool _isSocialLoginBoilerplate(String? text) {
    if (text == null) return true;
    final lower = text.trim().toLowerCase();
    if (lower.isEmpty) return true;
    return lower.contains('create an account or log in to instagram') ||
        lower.contains('login • instagram') ||
        lower.contains('sign up to see photos and videos') ||
        lower.contains('log in to instagram') ||
        lower.contains('log in to facebook') ||
        lower.contains('log into facebook') ||
        lower.contains('log in or sign up to view') ||
        lower.contains('see posts, photos and more on facebook') ||
        lower.contains('you must log in to continue') ||
        lower.contains('javascript is not available') ||
        lower == 'instagram' ||
        lower == 'facebook' ||
        lower == 'tiktok';
  }

  /// Extracts inner HTML of a balanced `<div>...</div>` block starting from [openTagEnd],
  /// safely handling nested `<div>` elements without premature truncation.
  String? _extractBalancedDivInnerHtml(String html, int openTagEnd) {
    var depth = 1;
    final tagPattern = RegExp(r'<(\/?)div\b[^>]*>', caseSensitive: false);
    for (final match in tagPattern.allMatches(html, openTagEnd)) {
      final isClosing = match.group(1) == '/';
      if (isClosing) {
        depth--;
        if (depth == 0) {
          return html.substring(openTagEnd, match.start);
        }
      } else if (!(match.group(0)?.endsWith('/>') ?? false)) {
        depth++;
      }
    }
    return null;
  }

  @visibleForTesting
  WebRecipeExtraction? parseInstagramEmbedHtml(
    String sourceUrl,
    String html, {
    String? shortcode,
  }) {
    if (html.trim().isEmpty) return null;

    String? caption;
    String? author;
    String? videoUrl;
    final images = <String>[];

    // Unescape embedded `contextJSON` string literal if present so inner JSON keys are searchable
    var searchableSource = html;
    final contextJsonMatch = RegExp(
      r'"contextJSON"\s*:\s*"((?:[^"\\]|\\.)*)"',
      caseSensitive: false,
    ).firstMatch(html);
    if (contextJsonMatch != null) {
      final unescapedContext = _decodeJsonEscapedString(
        contextJsonMatch.group(1)!,
      );
      searchableSource = '$unescapedContext\n$html';
    }

    // 1. Extract from embed/captioned DOM blocks (<div class="Caption">...</div>)
    final authorMatch = RegExp(
      r'<a[^>]+class=["\x27][^"\x27]*CaptionUsername[^"\x27]*["\x27][^>]*>(.*?)<\/a>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (authorMatch != null) {
      author = _cleanText(_stripTagsToText(authorMatch.group(1) ?? ''));
    }

    if (author == null) {
      final headerUserMatch = RegExp(
        r'<span[^>]+class=["\x27][^"\x27]*UsernameText[^"\x27]*["\x27][^>]*>(.*?)<\/span>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(html);
      if (headerUserMatch != null) {
        author = _cleanText(_stripTagsToText(headerUserMatch.group(1) ?? ''));
      }
    }

    if (author == null) {
      final ownerUserMatch = RegExp(
        r'"owner"\s*:\s*\{[^{}]*"username"\s*:\s*"([^"\\]+)"',
        caseSensitive: false,
      ).firstMatch(searchableSource);
      if (ownerUserMatch != null) {
        author = _cleanText(ownerUserMatch.group(1));
      }
    }

    final captionOpenMatch = RegExp(
      r'<div[^>]+class=["\x27][^"\x27]*\bCaption\b[^"\x27]*["\x27][^>]*>',
      caseSensitive: false,
    ).firstMatch(html);
    if (captionOpenMatch != null) {
      var rawCaptionHtml =
          _extractBalancedDivInnerHtml(html, captionOpenMatch.end) ?? '';
      // Remove the username link and "View all X comments" block inside Caption
      rawCaptionHtml = rawCaptionHtml
          .replaceAll(
            RegExp(
              r'<a[^>]+class=["\x27][^"\x27]*CaptionUsername[^"\x27]*["\x27][^>]*>[\s\S]*?<\/a>',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(
            RegExp(
              r'<div[^>]+class=["\x27][^"\x27]*CaptionComments[^"\x27]*["\x27][^>]*>[\s\S]*$',
              caseSensitive: false,
            ),
            '',
          );
      final cleaned = _stripTagsToText(rawCaptionHtml);
      if (cleaned.isNotEmpty && !_isSocialLoginBoilerplate(cleaned)) {
        caption = cleaned;
      }
    }

    // 2. Extract from embedded JSON (contextJSON / shortcode_media / video_url)
    final allVideoUrls = <String>[];
    for (final vm in RegExp(
      r'"video_url"\s*:\s*"((?:[^"\\]|\\.)*)"',
      caseSensitive: false,
    ).allMatches(searchableSource)) {
      final decodedVideo = _decodeJsonEscapedString(vm.group(1)!);
      if (decodedVideo.startsWith('http')) {
        allVideoUrls.add(decodedVideo);
        videoUrl ??= decodedVideo;
      }
    }

    if (caption == null) {
      for (final capPattern in [
        RegExp(
          r'"edge_media_to_caption"\s*:\s*\{\s*"edges"\s*:\s*\[\s*\{\s*"node"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"',
          caseSensitive: false,
        ),
        RegExp(
          r'"caption"\s*:\s*\{\s*(?:[^{}]*,)?\s*"text"\s*:\s*"((?:[^"\\]|\\.)*)"',
          caseSensitive: false,
        ),
        RegExp(
          r'"accessibility_caption"\s*:\s*"((?:[^"\\]|\\.)*)"',
          caseSensitive: false,
        ),
      ]) {
        final m = capPattern.firstMatch(searchableSource);
        if (m != null) {
          final decodedCap = _decodeJsonEscapedString(m.group(1)!).trim();
          if (decodedCap.isNotEmpty && !_isSocialLoginBoilerplate(decodedCap)) {
            caption = decodedCap;
            break;
          }
        }
      }
    }

    final carouselImages = <String>[];
    for (final dm in RegExp(
      r'"display_url"\s*:\s*"((?:[^"\\]|\\.)*)"',
      caseSensitive: false,
    ).allMatches(searchableSource)) {
      final decodedImg = _decodeJsonEscapedString(dm.group(1)!);
      if (decodedImg.startsWith('http')) {
        images.add(decodedImg);
        carouselImages.add(decodedImg);
      }
    }

    final embeddedImgMatches = RegExp(
      r'<img[^>]+class=["\x27][^"\x27]*EmbeddedMediaImage[^"\x27]*["\x27][^>]+src=["\x27]([^"\x27]+)["\x27]',
      caseSensitive: false,
    ).allMatches(html);
    for (final m in embeddedImgMatches) {
      final src = _decodeHtml(m.group(1) ?? '');
      if (src.startsWith('http')) images.add(src);
    }

    // 3. OpenGraph meta fallback
    videoUrl ??= _firstNonEmpty([
      _metaContent(html, 'og:video:secure_url'),
      _metaContent(html, 'og:video'),
      _metaContent(html, 'og:video:url'),
    ]);
    images.addAll(_extractMetaImages(html, Uri.tryParse(sourceUrl)));

    final ogDescription = _firstNonEmpty([
      _metaContent(html, 'og:description'),
      _metaNameContent(html, 'description'),
      _metaNameContent(html, 'twitter:description'),
    ]);

    if (ogDescription != null &&
        ogDescription.isNotEmpty &&
        !_isSocialLoginBoilerplate(ogDescription)) {
      // Instagram og:description format:
      // '12K likes, 100 comments - chef_handle on January 1, 2026: "Full recipe caption..."'
      final igMetaMatch = RegExp(
        r'^(?:[\d.,KkMmBb]+\s+likes?,\s*[\d.,KkMmBb]+\s+comments?\s*-\s*)?([A-Za-z0-9._]+)\s+on\s+[^:]+:\s*["“]?([\s\S]*?)["”]?\s*\.?$',
        caseSensitive: false,
      ).firstMatch(ogDescription);
      if (igMetaMatch != null) {
        author ??= igMetaMatch.group(1)?.trim();
        final extractedCaption = igMetaMatch.group(2)?.trim();
        if (caption == null &&
            extractedCaption != null &&
            extractedCaption.isNotEmpty &&
            !_isSocialLoginBoilerplate(extractedCaption)) {
          caption = extractedCaption;
        }
      } else {
        caption ??= ogDescription;
      }
    }

    final rawTitle = _firstNonEmpty([
      _metaContent(html, 'og:title'),
      _tagText(html, 'title'),
    ]);
    final isGenericTitle =
        rawTitle == null ||
        _isSocialLoginBoilerplate(rawTitle) ||
        RegExp(
          r'^(instagram|login\s*•\s*instagram)$',
          caseSensitive: false,
        ).hasMatch(rawTitle.trim());

    final title = !isGenericTitle
        ? rawTitle
        : (caption != null
              ? (caption.split('\n').first.length > 100
                    ? '${caption.split('\n').first.substring(0, 100)}...'
                    : caption.split('\n').first)
              : null);

    if (caption == null && videoUrl == null && images.isEmpty) {
      return null;
    }

    final dedupedVideos = _dedupe(allVideoUrls);
    final dedupedCarousel = _dedupe(carouselImages);

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      pageText: caption,
      videoPlatform: 'instagram',
      videoId: shortcode ?? _videoIdFromUrl(sourceUrl),
      videoUrl: videoUrl,
      additionalVideoUrls: dedupedVideos.length > 1
          ? dedupedVideos.sublist(1)
          : null,
      metaImages: _dedupe(images),
      carouselImages: dedupedCarousel.isEmpty ? null : dedupedCarousel,
    );
  }

  Future<WebRecipeExtraction?> _extractTwitterData(
    String url,
    String? tweetId,
  ) async {
    try {
      var targetUrl = url;
      var id = tweetId;
      if (id == null) {
        targetUrl = await _resolveRedirectUrl(url);
        id = _videoIdFromUrl(targetUrl);
      }
      if (id == null || id.isEmpty) return null;

      final endpoints = <String>[
        'https://api.fxtwitter.com/status/$id',
        'https://api.vxtwitter.com/Twitter/status/$id',
        'https://cdn.syndication.twimg.com/tweet-result?id=$id&token=a',
      ];

      for (final endpoint in endpoints) {
        try {
          final raw = await _fetchJsonWithWebProxies(
            endpoint,
            timeout: const Duration(seconds: 8),
          );
          if (raw is Map) {
            final map = raw.map((k, v) => MapEntry(k.toString(), v));
            final parsed = parseTwitterApiPayload(url, map, tweetId: id);
            if (parsed != null &&
                ((parsed.pageText?.trim().isNotEmpty ?? false) ||
                    parsed.videoUrl != null)) {
              return parsed;
            }
          }
        } catch (e) {
          Logger.warn('WebRecipeExtractor: X API ($endpoint) failed: $e');
        }
      }
      return null;
    } catch (e) {
      Logger.warn('WebRecipeExtractor: _extractTwitterData failed: $e');
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? parseTwitterApiPayload(
    String sourceUrl,
    Map<String, dynamic> data, {
    String? tweetId,
  }) {
    String? text;
    String? author;
    String? videoUrl;
    final images = <String>[];
    var resolvedId = tweetId;

    // 1. FxTwitter format: {"code": 200, "tweet": {...}}
    final tweetNode = data['tweet'] is Map
        ? (data['tweet'] as Map).map((k, v) => MapEntry(k.toString(), v))
        : data;

    resolvedId ??=
        tweetNode['id']?.toString() ?? tweetNode['id_str']?.toString();

    final rawTextObj = tweetNode['raw_text'];
    final articleObj = tweetNode['article'];
    String? articleText;
    if (articleObj is Map) {
      final title = articleObj['title']?.toString().trim();
      final preview = articleObj['preview_text']?.toString().trim();
      final contentBlocks = articleObj['content'] is Map
          ? (articleObj['content'] as Map)['blocks']
          : null;
      final blockLines = <String>[];
      if (contentBlocks is List) {
        for (final b in contentBlocks) {
          if (b is Map && b['text'] != null) {
            final t = b['text'].toString().trim();
            if (t.isNotEmpty) blockLines.add(t);
          }
        }
      }
      articleText = [
        if (title != null && title.isNotEmpty) title,
        if (blockLines.isNotEmpty)
          blockLines.join('\n')
        else if (preview != null && preview.isNotEmpty)
          preview,
      ].join('\n\n');
    }

    String? noteTweetText;
    final noteTweet = tweetNode['note_tweet'];
    if (noteTweet is Map) {
      final results = noteTweet['note_tweet_results'];
      if (results is Map) {
        final resNode = results['result'];
        if (resNode is Map) {
          noteTweetText = resNode['text']?.toString();
        }
      }
    }

    text = _firstNonEmpty([
      articleText,
      noteTweetText,
      rawTextObj is Map ? rawTextObj['text']?.toString() : null,
      tweetNode['text']?.toString(),
      tweetNode['full_text']?.toString(),
    ]);

    // Author extraction (FxTwitter `author`, VxTwitter `user_name`, Syndication `user`)
    final authorObj = tweetNode['author'] ?? tweetNode['user'];
    if (authorObj is Map) {
      author = _firstNonEmpty([
        authorObj['name']?.toString(),
        authorObj['screen_name']?.toString(),
      ]);
    }
    author ??= _firstNonEmpty([
      tweetNode['user_name']?.toString(),
      tweetNode['user_screen_name']?.toString(),
    ]);

    // Media extraction: FxTwitter `media.videos` & `media.photos`
    final mediaObj = tweetNode['media'];
    if (mediaObj is Map) {
      final videos = mediaObj['videos'];
      if (videos is List && videos.isNotEmpty) {
        for (final v in videos) {
          if (v is Map) {
            videoUrl ??= v['url']?.toString().trim();
            final thumb = v['thumbnail_url']?.toString().trim();
            if (thumb != null && thumb.isNotEmpty) images.add(thumb);
          }
        }
      }
      final photos = mediaObj['photos'];
      if (photos is List) {
        for (final p in photos) {
          if (p is Map) {
            final u = p['url']?.toString().trim();
            if (u != null && u.isNotEmpty) images.add(u);
          }
        }
      }
    }

    // VxTwitter `media_extended`
    final mediaExtended = tweetNode['media_extended'];
    if (mediaExtended is List) {
      for (final m in mediaExtended) {
        if (m is Map) {
          final type = m['type']?.toString().toLowerCase();
          final u = m['url']?.toString().trim();
          final thumb = m['thumbnail_url']?.toString().trim();
          if (type == 'video' || type == 'gif') {
            videoUrl ??= u;
            if (thumb != null && thumb.isNotEmpty) images.add(thumb);
          } else if (u != null && u.isNotEmpty) {
            images.add(u);
          }
        }
      }
    }

    // Syndication `video.variants` and `mediaDetails`
    final synVideo = tweetNode['video'];
    if (synVideo is Map && synVideo['variants'] is List) {
      videoUrl ??= _bestMp4VariantUrl(synVideo['variants'] as List);
      final poster = synVideo['poster']?.toString().trim();
      if (poster != null && poster.isNotEmpty) images.add(poster);
    }

    final mediaDetails = tweetNode['mediaDetails'];
    if (mediaDetails is List) {
      for (final m in mediaDetails) {
        if (m is Map) {
          final thumb = m['media_url_https']?.toString().trim();
          if (thumb != null && thumb.isNotEmpty) images.add(thumb);
          final videoInfo = m['video_info'];
          if (videoInfo is Map && videoInfo['variants'] is List) {
            videoUrl ??= _bestMp4VariantUrl(videoInfo['variants'] as List);
          }
        }
      }
    }

    if (text == null && videoUrl == null && images.isEmpty) {
      return null;
    }

    final firstLine = text?.split('\n').first.trim();
    final title = firstLine != null && firstLine.isNotEmpty
        ? (firstLine.length > 100
              ? '${firstLine.substring(0, 100)}...'
              : firstLine)
        : (author != null ? 'Recipe by $author' : null);

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      pageText: text,
      videoPlatform: 'x',
      videoId: resolvedId,
      videoUrl: videoUrl,
      metaImages: _dedupe(images),
    );
  }

  String? _bestMp4VariantUrl(List<dynamic> variants) {
    String? bestUrl;
    var bestBitrate = -1;
    for (final v in variants) {
      if (v is! Map) continue;
      final contentType =
          (v['content_type'] ?? v['type'])?.toString().toLowerCase() ?? '';
      final url = (v['url'] ?? v['src'])?.toString().trim();
      if (url == null || url.isEmpty) continue;
      if (contentType.contains('mp4') || url.contains('.mp4')) {
        final bitrate =
            int.tryParse(v['bitrate']?.toString() ?? '') ?? 0;
        if (bitrate >= bestBitrate) {
          bestBitrate = bitrate;
          bestUrl = url;
        }
      }
    }
    return bestUrl;
  }

  Future<WebRecipeExtraction?> _extractRedditData(
    String url,
    String? postId,
  ) async {
    try {
      var targetUrl = url;
      if (url.contains('redd.it') ||
          url.contains('/s/') ||
          !url.contains('/comments/')) {
        targetUrl = await _resolveRedirectUrl(url);
      }

      final uri = Uri.tryParse(targetUrl);
      if (uri == null) return null;

      var cleanPath = uri.path.replaceAll(RegExp(r'\/+$'), '');
      if (!cleanPath.endsWith('.json')) {
        cleanPath = '$cleanPath.json';
      }
      final redditJsonUrl =
          'https://www.reddit.com$cleanPath?raw_json=1';
      final decoded = await _fetchJsonWithWebProxies(
        redditJsonUrl,
        nonWebHeaders: const {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) SleraRecipeBot/1.0',
          'Accept': 'application/json',
        },
      );

      if (decoded != null) {
        final parsed = parseRedditJsonPayload(
          url,
          decoded,
          postId: _videoIdFromUrl(targetUrl) ?? postId,
        );
        if (parsed != null) return parsed;
      }
      return null;
    } catch (e) {
      Logger.warn('WebRecipeExtractor: _extractRedditData failed: $e');
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? parseRedditJsonPayload(
    String sourceUrl,
    dynamic decodedJson, {
    String? postId,
  }) {
    if (decodedJson is! List || decodedJson.isEmpty) return null;

    final firstListing = decodedJson[0];
    final postChildren = firstListing is Map && firstListing['data'] is Map
        ? (firstListing['data'] as Map)['children']
        : null;
    if (postChildren is! List || postChildren.isEmpty) return null;

    final firstChild = postChildren.first;
    if (firstChild is! Map || firstChild['data'] is! Map) return null;
    var postData = (firstChild['data'] as Map).map(
      (k, v) => MapEntry(k.toString(), v),
    );

    // Handle crossposts where the video or selftext lives on the parent post
    Map<String, dynamic>? crosspostParent;
    if (postData['crosspost_parent_list'] is List &&
        (postData['crosspost_parent_list'] as List).isNotEmpty) {
      final firstParent = (postData['crosspost_parent_list'] as List).first;
      if (firstParent is Map) {
        crosspostParent = firstParent.map(
          (k, v) => MapEntry(k.toString(), v),
        );
      }
    }

    final resolvedId =
        postData['id']?.toString() ?? postId ?? _videoIdFromUrl(sourceUrl);
    final title = _cleanText(
      postData['title']?.toString() ?? crosspostParent?['title']?.toString(),
    );
    final author = _cleanText(postData['author']?.toString());
    final selftext = _firstNonEmpty([
      postData['selftext']?.toString(),
      crosspostParent?['selftext']?.toString(),
    ]);

    // Extract Reddit direct MP4 video stream URL
    String? extractRedditVideoFrom(Map<String, dynamic>? node) {
      if (node == null) return null;
      final secureMedia = node['secure_media'];
      final media = node['media'];
      final preview = node['preview'];
      final rv1 = secureMedia is Map ? secureMedia['reddit_video'] : null;
      final rv2 = media is Map ? media['reddit_video'] : null;
      final rv3 = preview is Map ? preview['reddit_video_preview'] : null;
      for (final rv in [rv1, rv2, rv3]) {
        if (rv is Map) {
          final fallback = rv['fallback_url']?.toString().trim();
          if (fallback != null && fallback.isNotEmpty) {
            return _decodeHtml(fallback);
          }
          final scrubber = rv['scrubber_media_url']?.toString().trim();
          if (scrubber != null && scrubber.isNotEmpty) {
            return _decodeHtml(scrubber);
          }
        }
      }
      final dest = node['url_overridden_by_dest']?.toString().trim();
      if (dest != null && dest.endsWith('.mp4')) {
        return _decodeHtml(dest);
      }
      return null;
    }

    final videoUrl =
        extractRedditVideoFrom(postData) ??
        extractRedditVideoFrom(crosspostParent);

    // Extract images (preview images, gallery media_metadata, thumbnail)
    final images = <String>[];
    void collectRedditImages(Map<String, dynamic>? node) {
      if (node == null) return;
      final preview = node['preview'];
      if (preview is Map && preview['images'] is List) {
        for (final img in preview['images'] as List) {
          if (img is Map && img['source'] is Map) {
            final u = (img['source'] as Map)['url']?.toString();
            if (u != null && u.startsWith('http')) {
              images.add(_decodeHtml(u));
            }
          }
        }
      }
      final mediaMeta = node['media_metadata'];
      if (mediaMeta is Map) {
        for (final entry in mediaMeta.values) {
          if (entry is Map && entry['s'] is Map) {
            final s = entry['s'] as Map;
            final u = (s['u'] ?? s['gif'])?.toString();
            if (u != null && u.startsWith('http')) {
              images.add(_decodeHtml(u));
            }
          }
        }
      }
      final thumb = node['thumbnail']?.toString();
      if (thumb != null && thumb.startsWith('http')) {
        images.add(_decodeHtml(thumb));
      }
    }

    collectRedditImages(postData);
    collectRedditImages(crosspostParent);

    // Extract comments (including OP comments and replies under AutoModerator)
    final commentTexts = <String>[];
    void visitCommentNodes(dynamic children, [int depth = 0]) {
      if (depth > 3 || children is! List) return;
      for (final child in children) {
        if (child is! Map || child['data'] is! Map) continue;
        final cData = child['data'] as Map;
        final cAuthor = cData['author']?.toString() ?? '';
        final body = cData['body']?.toString().trim() ?? '';
        final isAutoMod = cAuthor.toLowerCase() == 'automoderator';
        if (!isAutoMod &&
            body.isNotEmpty &&
            body != '[deleted]' &&
            body != '[removed]') {
          // Prioritize OP comments or comments with recipe length/detail
          if (cAuthor == author) {
            commentTexts.insert(0, body);
          } else {
            commentTexts.add(body);
          }
        }
        final replies = cData['replies'];
        if (replies is Map && replies['data'] is Map) {
          visitCommentNodes((replies['data'] as Map)['children'], depth + 1);
        }
      }
    }

    if (decodedJson.length > 1 && decodedJson[1] is Map) {
      final secondListing = decodedJson[1] as Map;
      if (secondListing['data'] is Map) {
        visitCommentNodes((secondListing['data'] as Map)['children']);
      }
    }

    final combinedParts = <String>[
      if (title != null && title.isNotEmpty) title,
      if (selftext != null && selftext.isNotEmpty) selftext,
      ...commentTexts.take(8),
    ];
    final fullText = combinedParts.join('\n\n').trim();

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      pageText: fullText.isEmpty ? null : fullText,
      videoPlatform: 'reddit',
      videoId: resolvedId,
      videoUrl: videoUrl,
      metaImages: _dedupe(images),
    );
  }

  Future<WebRecipeExtraction?> _extractFacebookData(
    String url,
    String? videoId,
  ) async {
    try {
      var targetUrl = url;
      if (url.contains('fb.watch') ||
          url.contains('fb.me') ||
          url.contains('/share/')) {
        targetUrl = await _resolveRedirectUrl(url);
      }
      final resolvedId = _videoIdFromUrl(targetUrl) ?? videoId;

      final userAgents = kIsWeb
          ? <String?>[null]
          : const <String?>[
              'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)',
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
            ];

      WebRecipeExtraction? bestExtraction;
      for (final ua in userAgents) {
        try {
          final html = await _fetchTextWithWebProxies(
            targetUrl,
            nonWebHeaders: ua == null
                ? null
                : {
                    'User-Agent': ua,
                    'Accept':
                        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
                    'Accept-Language': 'en-US,en;q=0.9,id;q=0.8',
                  },
          );
          if (html == null || html.trim().isEmpty) continue;
          final parsed = parseFacebookHtml(
            url,
            html,
            videoId: resolvedId,
          );
          if (parsed != null) {
            if (parsed.videoUrl != null &&
                (parsed.pageText?.trim().isNotEmpty ?? false)) {
              return parsed;
            }
            bestExtraction = _mergeExtractions(bestExtraction, parsed);
          }
        } catch (e) {
          Logger.warn('WebRecipeExtractor: Facebook fetch failed: $e');
        }
      }
      if (bestExtraction == null ||
          (bestExtraction.pageText?.trim().isEmpty ?? true)) {
        final jinaText = await _fetchJinaReaderText(targetUrl);
        if (jinaText != null) {
          bestExtraction = _mergeExtractions(
            bestExtraction,
            WebRecipeExtraction(
              sourceUrl: url,
              title: _extractJinaTitle(jinaText),
              pageText: jinaText,
              videoPlatform: 'facebook',
              videoId: resolvedId,
            ),
          );
        }
      }
      return bestExtraction;
    } catch (e) {
      Logger.warn('WebRecipeExtractor: _extractFacebookData failed: $e');
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? parseFacebookHtml(
    String sourceUrl,
    String html, {
    String? videoId,
  }) {
    if (html.trim().isEmpty) return null;

    String? videoUrl = _firstNonEmpty([
      _metaContent(html, 'og:video:secure_url'),
      _metaContent(html, 'og:video'),
      _metaContent(html, 'og:video:url'),
      _metaNameContent(html, 'twitter:player:stream'),
    ]);

    if (videoUrl == null) {
      for (final key in const [
        'browser_native_hd_url',
        'playable_url_quality_hd',
        'browser_native_sd_url',
        'playable_url',
        'hd_src_no_ratelimit',
        'hd_src',
        'sd_src_no_ratelimit',
        'sd_src',
      ]) {
        final match = RegExp(
          '"$key"\\s*:\\s*"(https?:[^"]+)"',
          caseSensitive: false,
        ).firstMatch(html);
        if (match != null) {
          final candidate = _decodeJsonEscapedString(match.group(1)!);
          if (candidate.startsWith('http')) {
            videoUrl = candidate;
            break;
          }
        }
      }
    }

    String? relayCaption;
    for (final pattern in [
      RegExp(
        r'"message"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"',
        caseSensitive: false,
      ),
      RegExp(
        r'"description"\s*:\s*\{\s*"text"\s*:\s*"((?:[^"\\]|\\.)+)"',
        caseSensitive: false,
      ),
    ]) {
      final m = pattern.firstMatch(html);
      if (m != null) {
        final decoded = _decodeJsonEscapedString(m.group(1)!).trim();
        if (decoded.length > (relayCaption?.length ?? 0)) {
          relayCaption = decoded;
        }
      }
    }

    String? author = _firstNonEmpty([
      _metaContent(html, 'article:author'),
      _metaNameContent(html, 'author'),
    ]);
    if (author == null) {
      final ownerMatch = RegExp(
        r'"owner"\s*:\s*\{[^{}]*"name"\s*:\s*"((?:[^"\\]|\\.)+)"',
        caseSensitive: false,
      ).firstMatch(html);
      if (ownerMatch != null) {
        author = _decodeJsonEscapedString(ownerMatch.group(1)!).trim();
      }
    }

    final rawMetaDesc = _firstNonEmpty([
      _metaContent(html, 'og:description'),
      _metaNameContent(html, 'description'),
      _metaNameContent(html, 'twitter:description'),
    ]);
    final metaDesc = _isSocialLoginBoilerplate(rawMetaDesc)
        ? null
        : rawMetaDesc;
    if (_isSocialLoginBoilerplate(relayCaption)) {
      relayCaption = null;
    }

    final rawTitle = _firstNonEmpty([
      _metaContent(html, 'og:title'),
      _metaNameContent(html, 'twitter:title'),
      _tagText(html, 'title'),
    ]);
    final isGenericFbTitle =
        rawTitle == null ||
        _isSocialLoginBoilerplate(rawTitle) ||
        RegExp(
          r'^(facebook|log in or sign up to view|watch|reel|video)$',
          caseSensitive: false,
        ).hasMatch(rawTitle.trim());

    final caption = _firstNonEmpty([
      relayCaption != null &&
              (metaDesc == null || relayCaption.length >= metaDesc.length)
          ? relayCaption
          : null,
      metaDesc,
      relayCaption,
      if (!isGenericFbTitle) rawTitle,
    ]);

    final images = _extractMetaImages(html, Uri.tryParse(sourceUrl));
    if (caption == null && videoUrl == null && images.isEmpty) {
      return null;
    }

    final title = !isGenericFbTitle
        ? rawTitle
        : (caption != null
              ? (caption.split('\n').first.length > 100
                    ? '${caption.split('\n').first.substring(0, 100)}...'
                    : caption.split('\n').first)
              : null);

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      pageText: caption,
      videoPlatform: 'facebook',
      videoId: videoId ?? _videoIdFromUrl(sourceUrl),
      videoUrl: videoUrl,
      metaImages: images,
    );
  }

  Future<WebRecipeExtraction?> _extractGenericVideoPlatformData(
    String url,
    String videoPlatform,
    String? videoId,
  ) async {
    try {
      var targetUrl = url;
      if (url.contains('pin.it') ||
          url.contains('xhslink.com') ||
          url.contains('b23.tv') ||
          url.contains('dai.ly')) {
        targetUrl = await _resolveRedirectUrl(url);
      }
      final resolvedId = _videoIdFromUrl(targetUrl) ?? videoId;

      // Try oEmbed / API for Vimeo / Dailymotion / Streamable first if applicable
      Map<String, dynamic>? oembedData;
      String? apiVideoUrl;
      if (videoPlatform == 'vimeo' || videoPlatform == 'dailymotion') {
        final oembedEndpoint = videoPlatform == 'vimeo'
            ? 'https://vimeo.com/api/oembed.json?url=${Uri.encodeComponent(targetUrl)}'
            : 'https://www.dailymotion.com/services/oembed?url=${Uri.encodeComponent(targetUrl)}&format=json';
        try {
          final raw = await _fetchJsonWithWebProxies(
            oembedEndpoint,
            timeout: const Duration(seconds: 8),
          );
          if (raw is Map) {
            oembedData = raw.map((k, v) => MapEntry(k.toString(), v));
          }
        } catch (_) {}
      } else if (videoPlatform == 'streamable') {
        final stMatch = RegExp(
          r'streamable\.com\/(?:e\/|o\/)?([A-Za-z0-9]+)',
          caseSensitive: false,
        ).firstMatch(targetUrl);
        final code = stMatch?.group(1);
        if (code != null && code.isNotEmpty) {
          try {
            final raw = await _fetchJsonWithWebProxies(
              'https://api.streamable.com/videos/$code',
              timeout: const Duration(seconds: 8),
            );
            if (raw is Map) {
              oembedData = raw.map((k, v) => MapEntry(k.toString(), v));
              final files = raw['files'];
              if (files is Map) {
                for (final k in const ['mp4-mobile', 'mp4', 'original']) {
                  final entry = files[k];
                  final rawUrl = entry is Map ? entry['url']?.toString().trim() : null;
                  if (rawUrl != null && rawUrl.isNotEmpty) {
                    apiVideoUrl = rawUrl.startsWith('//')
                        ? 'https:$rawUrl'
                        : rawUrl;
                    break;
                  }
                }
              }
            }
          } catch (_) {}
        }
      }

      final html = await _fetchTextWithWebProxies(targetUrl);

      final parsed = parseGenericVideoPlatformHtml(
        sourceUrl: url,
        videoPlatform: videoPlatform,
        videoId: resolvedId,
        html: html,
        oembedData: oembedData,
      );
      if (apiVideoUrl != null && parsed != null && parsed.videoUrl == null) {
        return _mergeExtractions(
          parsed,
          WebRecipeExtraction(
            sourceUrl: url,
            videoPlatform: videoPlatform,
            videoId: resolvedId,
            videoUrl: apiVideoUrl,
          ),
        );
      }
      return parsed;
    } catch (e) {
      Logger.warn(
        'WebRecipeExtractor: _extractGenericVideoPlatformData failed: $e',
      );
      return null;
    }
  }

  @visibleForTesting
  WebRecipeExtraction? parseGenericVideoPlatformHtml({
    required String sourceUrl,
    required String videoPlatform,
    String? videoId,
    String? html,
    Map<String, dynamic>? oembedData,
  }) {
    String? title = _cleanText(oembedData?['title']?.toString());
    String? author = _cleanText(oembedData?['author_name']?.toString());
    String? description = _cleanText(oembedData?['description']?.toString());
    String? videoUrl;
    String? transcript;
    Map<String, dynamic>? recipeJson;
    final images = <String>[
      if (oembedData?['thumbnail_url'] != null)
        oembedData!['thumbnail_url'].toString().trim(),
    ];

    if (html != null && html.trim().isNotEmpty) {
      final baseUri = Uri.tryParse(sourceUrl);
      recipeJson = _extractStructuredRecipeData(html, title: title);
      final videoObj = _extractVideoObjectJsonLd(html);
      if (videoObj != null) {
        title ??= _cleanText(videoObj['name']?.toString());
        description ??= _cleanText(videoObj['description']?.toString());
        transcript ??= _cleanText(videoObj['transcript']?.toString());
        videoUrl ??= _firstNonEmpty([
          videoObj['contentUrl']?.toString(),
          videoObj['embedUrl']?.toString(),
        ]);
        author ??= _schemaAuthor(videoObj);
        final thumb = _imageEvidenceFrom(videoObj['thumbnailUrl']);
        if (thumb is String) {
          images.add(thumb);
        } else if (thumb is List) {
          images.addAll(thumb.map((e) => e.toString()));
        }
      }

      title ??= _firstNonEmpty([
        _metaContent(html, 'og:title'),
        _metaNameContent(html, 'twitter:title'),
        _tagText(html, 'title'),
      ]);
      author ??= _firstNonEmpty([
        _metaContent(html, 'article:author'),
        _metaNameContent(html, 'author'),
        _schemaAuthor(recipeJson),
      ]);
      description ??= _firstNonEmpty([
        _metaContent(html, 'og:description'),
        _metaNameContent(html, 'description'),
        _metaNameContent(html, 'twitter:description'),
        _extractRecipeRegionText(html),
      ]);
      videoUrl ??= _extractVideoUrlFromHtml(html, baseUri);
      images.addAll(_extractMetaImages(html, baseUri));
    }

    if (title == null &&
        description == null &&
        videoUrl == null &&
        recipeJson == null &&
        images.isEmpty) {
      return null;
    }

    return WebRecipeExtraction(
      sourceUrl: sourceUrl,
      title: title,
      author: author,
      recipeJson: recipeJson,
      pageText: description,
      videoPlatform: videoPlatform,
      videoId: videoId,
      videoUrl: videoUrl,
      transcript: transcript,
      metaImages: _dedupe(images),
    );
  }

  Map<String, dynamic>? _extractVideoObjectJsonLd(String html) {
    final matches = RegExp(
      r'''<script[^>]+type=["']application/ld\+json["'][^>]*>(.*?)<\/script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    Map<String, dynamic>? findVideoNode(dynamic node, [int depth = 0]) {
      if (depth > 25 || node == null) return null;
      if (node is List) {
        for (final item in node) {
          final found = findVideoNode(item, depth + 1);
          if (found != null) return found;
        }
        return null;
      }
      if (node is Map) {
        final map = node.map((k, v) => MapEntry(k.toString(), v));
        final type = map['@type'];
        final isVideo =
            (type is String && type.toLowerCase().contains('videoobject')) ||
            (type is List &&
                type.any(
                  (t) => t.toString().toLowerCase().contains('videoobject'),
                ));
        if (isVideo) return map;
        for (final value in map.values) {
          final found = findVideoNode(value, depth + 1);
          if (found != null) return found;
        }
      }
      return null;
    }

    for (final match in matches) {
      final decoded = _tryDecodeJson(_cleanJsonScript(match.group(1) ?? ''));
      final videoNode = findVideoNode(decoded);
      if (videoNode != null) return videoNode;
    }
    return null;
  }

  String? _extractVideoUrlFromHtml(String html, Uri? baseUri) {
    final metaVideo = _firstNonEmpty([
      _metaContent(html, 'og:video:secure_url'),
      _metaContent(html, 'og:video:url'),
      _metaContent(html, 'og:video'),
      _metaNameContent(html, 'twitter:player:stream'),
    ]);
    if (metaVideo != null) {
      final resolved = _resolveUrl(metaVideo, baseUri);
      if (resolved != null && _looksLikeDirectVideoStreamUrl(resolved)) {
        return resolved;
      }
    }

    final videoObj = _extractVideoObjectJsonLd(html);
    final contentUrl = videoObj?['contentUrl']?.toString().trim();
    if (contentUrl != null && contentUrl.isNotEmpty) {
      final resolved = _resolveUrl(contentUrl, baseUri);
      if (resolved != null) return resolved;
    }

    // Pinterest / Xiaohongshu / generic embedded JSON stream patterns
    for (final pattern in [
      RegExp(
        r'"(?:contentUrl|video_url|playable_url|masterUrl|playAddr)"\s*:\s*"(https?:[^"]+)"',
        caseSensitive: false,
      ),
      RegExp(
        r'<video[^>]+src=["\x27](https?:[^"\x27]+)["\x27]',
        caseSensitive: false,
      ),
      RegExp(
        r'<source[^>]+src=["\x27](https?:[^"\x27]+\.mp4[^"\x27]*)["\x27]',
        caseSensitive: false,
      ),
    ]) {
      final match = pattern.firstMatch(html);
      if (match != null) {
        final decoded = _decodeJsonEscapedString(match.group(1)!);
        if (decoded.startsWith('http')) return decoded;
      }
    }

    return null;
  }

  bool _looksLikeDirectVideoStreamUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.mp4') ||
        lower.contains('.m3u8') ||
        lower.contains('.webm') ||
        lower.contains('.mov') ||
        lower.contains('video.twimg.com') ||
        lower.contains('v.redd.it') ||
        lower.contains('cdninstagram.com') ||
        lower.contains('fbcdn.net') ||
        lower.contains('tikwm.com') ||
        lower.contains('tiktokcdn') ||
        lower.contains('pinimg.com/videos') ||
        lower.contains('xhscdn.com');
  }

  String _decodeJsonEscapedString(String raw) {
    try {
      final decoded = json.decode('"$raw"');
      if (decoded is String) return _decodeHtml(decoded);
    } catch (_) {}
    return _decodeHtml(
      raw
          .replaceAll(r'\"', '"')
          .replaceAll(r'\/', '/')
          .replaceAll(r'\\', r'\')
          .replaceAll(r'\n', '\n')
          .replaceAll(r'\r', '\r')
          .replaceAll(r'\t', '\t')
          .replaceAllMapped(RegExp(r'\\u([0-9a-fA-F]{4})'), (m) {
            final code = int.tryParse(m.group(1)!, radix: 16);
            return code != null ? String.fromCharCode(code) : m.group(0)!;
          }),
    );
  }

  Future<String?> _fetchJinaReaderText(String targetUrl) async {
    try {
      final response = await _dio.get<String>(
        'https://r.jina.ai/$targetUrl',
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 12),
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      final body = response.data?.trim();
      if (response.statusCode == 200 &&
          body != null &&
          body.length >= 60 &&
          !_isSocialLoginBoilerplate(body) &&
          !body.toLowerCase().contains('target url returned error')) {
        return body;
      }
    } catch (e) {
      Logger.warn('WebRecipeExtractor: Jina reader fallback failed: $e');
    }
    return null;
  }

  String? _extractJinaTitle(String text) {
    final titleMatch = RegExp(
      r'^Title:\s*(.+)$',
      multiLine: true,
    ).firstMatch(text);
    final raw = titleMatch?.group(1)?.trim();
    return (raw != null && raw.isNotEmpty) ? raw : null;
  }

  String? _extractEmbeddedYouTubeFromHtml(String html, Uri? baseUri) {
    final iframeMatches = RegExp(
      r'''<iframe[^>]+(?:src|data-src|data-lazy-src)=["']([^"']+)["']''',
      caseSensitive: false,
    ).allMatches(html);
    for (final m in iframeMatches) {
      final resolved = _resolveUrl(m.group(1), baseUri);
      if (resolved == null) continue;
      if (resolved.toLowerCase().contains('youtube')) {
        final id = extractVideoIdFromUrl(resolved);
        if (id != null && id.isNotEmpty) {
          return 'https://www.youtube.com/watch?v=$id';
        }
      }
    }
    return null;
  }

  WebRecipeExtraction _mergeExtractions(
    WebRecipeExtraction? a,
    WebRecipeExtraction b,
  ) {
    if (a == null) return b;
    final mergedAdditionalVideos = _dedupe([
      ...?a.additionalVideoUrls,
      ...?b.additionalVideoUrls,
    ]);
    final mergedCarousel = _dedupe([
      ...?a.carouselImages,
      ...?b.carouselImages,
    ]);
    return WebRecipeExtraction(
      sourceUrl: b.sourceUrl,
      title: _firstNonEmpty([a.title, b.title]),
      author: _firstNonEmpty([a.author, b.author]),
      recipeJson: a.recipeJson ?? b.recipeJson,
      pageText:
          (b.pageText?.length ?? 0) > (a.pageText?.length ?? 0)
          ? b.pageText
          : a.pageText,
      videoPlatform: b.videoPlatform ?? a.videoPlatform,
      videoId: b.videoId ?? a.videoId,
      videoUrl: _firstNonEmpty([a.videoUrl, b.videoUrl]),
      additionalVideoUrls: mergedAdditionalVideos.isEmpty
          ? null
          : mergedAdditionalVideos,
      embeddedYouTubeUrl: _firstNonEmpty([
        a.embeddedYouTubeUrl,
        b.embeddedYouTubeUrl,
      ]),
      outboundUrl: _firstNonEmpty([a.outboundUrl, b.outboundUrl]),
      transcript: _firstNonEmpty([a.transcript, b.transcript]),
      metaImages: _dedupe([...?a.metaImages, ...?b.metaImages]),
      carouselImages: mergedCarousel.isEmpty ? null : mergedCarousel,
      pageImages: a.pageImages ?? b.pageImages,
    );
  }
}
