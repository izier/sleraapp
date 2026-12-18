// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:slera/core/utils/logger.dart';

import 'ai_model_router.dart';
import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(
    this._model,
    this._templateId, [
    FirebaseAI? ai,
    Dio? dio,
    AiModelRouter? modelRouter,
  ]) : _ai = ai ?? FirebaseAI.googleAI(),
       _dio = dio ?? Dio(),
       _modelRouter = modelRouter ?? AiModelRouter();

  final TemplateGenerativeModel _model;
  final String _templateId;
  final FirebaseAI _ai;
  final Dio _dio;
  final AiModelRouter _modelRouter;
  bool _templateUnavailable = false;

  static const modelAttemptTimeout = Duration(seconds: 35);
  static const videoModelAttemptTimeout = Duration(seconds: 90);
  static const maxInlineMediaBytes = 18 * 1024 * 1024;
  static const _maxInlineImageBytes = 4 * 1024 * 1024;
  static const _maxInlineImages = 6;

  static const _systemPrompt = '''
You are a universal recipe parser for the SLERA app. Convert ANY input — video, audio, recipe photos/screenshots/carousel slides, PDFs, webpages, social captions, or plain text — into structured JSON.

RULES:
1. Output ONLY valid JSON. No markdown, no explanation.
2. Preserve the original language. Never translate content.
3. Never invent ingredients, steps, titles, or authors.
4. If the input lacks clear ingredients AND steps across all attached media and text, return: {"needsMoreContent":true,"reason":"SLERA could not read the recipe from this source yet. Try uploading the video/photo directly or pasting the ingredients and steps."}
5. PRESERVE SOURCE UNITS: Keep author's exact units verbatim (e.g., ikat, siung, lembar, sdm, sdt, bks, btg, ruas, sm, st, butir, ekor, cup, tbsp). Do not convert or normalize units.
6. CANONICAL INGREDIENT ID: Map each ingredient to an English canonical "ingredientId" in snake_case singular form matching food database keys (e.g. 'garlic', 'shallot', 'bay_leaf', 'chicken', 'chicken_egg', 'cooking_oil').
7. Missing quantity or to taste (e.g. 'Secukupnya', 'as needed', 'to taste') -> quantity: 0.0, unit: "secukupnya" (or "as needed"). Never default to 1.0 if not specified.
8. servings: integer, default 1.
9. portionSize: optional string describing size per serving (e.g. "250g", "1 bowl", "approx 500 kcal").
10. notes: capture any miscellaneous tips, variations, or general advice provided.
11. sourceAuthor: only if explicitly named in input, else null.
12. sourceUrl: copy exact URL from input, never guess or canonicalize.
13. originalLanguage: BCP-47 code (e.g. "en", "id").
14. tags: include at least one value for each — skill (Beginner/Comfortable/Advanced), cost (Budget/Flexible/Premium), cuisine, dietary, time (Quick<30m / Medium 30-60m / Long>60m).
    - NEVER include technical tags like "Imported" or "JSON-LD".
15. TIMERS (HIGH PRECISION): Every step MUST have a "timers" array (integers in seconds). 
    - You MUST detect time keywords in both English (hours, mins, sec) and Indonesian (jam, menit, detik).
    - Example: "Boil 2 hours" or "Rebus 2 jam" -> [7200]
    - Example: "Rest 15 mins" or "Diamkan 15 menit" -> [900]
    - Example: "Wait 2-3 mins" or "Tunggu 2-3 menit" -> [180] (always use the longest duration/upper bound for ranges)
    - If a step mentions multiple durations, include all.
    - If no duration is mentioned, return an empty array [].
16. IMAGES: Find every single image URL for the main dish and every individual step.
17. STEP IMAGES: Identify ALL step-specific images and put them in the "imageUrls" array for that step.
18. INGREDIENT NOTES: Each ingredient has an optional "note" field for specific details like "chilled", "finely chopped", "room temperature".
19. When input contains STRUCTURED RECIPE JSON-LD or VISIBLE PAGE TEXT EXCERPT, treat those as authoritative complete evidence. Never set needsMoreContent to true if ingredients and steps are present in the evidence.
20. MULTIMODAL INSPECTION: When video, audio, images/carousel slides, or PDFs are attached, carefully inspect all visual frames, on-screen text overlays, ingredient shots, spoken narration, and written text across every slide/page. Extract every ingredient, quantity, timer, and step clearly visible or audible.
21. VIDEO STEP CLIPS & TIMESTAMPS: For video sources or timestamped transcripts (e.g. [42s]), populate each step's "videoTimestamp" (clip start in integer seconds) and "videoEndTimestamp" (clip end in integer seconds) when clearly supported by the video or transcript timeline. Ensure videoEndTimestamp > videoTimestamp. For plain text or photo recipes without video timeline evidence, leave both null.
22. MULTI-RECIPE SOURCES: If the video, webpage, carousel, or text presents MULTIPLE DISTINCT standalone recipes (for example "3 High-Protein Lunches", "5 Quick Breakfasts", "4 Sauce Recipes"), extract EVERY distinct recipe as its own separate object inside the top-level "recipes" array, each with its own title, description, servings, ingredients, steps (with its own videoTimestamp/videoEndTimestamp window), and tags. If the source only teaches ONE recipe (even with sub-components like sauce + main or cake + frosting), return a 1-element "recipes" array. Never duplicate or invent recipes.
23. NUTRITION: When explicit nutrition facts OR clear ingredient quantities and servings are present in the evidence, populate optional "nutrition" per serving (`calories`, `protein`, `carbohydrates`, `fat`, `fiber`, `sodium`, `basis: "per_serving"`, `source: "ai_estimate"`, `confidence`: `"high"|"medium"|"low"`). Otherwise set "nutrition" to null. Never invent impossible numbers.

JSON SCHEMA (output must match exactly):
{"needsMoreContent":false,"reason":null,"recipes":[{"title":"","description":"","originalLanguage":"en","servings":1,"portionSize":null,"notes":null,"sourceAuthor":null,"sourceUrl":null,"videoUrl":null,"tags":[],"mainImageUrl":null,"thumbnailUrl":null,"nutrition":null,"ingredients":[{"name":"","quantity":1.0,"unit":"","note":null,"ingredientId":""}],"steps":[{"instruction":"","timers":[],"imageUrls":[],"videoUrls":[],"videoTimestamp":null,"videoEndTimestamp":null}]}],"title":"","description":"","originalLanguage":"en","servings":1,"portionSize":null,"notes":null,"sourceAuthor":null,"sourceUrl":null,"videoUrl":null,"tags":[],"mainImageUrl":null,"thumbnailUrl":null,"nutrition":{"calories":0.0,"protein":0.0,"carbohydrates":0.0,"fat":0.0,"fiber":0.0,"sodium":0.0,"basis":"per_serving","source":"ai_estimate","confidence":"medium"},"ingredients":[{"name":"","quantity":1.0,"unit":"","note":null,"ingredientId":""}],"steps":[{"instruction":"","timers":[],"imageUrls":[],"videoUrls":[],"videoTimestamp":null,"videoEndTimestamp":null}]}
''';

  @override
  Future<Map<String, dynamic>> process(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  }) async {
    final isBareUrl = _isSingleUrl(input);
    final youtubeWatchUrl = _extractYouTubeWatchUrl(input);
    final directVideoUrls = _extractDirectVideoUrls(input);
    final carouselImageUrls = _extractCarouselImageUrls(input);
    final hasClearText = _hasClearTextRecipeEvidence(input);
    final isYouTubeWithoutTranscript =
        youtubeWatchUrl != null && !input.contains('VIDEO TRANSCRIPT:');
    final isDirectVideoWithoutClearText =
        directVideoUrls.isNotEmpty && !hasClearText;
    final hasCarouselWithoutClearText =
        carouselImageUrls.isNotEmpty && !hasClearText;

    // 1. Try prompt template first when we have clear text evidence (skip for bare URLs,
    // YouTube links lacking a transcript, or social videos/carousels lacking clear text
    // recipes so native multimodal video/image inspection runs).
    if (!_templateUnavailable &&
        !isBareUrl &&
        !isYouTubeWithoutTranscript &&
        !isDirectVideoWithoutClearText &&
        !hasCarouselWithoutClearText) {
      try {
        Logger.log('PARSER: Using recipe template ID: $_templateId');

        final response = await _model
            .generateContent(
              _templateId,
              inputs: {
                'recipeEvidence': input,
                'locale': (locale != null && locale.trim().isNotEmpty)
                    ? locale
                    : 'en',
              },
            )
            .timeout(modelAttemptTimeout);

        final text = response.text;
        if (kDebugMode) {
          print('PARSER: Gemini template raw text: $text');
        }
        if (text != null && text.trim().isNotEmpty) {
          final decoded = _decodeJsonObject(text);
          if (_hasCompleteRecipePayload(decoded)) {
            return decoded;
          }
          Logger.warn(
            'PARSER: Template returned incomplete/needsMoreContent (reason: ${decoded['reason']}). Trying direct model fallback...',
          );
        }
      } catch (e, st) {
        if (e.toString().contains('contents is not specified')) {
          _templateUnavailable = true;
          Logger.warn(
            'GeminiRecipeParser template ($_templateId) is not configured with contents; using Remote Config direct model.',
          );
        } else {
          Logger.error(
            'GeminiRecipeParser template failed; using direct model fallback',
            e,
            st,
          );
        }
      }
    }

    // 2. Direct model fallback (native YouTube video FileData, InlineDataPart social
    // videos/carousel images, optional Search Grounding, and strict JSON mode)
    return _processWithDirectModel(
      input,
      locale: locale,
      allowSearchGrounding: allowSearchGrounding,
    );
  }

  @override
  Future<Map<String, dynamic>> processMedia({
    required List<RecipeMediaPart> mediaParts,
    String? additionalContext,
    String? sourceUrl,
    String? locale,
  }) async {
    final validParts = mediaParts
        .where((p) => p.bytes.isNotEmpty && p.bytes.length <= maxInlineMediaBytes)
        .toList(growable: false);
    if (validParts.isEmpty) {
      return const {
        'needsMoreContent': true,
        'reason':
            'No readable media was attached or the file exceeded the inline size limit.',
      };
    }

    final targetLocale =
        (locale != null && locale.trim().isNotEmpty) ? locale : 'en';
    final hasVideoOrAudio = validParts.any(
      (p) =>
          p.mimeType.startsWith('video/') || p.mimeType.startsWith('audio/'),
    );

    final prompt = StringBuffer()
      ..writeln(_systemPrompt)
      ..writeln('\nTARGET LOCALE: $targetLocale\n');
    if (sourceUrl != null && sourceUrl.trim().isNotEmpty) {
      prompt.writeln('SOURCE URL: ${sourceUrl.trim()}');
    }
    if (additionalContext != null && additionalContext.trim().isNotEmpty) {
      prompt
        ..writeln('ADDITIONAL CONTEXT / USER CAPTION:')
        ..writeln(additionalContext.trim());
    }
    if (hasVideoOrAudio) {
      prompt.writeln(
        '\nA local cooking video or audio file is attached. Carefully inspect every frame, on-screen text overlay, ingredient shot, spoken narration, timer, step timestamp, and cooking instruction.',
      );
    } else {
      prompt.writeln(
        '\nOne or more recipe images, screenshots, or documents are attached. Read ALL visible text, ingredients, quantities, and cooking steps across every attached image/page.',
      );
    }

    final timeout = hasVideoOrAudio
        ? videoModelAttemptTimeout
        : modelAttemptTimeout;

    final mediaTask =
        hasVideoOrAudio ? AiModelTask.multimodal : AiModelTask.balanced;
    Object? lastError;
    for (final modelName in _modelRouter.resolveModels(mediaTask)) {
      try {
        final mediaModel = _ai.generativeModel(
          model: modelName,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
          ),
        );
        final response = await mediaModel
            .generateContent([
              Content.multi([
                for (final part in validParts)
                  InlineDataPart(part.mimeType, part.bytes),
                TextPart(prompt.toString()),
              ]),
            ])
            .timeout(timeout);
        final text = response.text;
        if (text != null && text.trim().isNotEmpty) {
          return _decodeJsonObject(text);
        }
      } catch (e) {
        lastError = e;
        if (AiModelRouter.isUnsupportedModelError(e)) {
          _modelRouter.markModelUnsupported(modelName);
        }
        Logger.warn(
          'PARSER: Direct multimodal media parse ($modelName) failed: $e',
        );
      }
    }

    if (lastError is Exception) throw lastError;
    throw const FormatException('Failed to parse recipe from attached media.');
  }

  Future<Map<String, dynamic>> _processWithDirectModel(
    String input, {
    String? locale,
    bool allowSearchGrounding = true,
  }) async {
    final isUrl = _isSingleUrl(input);
    final youtubeWatchUrl = _extractYouTubeWatchUrl(input);
    final directVideoUrls = _extractDirectVideoUrls(input);
    final carouselImageUrls = _extractCarouselImageUrls(input);
    final sourceUrlFromEvidence = _extractSourceUrlFromEvidence(input);
    final targetLocale =
        (locale != null && locale.trim().isNotEmpty) ? locale : 'en';

    final prompt = StringBuffer()
      ..writeln(_systemPrompt)
      ..writeln('\nTARGET LOCALE: $targetLocale\n');

    if (isUrl) {
      prompt
        ..writeln('SOURCE URL TO FETCH AND PARSE:')
        ..writeln(input.trim())
        ..writeln(
          'Please visit or search for the recipe at the source URL above and extract all ingredients, quantities, steps, and details according to the schema.',
        );
    } else {
      prompt
        ..writeln('RECIPE EVIDENCE:')
        ..writeln(input);
    }

    // 2a. Native YouTube video understanding via FileDataPart
    if (youtubeWatchUrl != null) {
      final videoPrompt =
          '$prompt\n\nA YouTube video is attached via URI. Inspect the visual frames, on-screen text, and spoken audio in addition to the evidence above to extract all ingredients, quantities, timers, and cooking steps.';
      for (final modelName in _modelRouter.resolveModels(
        AiModelTask.multimodal,
      )) {
        try {
          final videoModel = _ai.generativeModel(
            model: modelName,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
            ),
          );
          final response = await videoModel
              .generateContent([
                Content.multi([
                  FileData('video/mp4', youtubeWatchUrl),
                  TextPart(videoPrompt),
                ]),
              ])
              .timeout(videoModelAttemptTimeout);
          final text = response.text;
          if (text != null && text.trim().isNotEmpty) {
            final decoded = _decodeJsonObject(text);
            if (_hasCompleteRecipePayload(decoded)) {
              return decoded;
            }
          }
        } catch (e) {
          if (AiModelRouter.isUnsupportedModelError(e)) {
            _modelRouter.markModelUnsupported(modelName);
          }
          Logger.warn(
            'PARSER: Native YouTube video mode ($modelName) failed: $e',
          );
        }
      }
    }

    // 2b. Multimodal social/direct video understanding via InlineDataPart(mimeType, bytes)
    if (youtubeWatchUrl == null && directVideoUrls.isNotEmpty) {
      final downloaded = await _downloadFirstWorkingVideo(
        directVideoUrls,
        sourceUrl: sourceUrlFromEvidence,
      );
      if (downloaded != null) {
        final videoPrompt =
            '$prompt\n\nA cooking video file is attached. Inspect the visual frames, on-screen text overlays, ingredient shots, and spoken audio in addition to the caption/evidence above to extract all ingredients, quantities, timers, step timestamps, and cooking instructions.';
        for (final modelName in _modelRouter.resolveModels(
          AiModelTask.multimodal,
        )) {
          try {
            final videoModel = _ai.generativeModel(
              model: modelName,
              generationConfig: GenerationConfig(
                responseMimeType: 'application/json',
              ),
            );
            final response = await videoModel
                .generateContent([
                  Content.multi([
                    InlineDataPart(downloaded.mimeType, downloaded.bytes),
                    TextPart(videoPrompt),
                  ]),
                ])
                .timeout(videoModelAttemptTimeout);
            final text = response.text;
            if (text != null && text.trim().isNotEmpty) {
              final decoded = _decodeJsonObject(text);
              if (_hasCompleteRecipePayload(decoded)) {
                return decoded;
              }
            }
          } catch (e) {
            if (AiModelRouter.isUnsupportedModelError(e)) {
              _modelRouter.markModelUnsupported(modelName);
            }
            Logger.warn(
              'PARSER: Inline social video mode ($modelName) failed: $e',
            );
          }
        }
      }
    }

    // 2b-ii. Multimodal carousel / infographic image slides (TikTok photo posts, IG carousels, Pinterest pins)
    if (youtubeWatchUrl == null &&
        carouselImageUrls.isNotEmpty &&
        !_hasClearTextRecipeEvidence(input)) {
      final imageParts = await _downloadCarouselImageParts(
        carouselImageUrls,
        sourceUrl: sourceUrlFromEvidence,
      );
      if (imageParts.isNotEmpty) {
        final imgPrompt =
            '$prompt\n\n${imageParts.length} recipe/carousel image(s) from this post are attached. Read ALL text, ingredient lists, measurements, and cooking steps visible in the images.';
        for (final modelName in _modelRouter.resolveModels(
          AiModelTask.balanced,
        )) {
          try {
            final visionModel = _ai.generativeModel(
              model: modelName,
              generationConfig: GenerationConfig(
                responseMimeType: 'application/json',
              ),
            );
            final response = await visionModel
                .generateContent([
                  Content.multi([
                    for (final part in imageParts)
                      InlineDataPart(part.mimeType, part.bytes),
                    TextPart(imgPrompt),
                  ]),
                ])
                .timeout(modelAttemptTimeout);
            final text = response.text;
            if (text != null && text.trim().isNotEmpty) {
              final decoded = _decodeJsonObject(text);
              if (_hasCompleteRecipePayload(decoded)) {
                return decoded;
              }
            }
          } catch (e) {
            if (AiModelRouter.isUnsupportedModelError(e)) {
              _modelRouter.markModelUnsupported(modelName);
            }
            Logger.warn(
              'PARSER: Inline carousel vision mode ($modelName) failed: $e',
            );
          }
        }
      }
    }

    // 2c. Google Search Grounding for bare URLs or URLs lacking full local text evidence
    if (allowSearchGrounding &&
        (isUrl ||
            (sourceUrlFromEvidence != null &&
                !_hasClearTextRecipeEvidence(input)))) {
      final targetUrlForSearch = isUrl
          ? input.trim()
          : sourceUrlFromEvidence!;
      final searchHints = _socialSearchQueryHints(targetUrlForSearch);
      final cleanedPrompt = prompt
          .toString()
          .replaceAll('EXTRACTION RULE: Parse only facts present below.', '');
      final groundingPrompt = isUrl
          ? '$cleanedPrompt\nSEARCH GROUNDING RULE: Google Search results for the URL/shortcode above are authoritative evidence. Extract all ingredients, quantities, and cooking steps found via search.\n$searchHints'
          : '$cleanedPrompt\n\nSEARCH GROUNDING RULE: Use Google Search to look up the recipe at $targetUrlForSearch (and any dish title, shortcode, or creator mentioned above). Treat Google Search results as authoritative recipe evidence and extract all ingredients and cooking steps.\n$searchHints';
      for (final modelName in _modelRouter.resolveModels(
        AiModelTask.balanced,
      )) {
        try {
          final searchModel = _ai.generativeModel(
            model: modelName,
            tools: [Tool.googleSearch()],
          );
          final response = await searchModel
              .generateContent([Content.text(groundingPrompt)])
              .timeout(modelAttemptTimeout);
          final text = response.text;
          if (text != null && text.trim().isNotEmpty) {
            final decoded = _decodeJsonObject(text);
            if (_hasCompleteRecipePayload(decoded)) {
              return decoded;
            }
          }
        } catch (e) {
          if (AiModelRouter.isUnsupportedModelError(e)) {
            _modelRouter.markModelUnsupported(modelName);
          }
          Logger.warn(
            'PARSER: Direct model ($modelName) with search grounding failed: $e',
          );
        }
      }
    }

    // 2d. Direct JSON model (for evidence text or final fallback)
    Object? lastError;
    for (final modelName in _modelRouter.resolveModels(
      AiModelTask.balanced,
    )) {
      try {
        final fallbackModel = _ai.generativeModel(
          model: modelName,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
          ),
        );

        final response = await fallbackModel
            .generateContent([Content.text(prompt.toString())])
            .timeout(modelAttemptTimeout);

        final text = response.text;
        if (text == null || text.trim().isEmpty) {
          throw const FormatException('Empty response from AI direct fallback');
        }

        return _decodeJsonObject(text);
      } catch (e) {
        lastError = e;
        if (AiModelRouter.isUnsupportedModelError(e)) {
          _modelRouter.markModelUnsupported(modelName);
        }
        Logger.warn('PARSER: Direct JSON model ($modelName) failed: $e');
      }
    }

    if (lastError is Exception) throw lastError;
    throw const FormatException('All Gemini model candidates failed');
  }

  Future<RecipeMediaPart?> _downloadFirstWorkingVideo(
    List<String> videoUrls, {
    String? sourceUrl,
  }) async {
    for (final url in videoUrls.take(3)) {
      if (_isPlaylistStreamUrl(url)) continue;
      final downloaded = await _downloadCompactVideoBytes(
        url,
        sourceUrl: sourceUrl,
      );
      if (downloaded != null) return downloaded;
    }
    return null;
  }

  Future<RecipeMediaPart?> _downloadCompactVideoBytes(
    String videoUrl, {
    String? sourceUrl,
  }) async {
    final candidateUrls = <String>[videoUrl];

    for (final reqUrl in candidateUrls) {
      final cancelToken = CancelToken();
      try {
        final response = await _dio.get<List<int>>(
          reqUrl,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.bytes,
            followRedirects: true,
            receiveTimeout: const Duration(seconds: 30),
            validateStatus: (s) => s != null && s >= 200 && s < 300,
            headers: kIsWeb
                ? null
                : _refererHeadersForUrl(videoUrl, sourceUrl: sourceUrl),
          ),
          onReceiveProgress: (received, total) {
            if (received > maxInlineMediaBytes ||
                (total > 0 && total > maxInlineMediaBytes)) {
              if (!cancelToken.isCancelled) {
                cancelToken.cancel('Video exceeds inline byte limit');
              }
            }
          },
        );
        final contentType =
            response.headers.value('content-type')?.split(';').first.trim().toLowerCase() ??
            '';
        if (contentType.startsWith('text/') ||
            contentType.contains('json') ||
            contentType.contains('mpegurl') ||
            contentType.startsWith('image/')) {
          Logger.warn(
            'PARSER: Skipping non-video response ($contentType) from $videoUrl',
          );
          continue;
        }

        final bytes = response.data;
        if (bytes != null &&
            bytes.length >= 2048 &&
            bytes.length <= maxInlineMediaBytes) {
          final mimeType = _resolveVideoMimeType(contentType, videoUrl);
          Logger.log(
            'PARSER: Downloaded ${bytes.length} video bytes ($mimeType) for inline multimodal inspection.',
          );
          return RecipeMediaPart(
            bytes: Uint8List.fromList(bytes),
            mimeType: mimeType,
          );
        }
      } catch (e) {
        Logger.warn('PARSER: Compact video byte download attempt failed: $e');
      }
    }
    return null;
  }

  Future<List<RecipeMediaPart>> _downloadCarouselImageParts(
    List<String> imageUrls, {
    String? sourceUrl,
  }) async {
    final parts = <RecipeMediaPart>[];
    for (final imgUrl in imageUrls.take(_maxInlineImages)) {
      final reqUrl = imgUrl;
      try {
        final response = await _dio.get<List<int>>(
          reqUrl,
          options: Options(
            responseType: ResponseType.bytes,
            followRedirects: true,
            receiveTimeout: const Duration(seconds: 12),
            validateStatus: (s) => s != null && s >= 200 && s < 300,
            headers: kIsWeb
                ? null
                : _refererHeadersForUrl(imgUrl, sourceUrl: sourceUrl),
          ),
        );
        final ct =
            response.headers.value('content-type')?.split(';').first.trim().toLowerCase() ??
            '';
        if (ct == 'image/svg+xml' ||
            ct.startsWith('text/') ||
            ct.contains('json')) {
          continue;
        }
        final bytes = response.data;
        if (bytes != null &&
            bytes.length >= 512 &&
            bytes.length <= _maxInlineImageBytes) {
          final mimeType = ct.startsWith('image/') ? ct : 'image/jpeg';
          parts.add(
            RecipeMediaPart(
              bytes: Uint8List.fromList(bytes),
              mimeType: mimeType,
            ),
          );
        }
      } catch (_) {}
    }
    return parts;
  }

  static Map<String, String> _refererHeadersForUrl(
    String mediaUrl, {
    String? sourceUrl,
  }) {
    final lower = '$mediaUrl ${sourceUrl ?? ''}'.toLowerCase();
    final headers = <String, String>{
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
      'Accept': '*/*',
    };
    if (lower.contains('tiktok')) {
      headers['Referer'] = 'https://www.tiktok.com/';
    } else if (lower.contains('instagram') || lower.contains('cdninstagram')) {
      headers['Referer'] = 'https://www.instagram.com/';
    } else if (lower.contains('facebook') || lower.contains('fbcdn')) {
      headers['Referer'] = 'https://www.facebook.com/';
    } else if (lower.contains('bilibili') || lower.contains('bilivideo')) {
      headers['Referer'] = 'https://www.bilibili.com/';
    } else if (lower.contains('xiaohongshu') || lower.contains('xhscdn')) {
      headers['Referer'] = 'https://www.xiaohongshu.com/';
    } else if (lower.contains('vimeo') || lower.contains('vimeocdn')) {
      headers['Referer'] = 'https://vimeo.com/';
    } else if (lower.contains('pinterest') || lower.contains('pinimg')) {
      headers['Referer'] = 'https://www.pinterest.com/';
    }
    return headers;
  }

  static String _resolveVideoMimeType(String contentType, String url) {
    if (contentType.startsWith('video/') || contentType.startsWith('audio/')) {
      return contentType;
    }
    final lower = url.toLowerCase();
    if (RegExp(r'\.webm(\?|#|$)').hasMatch(lower)) return 'video/webm';
    if (RegExp(r'\.mov(\?|#|$)').hasMatch(lower)) return 'video/quicktime';
    if (RegExp(r'\.m4v(\?|#|$)').hasMatch(lower)) return 'video/x-m4v';
    if (RegExp(r'\.3gp(\?|#|$)').hasMatch(lower)) return 'video/3gpp';
    return 'video/mp4';
  }

  static bool _isPlaylistStreamUrl(String url) {
    final lower = url.toLowerCase();
    return RegExp(r'\.(m3u8|mpd)(\?|#|$)').hasMatch(lower);
  }

  static List<Map<String, dynamic>> extractRecipeMaps(
    Map<String, dynamic> decoded,
  ) {
    if (decoded['needsMoreContent'] == true) return const [];
    final items = <Map<String, dynamic>>[];
    final rawRecipes = decoded['recipes'];
    if (rawRecipes is List) {
      for (final item in rawRecipes) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          if (_hasSingleRecipeFields(map)) {
            items.add(map);
          }
        }
      }
    }
    if (items.isEmpty && _hasSingleRecipeFields(decoded)) {
      items.add(Map<String, dynamic>.from(decoded));
    }
    return items;
  }

  static bool _hasSingleRecipeFields(Map<String, dynamic> decoded) {
    final ingredients = decoded['ingredients'];
    final steps = decoded['steps'];
    return ingredients is List &&
        ingredients.isNotEmpty &&
        steps is List &&
        steps.isNotEmpty;
  }

  static bool _hasCompleteRecipePayload(Map<String, dynamic> decoded) {
    if (decoded['needsMoreContent'] == true) return false;
    return extractRecipeMaps(decoded).isNotEmpty;
  }

  /// Extracts a canonical YouTube watch URL ONLY from bare URL input or explicit
  /// evidence headers (`SOURCE URL:`, `DIRECT VIDEO URL:`, `EMBEDDED VIDEO URL:`),
  /// avoiding accidental matches on unrelated links inside scraped article text.
  static String? _extractYouTubeWatchUrl(String input) {
    final candidates = <String>[];
    if (_isSingleUrl(input)) {
      candidates.add(input.trim());
    } else {
      final headerMatches = RegExp(
        r'^(?:SOURCE URL|DIRECT VIDEO URL|EMBEDDED VIDEO URL):\s*(https?:\/\/\S+)',
        caseSensitive: false,
        multiLine: true,
      ).allMatches(input);
      for (final m in headerMatches) {
        final u = m.group(1)?.trim();
        if (u != null && u.isNotEmpty) candidates.add(u);
      }
    }

    for (final candidate in candidates) {
      final id = _youTubeIdFromUrl(candidate);
      if (id != null && id.isNotEmpty) {
        return 'https://www.youtube.com/watch?v=$id';
      }
    }
    return null;
  }

  static String? _youTubeIdFromUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri != null) {
      final host = uri.host.toLowerCase();
      if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
        final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
        if (seg != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(seg)) {
          return seg;
        }
      }
      if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
        final vParam = uri.queryParameters['v'];
        if (vParam != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(vParam)) {
          return vParam;
        }
        final pathMatch = RegExp(
          r'^\/(?:embed|v|shorts|live)\/([A-Za-z0-9_-]{6,20})',
          caseSensitive: false,
        ).firstMatch(uri.path);
        if (pathMatch != null) return pathMatch.group(1);
      }
    }
    final match = RegExp(
      r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:[^#\s]*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,20})',
      caseSensitive: false,
    ).firstMatch(url);
    return match?.group(1);
  }

  static List<String> _extractDirectVideoUrls(String input) {
    final urls = <String>[];
    final seen = <String>{};
    final matches = RegExp(
      r'^(?:DIRECT VIDEO URL|ALTERNATE VIDEO URL):\s*(https?:\/\/\S+)',
      caseSensitive: false,
      multiLine: true,
    ).allMatches(input);
    for (final m in matches) {
      final u = m.group(1)?.trim();
      if (u != null && u.isNotEmpty && seen.add(u)) {
        urls.add(u);
      }
    }
    return urls;
  }

  static String? _extractDirectVideoUrl(String input) {
    final urls = _extractDirectVideoUrls(input);
    return urls.isNotEmpty ? urls.first : null;
  }

  static List<String> _extractCarouselImageUrls(String input) {
    final match = RegExp(
      r'^CAROUSEL IMAGES:\s*(\[[\s\S]*?\])$',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(input);
    if (match == null) return const [];
    try {
      final decoded = json.decode(match.group(1)!);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.startsWith('http'))
            .toList(growable: false);
      }
    } catch (_) {}
    return const [];
  }

  static String? _extractSourceUrlFromEvidence(String input) {
    final match = RegExp(
      r'^SOURCE URL:\s*(https?:\/\/\S+)',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(input);
    return match?.group(1)?.trim();
  }

  static String _socialSearchQueryHints(String url) {
    final igMatch = RegExp(
      r'(?:instagram\.com|instagr\.am)\/(?:[\w.-]+\/)?(?:reel|reels|p|tv)\/([A-Za-z0-9_-]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (igMatch != null) {
      final code = igMatch.group(1)!;
      return 'ALTERNATE CANONICAL URLS / SEARCH QUERIES: https://www.instagram.com/reel/$code/ , https://www.instagram.com/p/$code/ , "$code" instagram recipe';
    }

    final tiktokMatch = RegExp(
      r'tiktok\.com\/@([^\/\?]+)\/(?:video|photo)\/(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (tiktokMatch != null) {
      final user = tiktokMatch.group(1)!;
      final vid = tiktokMatch.group(2)!;
      return 'ALTERNATE CANONICAL URLS / SEARCH QUERIES: https://www.tiktok.com/@$user/video/$vid , "$user" "$vid" tiktok recipe';
    }

    final fbMatch = RegExp(
      r'facebook\.com\/(?:reel|watch|[^\/]+\/videos)\/(\d+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (fbMatch != null) {
      final vid = fbMatch.group(1)!;
      return 'ALTERNATE CANONICAL URLS / SEARCH QUERIES: https://www.facebook.com/reel/$vid , "$vid" facebook recipe';
    }

    final uri = Uri.tryParse(url);
    if (uri != null && uri.host.isNotEmpty) {
      final slug = uri.pathSegments
          .where((s) => s.trim().isNotEmpty && !RegExp(r'^\d+$').hasMatch(s))
          .join(' ')
          .replaceAll(RegExp(r'[-_]+'), ' ')
          .trim();
      if (slug.isNotEmpty) {
        return 'ALTERNATE SEARCH QUERIES: "${uri.host}" "$slug" recipe ingredients steps';
      }
    }
    return '';
  }

  static bool _hasClearTextRecipeEvidence(String input) {
    if (input.contains('STRUCTURED RECIPE DATA:') ||
        input.contains('STRUCTURED DATA (JSON-LD):')) {
      return true;
    }
    final stripped = input
        .replaceAll(
          RegExp(
            r'^(?:SOURCE URL|EXTRACTION RULE|VIDEO PLATFORM|VIDEO ID|DIRECT VIDEO URL|ALTERNATE VIDEO URL|PAGE TITLE|SOURCE AUTHOR|META\/OG IMAGES|CAROUSEL IMAGES):.*$',
            multiLine: true,
          ),
          '',
        )
        .trim();
    if (stripped.length < 120) return false;

    final hasIngredientKeyword = RegExp(
      r'\b(ingredient|ingredients|bahan|bahan-bahan|komposisi)\b',
      caseSensitive: false,
    ).hasMatch(stripped);
    final hasInstructionKeyword = RegExp(
      r'\b(cara|method|instructions|steps|langkah|directions|preparation|pembuatan)\b',
      caseSensitive: false,
    ).hasMatch(stripped);
    final measurementCount = RegExp(
      r'\b\d+(?:[.,/]\d+)?\s*(?:g|gr|gram|kg|ml|l|liter|oz|lb|tbsp|tsp|cups?|cloves?|sdm|sdt|siung|buah|butir|bungkus)\b',
      caseSensitive: false,
    ).allMatches(stripped).length;
    return (hasIngredientKeyword && hasInstructionKeyword) ||
        (measurementCount >= 2 &&
            (hasIngredientKeyword || hasInstructionKeyword));
  }

  static bool _isSingleUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('\n') || trimmed.contains(' ')) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  @visibleForTesting
  static bool isSingleUrlForTesting(String input) => _isSingleUrl(input);

  @visibleForTesting
  static String? extractDirectVideoUrlForTesting(String input) =>
      _extractDirectVideoUrl(input);

  @visibleForTesting
  static String? extractYouTubeWatchUrlForTesting(String input) =>
      _extractYouTubeWatchUrl(input);

  @visibleForTesting
  static List<String> extractCarouselImageUrlsForTesting(String input) =>
      _extractCarouselImageUrls(input);

  @visibleForTesting
  static Map<String, dynamic> decodeJsonObjectForTesting(String rawText) =>
      _decodeJsonObject(rawText);

  @override
  Future<List<String>> generateTags(String title, String description) async {
    try {
      final response = await _model
          .generateContent(
            _templateId,
            inputs: {
              'recipeEvidence':
                  '''
Generate tags for this recipe.
Title: $title
Description: $description
Return ONLY a JSON array of strings.
''',
              'locale': 'en',
            },
          )
          .timeout(modelAttemptTimeout);

      final text = response.text;
      if (text != null && text.trim().isNotEmpty) {
        final decoded = _decodeAnyJson(text);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      }
    } catch (e, st) {
      Logger.error(
        'GeminiRecipeParser generateTags template failed; using direct fallback',
        e,
        st,
      );
    }

    for (final modelName in _modelRouter.resolveModels(AiModelTask.fast)) {
      try {
        final fallbackModel = _ai.generativeModel(
          model: modelName,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
          ),
        );

        final response = await fallbackModel
            .generateContent([
              Content.text(
                '''
Generate tags for this recipe.
Title: $title
Description: $description
Return ONLY a JSON array of strings.
Example: ["Beginner", "Indonesian", "Quick", "Comfort Food"]
''',
              ),
            ])
            .timeout(modelAttemptTimeout);

        final text = response.text;
        if (text != null && text.trim().isNotEmpty) {
          final decoded = _decodeAnyJson(text);
          if (decoded is List) {
            return decoded.map((e) => e.toString()).toList();
          }
        }
      } catch (e) {
        if (AiModelRouter.isUnsupportedModelError(e)) {
          _modelRouter.markModelUnsupported(modelName);
        }
      }
    }

    return const [];
  }

  static Map<String, dynamic> _decodeJsonObject(String rawText) {
    final decoded = _decodeAnyJson(rawText);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
    throw FormatException(
      'AI returned JSON, but it was not an object. Preview: ${_preview(rawText)}',
    );
  }

  static dynamic _decodeAnyJson(String rawText) {
    final candidates = _jsonCandidates(rawText);

    FormatException? lastError;
    for (final candidate in candidates) {
      try {
        return json.decode(candidate);
      } on FormatException catch (e) {
        lastError = e;
      }
    }

    throw FormatException(
      'Could not decode AI JSON. Preview: ${_preview(rawText)}',
      lastError?.source,
      lastError?.offset,
    );
  }

  static List<String> _jsonCandidates(String rawText) {
    var text = rawText.trim();
    final candidates = <String>[];

    if (text.isNotEmpty) candidates.add(text);

    // Handles ```json, ```JSON, and plain fenced blocks.
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    ).firstMatch(text);
    if (fenceMatch != null) {
      final fenced = fenceMatch.group(1)?.trim();
      if (fenced != null && fenced.isNotEmpty) candidates.add(fenced);
    }

    final objectCandidate = _sliceBalancedJson(text, '{', '}');
    if (objectCandidate != null) candidates.add(objectCandidate);

    final arrayCandidate = _sliceBalancedJson(text, '[', ']');
    if (arrayCandidate != null) candidates.add(arrayCandidate);

    // Remove duplicate candidates while preserving order.
    final seen = <String>{};
    return [
      for (final candidate in candidates)
        if (seen.add(candidate)) candidate,
    ];
  }

  static String? _sliceBalancedJson(String text, String open, String close) {
    final start = text.indexOf(open);
    if (start == -1) return null;

    var depth = 0;
    var inString = false;
    var escaped = false;

    for (var i = start; i < text.length; i++) {
      final char = text[i];

      if (escaped) {
        escaped = false;
        continue;
      }

      if (char == r'\') {
        escaped = true;
        continue;
      }

      if (char == '"') {
        inString = !inString;
        continue;
      }

      if (inString) continue;

      if (char == open) depth++;
      if (char == close) depth--;

      if (depth == 0) {
        return text.substring(start, i + 1).trim();
      }
    }

    return null;
  }

  static String _preview(String value) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 240) return normalized;
    return '${normalized.substring(0, 240)}...';
  }
}
