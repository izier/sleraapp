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

      if (_isVideoOnlyHost(sourceUri.host)) {
        final videoPlatform = _videoPlatformFor(sourceUri.host);
        final videoId = _videoIdFromUrl(url);

        if (videoPlatform == 'youtube' && videoId != null) {
          final ytData = await _extractYouTubeData(url, videoId);
          if (ytData != null) {
            return ytData;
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

      if (html == null || html.trim().isEmpty) return null;
      return extractFromHtml(url, html);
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

  bool _isVideoOnlyHost(String host) {
    final lower = host.toLowerCase();
    return lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('tiktok.com') ||
        lower.contains('instagram.com') ||
        lower.contains('facebook.com') ||
        lower.contains('fb.watch') ||
        lower.contains('x.com') ||
        lower.contains('twitter.com');
  }

  String? _videoPlatformFor(String host) {
    final lower = host.toLowerCase();
    if (lower.contains('youtube') || lower.contains('youtu.be')) {
      return 'youtube';
    }
    if (lower.contains('tiktok')) return 'tiktok';
    if (lower.contains('instagram')) return 'instagram';
    if (lower.contains('facebook') || lower.contains('fb.watch')) {
      return 'facebook';
    }
    if (lower.contains('x.com') || lower.contains('twitter')) return 'x';
    return null;
  }

  String? _videoIdFromUrl(String url) {
    final youtube = RegExp(
      r'(?:youtube\.com\/(?:watch\?v=|embed\/|v\/|shorts\/)|youtu\.be\/)([^?&#\s]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (youtube != null) return youtube.group(1);

    final tiktok = RegExp(
      r'(?:tiktok\.com\/@[\w.-]+\/video\/|vm\.tiktok\.com\/|vt\.tiktok\.com\/)([^?&#\s\/]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (tiktok != null) return tiktok.group(1);

    final instagram = RegExp(
      r'(?:instagram\.com\/(?:reel|reels|p)\/)([^?&#\s\/]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (instagram != null) return instagram.group(1);

    return null;
  }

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
}
