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
    this.isDeterministicSchemaOrg = false,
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
  final bool isDeterministicSchemaOrg;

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
  WebRecipeExtractor(this._dio, {this.isWebOverride});

  final Dio _dio;
  final bool? isWebOverride;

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
        return WebRecipeExtraction(
          sourceUrl: url,
          videoPlatform: videoPlatformForUrl(url),
          videoId: _videoIdFromUrl(url),
        );
      }

      // On Flutter Web, direct browser GET requests to third-party recipe blogs
      // trigger CORS console errors before the backend `schemaOnly` lookup runs.
      if (isWebOverride ?? kIsWeb) {
        return null;
      }

      final candidateUrls = <String>[url];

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
        return null;
      }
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
    final structured = _extractStructuredRecipeResult(html, title: title);
    final recipeJson = structured?.recipeJson;
    final isDeterministicSchemaOrg = structured?.isDeterministicSchemaOrg ?? false;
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
      'deterministic=$isDeterministicSchemaOrg, '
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
      isDeterministicSchemaOrg: isDeterministicSchemaOrg,
    );
  }

  ({Map<String, dynamic> recipeJson, bool isDeterministicSchemaOrg})?
  _extractStructuredRecipeResult(String html, {String? title}) {
    final jsonLd = _extractRecipeJsonLd(html);
    if (jsonLd != null) {
      return (recipeJson: jsonLd, isDeterministicSchemaOrg: true);
    }

    final appSchemaJson = _extractApplicationJsonRecipe(
      html,
      includeHeuristicFallback: false,
    );
    if (appSchemaJson != null) {
      return (recipeJson: appSchemaJson, isDeterministicSchemaOrg: true);
    }

    final microdata = _extractMicrodataRecipe(html, title: title);
    if (microdata != null) {
      return (recipeJson: microdata, isDeterministicSchemaOrg: true);
    }

    final appHeuristicJson = _extractApplicationJsonRecipe(
      html,
      includeHeuristicFallback: true,
    );
    if (appHeuristicJson != null) {
      return (recipeJson: appHeuristicJson, isDeterministicSchemaOrg: false);
    }

    final headingFallback = _extractHeadingRecipe(html, title: title);
    if (headingFallback != null) {
      return (recipeJson: headingFallback, isDeterministicSchemaOrg: false);
    }

    return null;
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

  Map<String, dynamic>? _extractApplicationJsonRecipe(
    String html, {
    bool includeHeuristicFallback = true,
  }) {
    final scripts = RegExp(
      r'''<script[^>]*(?:type=["']application\/json["']|id=["']__(?:NEXT|NUXT)_DATA__["'])[^>]*>(.*?)<\/script>''',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(html);

    for (final match in scripts) {
      final raw = _cleanJsonScript(match.group(1) ?? '');
      final decoded = _tryDecodeJson(raw);
      final recipe =
          _findRecipeNode(decoded) ??
          (includeHeuristicFallback ? _findRecipeLikeMap(decoded) : null);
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
      final recipe =
          _findRecipeNode(decoded) ??
          (includeHeuristicFallback ? _findRecipeLikeMap(decoded) : null);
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
      r'(?:x\.com|twitter\.com)\/(?:[\w.]+\/status(?:es)?|i\/web\/status|i\/status)\/(\d+)',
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
        lower.contains('.mov');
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

}
