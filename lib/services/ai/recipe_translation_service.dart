import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../../core/utils/logger.dart';
import '../../features/recipe/domain/entities/ingredient.dart';
import '../../features/recipe/domain/entities/recipe.dart';
import '../../features/recipe/domain/entities/step.dart';
import 'ai_model_router.dart';

typedef TranslateTextFn = Future<String> Function(
  String text, {
  required String to,
});

typedef TranslateBatchFn = Future<Map<String, String>> Function(
  List<String> texts, {
  required String? from,
  required String to,
});

/// Translates [Recipe] fields using official Google ML Kit on-device
/// translation on Android/iOS (\$0.00 cost) with automatic fallback to official
/// Firebase AI (`firebase_ai`) via [AiModelRouter] on Web, unsupported
/// languages, or ML Kit errors.
class RecipeTranslationService {
  RecipeTranslationService({
    TranslateTextFn? translateText,
    TranslateBatchFn? mlKitTranslateBatch,
    FirebaseAI? ai,
    AiModelRouter? modelRouter,
  }) : _translateText = translateText,
       _mlKitTranslateBatch = mlKitTranslateBatch,
       _ai = ai,
       _modelRouter = modelRouter ?? AiModelRouter();

  final TranslateTextFn? _translateText;
  final TranslateBatchFn? _mlKitTranslateBatch;
  final FirebaseAI? _ai;
  final AiModelRouter _modelRouter;

  static const Duration _mlKitDownloadTimeout = Duration(seconds: 25);
  static const Duration _aiTranslationTimeout = Duration(seconds: 25);
  static const int maxDailyAiFallbackTranslations = 15;
  static const int _maxCachedTextTranslations = 200;

  static final RegExp _jaRegex = RegExp(r'[\u3040-\u309F\u30A0-\u30FF]');
  static final RegExp _koRegex = RegExp(r'[\uAC00-\uD7AF]');
  static final RegExp _zhRegex = RegExp(r'[\u4E00-\u9FFF]');
  static final RegExp _arRegex = RegExp(r'[\u0600-\u06FF]');
  static final RegExp _thRegex = RegExp(r'[\u0E00-\u0E7F]');
  static final RegExp _ruRegex = RegExp(r'[\u0400-\u04FF]');
  static final RegExp _letterRegex = RegExp(r'\p{L}', unicode: true);
  static final RegExp _idMarkerRegex = RegExp(
    r'\b(yang|dengan|dan|untuk|dari|tidak|sudah|belum|banget|enak|goreng|rebus|tumis|bawang|gula|garam|secukupnya|masak|resep|mantap|pedas|manis|gurih|sedap|pakai|kalau|bisa|buat|ini|itu|aku|kamu|saya|nya)\b',
    caseSensitive: false,
  );
  static final RegExp _enMarkerRegex = RegExp(
    r'\b(the|with|and|for|from|not|very|good|fried|boiled|saute|garlic|sugar|salt|taste|cook|recipe|crispy|spicy|sweet|delicious|using|into|until|this|that|you|your|have|more)\b',
    caseSensitive: false,
  );

  final Map<String, String> _textTranslationCache = <String, String>{};
  String _aiFallbackDayId = '';
  int _aiFallbackCountToday = 0;

  @visibleForTesting
  int get aiFallbackCountToday => _aiFallbackCountToday;

  static String normalizeLanguageCode(String targetLanguage) {
    final trimmed = targetLanguage.trim().toLowerCase();
    if (trimmed.isEmpty) return 'en';
    final primary = trimmed.split(RegExp(r'[-_]')).first;
    if (primary == 'in') return 'id';
    return primary;
  }

  /// Maps normalized BCP-47 primary subtags to ML Kit [TranslateLanguage].
  @visibleForTesting
  static TranslateLanguage? mlKitLanguageForCode(String code) {
    return switch (normalizeLanguageCode(code)) {
      'af' => TranslateLanguage.afrikaans,
      'ar' => TranslateLanguage.arabic,
      'be' => TranslateLanguage.belarusian,
      'bg' => TranslateLanguage.bulgarian,
      'bn' => TranslateLanguage.bengali,
      'ca' => TranslateLanguage.catalan,
      'cs' => TranslateLanguage.czech,
      'cy' => TranslateLanguage.welsh,
      'da' => TranslateLanguage.danish,
      'de' => TranslateLanguage.german,
      'el' => TranslateLanguage.greek,
      'en' => TranslateLanguage.english,
      'eo' => TranslateLanguage.esperanto,
      'es' => TranslateLanguage.spanish,
      'et' => TranslateLanguage.estonian,
      'fa' => TranslateLanguage.persian,
      'fi' => TranslateLanguage.finnish,
      'fr' => TranslateLanguage.french,
      'ga' => TranslateLanguage.irish,
      'gl' => TranslateLanguage.galician,
      'gu' => TranslateLanguage.gujarati,
      'he' || 'iw' => TranslateLanguage.hebrew,
      'hi' => TranslateLanguage.hindi,
      'hr' => TranslateLanguage.croatian,
      'ht' => TranslateLanguage.haitian,
      'hu' => TranslateLanguage.hungarian,
      'id' => TranslateLanguage.indonesian,
      'is' => TranslateLanguage.icelandic,
      'it' => TranslateLanguage.italian,
      'ja' => TranslateLanguage.japanese,
      'ka' => TranslateLanguage.georgian,
      'kn' => TranslateLanguage.kannada,
      'ko' => TranslateLanguage.korean,
      'lt' => TranslateLanguage.lithuanian,
      'lv' => TranslateLanguage.latvian,
      'mk' => TranslateLanguage.macedonian,
      'mr' => TranslateLanguage.marathi,
      'ms' => TranslateLanguage.malay,
      'mt' => TranslateLanguage.maltese,
      'nl' => TranslateLanguage.dutch,
      'no' || 'nb' => TranslateLanguage.norwegian,
      'pl' => TranslateLanguage.polish,
      'pt' => TranslateLanguage.portuguese,
      'ro' => TranslateLanguage.romanian,
      'ru' => TranslateLanguage.russian,
      'sk' => TranslateLanguage.slovak,
      'sl' => TranslateLanguage.slovenian,
      'sq' => TranslateLanguage.albanian,
      'sv' => TranslateLanguage.swedish,
      'sw' => TranslateLanguage.swahili,
      'ta' => TranslateLanguage.tamil,
      'te' => TranslateLanguage.telugu,
      'th' => TranslateLanguage.thai,
      'tl' => TranslateLanguage.tagalog,
      'tr' => TranslateLanguage.turkish,
      'uk' => TranslateLanguage.ukrainian,
      'ur' => TranslateLanguage.urdu,
      'vi' => TranslateLanguage.vietnamese,
      'zh' => TranslateLanguage.chinese,
      _ => null,
    };
  }

  static String? _resolveSourceLanguage(Recipe recipe) {
    final raw = recipe.originalLanguage.trim();
    if (raw.isEmpty) return null;
    final normalized = normalizeLanguageCode(raw);
    if (normalized == 'und' || normalized == 'auto') return null;
    return normalized;
  }

  /// Lightweight heuristic to identify the primary language of short or
  /// undeclared culinary text without network calls.
  static String? detectLikelyLanguageCode(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    if (_jaRegex.hasMatch(trimmed)) return 'ja';
    if (_koRegex.hasMatch(trimmed)) return 'ko';
    if (_zhRegex.hasMatch(trimmed)) return 'zh';
    if (_arRegex.hasMatch(trimmed)) return 'ar';
    if (_thRegex.hasMatch(trimmed)) return 'th';
    if (_ruRegex.hasMatch(trimmed)) return 'ru';

    final idHits = _idMarkerRegex.allMatches(trimmed).length;
    final enHits = _enMarkerRegex.allMatches(trimmed).length;
    if (idHits == 0 && enHits == 0) return null;

    final wordCount = trimmed.split(RegExp(r'\s+')).length;
    if (idHits >= 2 && idHits > enHits) return 'id';
    if (enHits >= 2 && enHits > idHits) return 'en';
    if (wordCount <= 6) {
      if (idHits >= 1 && enHits == 0) return 'id';
      if (enHits >= 1 && idHits == 0) return 'en';
    }
    return null;
  }

  /// Returns `false` when the recipe's language already matches [targetLanguage].
  static bool shouldOfferRecipeTranslation({
    required Recipe recipe,
    required String targetLanguage,
  }) {
    final target = normalizeLanguageCode(targetLanguage);
    final declared = _resolveSourceLanguage(recipe);
    if (declared != null) {
      return declared != target;
    }
    final detected = detectLikelyLanguageCode(
      '${recipe.title} ${recipe.description}',
    );
    if (detected != null) {
      return detected != target;
    }
    return true;
  }

  /// Returns whether an inline translation control should appear for [text].
  static bool shouldOfferTextTranslation({
    required String text,
    required String targetLanguage,
    String? declaredLanguage,
  }) {
    final trimmed = text.trim();
    if (trimmed.length < 3 || !_letterRegex.hasMatch(trimmed)) return false;

    final target = normalizeLanguageCode(targetLanguage);
    final detected = detectLikelyLanguageCode(trimmed);
    if (detected != null) {
      return detected != target;
    }

    if (declaredLanguage != null && declaredLanguage.trim().isNotEmpty) {
      final declared = normalizeLanguageCode(declaredLanguage);
      if (declared != 'und' && declared != 'auto') {
        return declared != target;
      }
    }
    return true;
  }

  /// Translates a short comment, review, or Plate note on demand and caches it
  /// in memory to avoid repeat calls.
  Future<String> translateText(
    String text, {
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;
    final targetCode = normalizeLanguageCode(targetLanguage);
    final cacheKey = '$targetCode::$trimmed';
    final cached = _textTranslationCache[cacheKey];
    if (cached != null) return cached;

    String? normalizedSource;
    if (sourceLanguage != null && sourceLanguage.trim().isNotEmpty) {
      final candidate = normalizeLanguageCode(sourceLanguage);
      if (candidate != 'und' && candidate != 'auto') {
        normalizedSource = candidate;
      }
    }
    normalizedSource ??= detectLikelyLanguageCode(trimmed);

    final translatedMap = await _translateUniqueTexts(
      [trimmed],
      targetCode,
      sourceCode: normalizedSource,
    );
    final result = translatedMap[trimmed] ?? trimmed;
    if (_textTranslationCache.length >= _maxCachedTextTranslations) {
      _textTranslationCache.remove(_textTranslationCache.keys.first);
    }
    _textTranslationCache[cacheKey] = result;
    return result;
  }

  Future<Recipe> translateRecipe(Recipe recipe, String targetLanguage) async {
    final targetCode = normalizeLanguageCode(targetLanguage);
    final textsToTranslate = <String>[
      recipe.title,
      recipe.description,
      if (recipe.notes != null) recipe.notes!,
      for (final ing in recipe.ingredients) ...[
        ing.displayName,
        ing.name,
        if (ing.note != null) ing.note!,
      ],
      for (final step in recipe.steps) step.instruction,
      for (final tag in recipe.tags) tag,
    ];

    final translatedMap = await _translateUniqueTexts(
      textsToTranslate,
      targetCode,
      sourceCode: _resolveSourceLanguage(recipe),
    );

    String lookup(String original) {
      final trimmed = original.trim();
      if (trimmed.isEmpty) return original;
      return translatedMap[trimmed] ?? original;
    }

    final translatedIngredients = [
      for (final ing in recipe.ingredients)
        Ingredient(
          id: ing.id,
          name: lookup(ing.name),
          displayName: lookup(ing.displayName),
          quantity: ing.quantity,
          unit: ing.unit,
          note: ing.note == null ? null : lookup(ing.note!),
          ingredientId: ing.ingredientId,
        ),
    ];

    final translatedSteps = [
      for (final step in recipe.steps)
        Step(
          index: step.index,
          instruction: lookup(step.instruction),
          timers: step.timers,
          imageUrls: step.imageUrls,
          videoUrls: step.videoUrls,
          videoTimestamp: step.videoTimestamp,
          videoEndTimestamp: step.videoEndTimestamp,
        ),
    ];

    return recipe.copyWith(
      title: lookup(recipe.title),
      description: lookup(recipe.description),
      notes: recipe.notes == null ? null : lookup(recipe.notes!),
      ingredients: translatedIngredients,
      steps: translatedSteps,
      tags: [for (final tag in recipe.tags) lookup(tag)],
    );
  }

  Future<Map<String, String>> _translateUniqueTexts(
    List<String> rawTexts,
    String targetCode, {
    String? sourceCode,
  }) async {
    final unique = <String>[];
    final seen = <String>{};
    for (final text in rawTexts) {
      final trimmed = text.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        unique.add(trimmed);
      }
    }
    if (unique.isEmpty) return const {};

    // Explicit callback override (primarily used by tests).
    if (_translateText != null) {
      return _translateWithSingleFn(unique, targetCode, _translateText);
    }

    // 1. Primary on-device ML Kit translation on Android/iOS ($0.00 cost).
    final customMlKit = _mlKitTranslateBatch;
    final canRunNativeMlKit =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final srcLang = sourceCode != null ? mlKitLanguageForCode(sourceCode) : null;
    final dstLang = mlKitLanguageForCode(targetCode);

    if (customMlKit != null && sourceCode != targetCode) {
      try {
        final translated = await customMlKit(
          unique,
          from: sourceCode,
          to: targetCode,
        );
        if (translated.isNotEmpty) return translated;
      } catch (e) {
        Logger.warn('RecipeTranslationService: Custom ML Kit batch failed: $e');
      }
    } else if (canRunNativeMlKit &&
        srcLang != null &&
        dstLang != null &&
        srcLang != dstLang) {
      try {
        return await _translateWithOnDeviceMlKit(unique, srcLang, dstLang);
      } catch (e) {
        Logger.warn(
          'RecipeTranslationService: On-device ML Kit failed ($sourceCode->$targetCode); falling back to Firebase AI: $e',
        );
      }
    }

    // 2. Automatic official Firebase AI fallback (Web, unsupported languages,
    // unknown source language, or on-device failure).
    return _translateWithFirebaseAi(
      unique,
      sourceCode: sourceCode,
      targetCode: targetCode,
    );
  }

  Future<Map<String, String>> _translateWithSingleFn(
    List<String> unique,
    String targetCode,
    TranslateTextFn fn,
  ) async {
    final result = <String, String>{};
    const maxBatchItems = 12;
    const maxBatchChars = 2800;

    var cursor = 0;
    while (cursor < unique.length) {
      final batch = <String>[];
      var charCount = 0;
      while (cursor < unique.length && batch.length < maxBatchItems) {
        final candidate = unique[cursor];
        if (batch.isNotEmpty && charCount + candidate.length > maxBatchChars) {
          break;
        }
        batch.add(candidate);
        charCount += candidate.length + 16;
        cursor++;
      }

      if (batch.length == 1) {
        final single = batch.first;
        result[single] = (await fn(single, to: targetCode)).trim();
        continue;
      }

      final buffer = StringBuffer();
      for (var i = 0; i < batch.length; i++) {
        if (i > 0) buffer.writeln();
        buffer.writeln('[###$i###]');
        buffer.write(batch[i]);
      }

      final batchOutput = await fn(buffer.toString(), to: targetCode);
      final parsed = _parseIndexedBatch(batchOutput, batch.length);
      for (var i = 0; i < batch.length; i++) {
        final piece = parsed[i];
        if (piece != null && piece.isNotEmpty) {
          result[batch[i]] = piece;
        } else {
          result[batch[i]] = (await fn(batch[i], to: targetCode)).trim();
        }
      }
    }

    return result;
  }

  Future<Map<String, String>> _translateWithOnDeviceMlKit(
    List<String> unique,
    TranslateLanguage sourceLanguage,
    TranslateLanguage targetLanguage,
  ) async {
    final modelManager = OnDeviceTranslatorModelManager();
    if (!await modelManager.isModelDownloaded(sourceLanguage.bcpCode)) {
      final ok = await modelManager
          .downloadModel(sourceLanguage.bcpCode, isWifiRequired: false)
          .timeout(_mlKitDownloadTimeout);
      if (!ok) {
        throw StateError(
          'ML Kit source model download failed (${sourceLanguage.bcpCode})',
        );
      }
    }
    if (!await modelManager.isModelDownloaded(targetLanguage.bcpCode)) {
      final ok = await modelManager
          .downloadModel(targetLanguage.bcpCode, isWifiRequired: false)
          .timeout(_mlKitDownloadTimeout);
      if (!ok) {
        throw StateError(
          'ML Kit target model download failed (${targetLanguage.bcpCode})',
        );
      }
    }

    final translator = OnDeviceTranslator(
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
    );
    try {
      final result = <String, String>{};
      for (final text in unique) {
        final translated = (await translator.translateText(text)).trim();
        result[text] = translated.isNotEmpty ? translated : text;
      }
      return result;
    } finally {
      await translator.close();
    }
  }

  Future<Map<String, String>> _translateWithFirebaseAi(
    List<String> unique, {
    required String? sourceCode,
    required String targetCode,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final dayId =
        '${nowUtc.year}-${nowUtc.month.toString().padLeft(2, '0')}-${nowUtc.day.toString().padLeft(2, '0')}';
    if (_aiFallbackDayId != dayId) {
      _aiFallbackDayId = dayId;
      _aiFallbackCountToday = 0;
    }
    if (_aiFallbackCountToday >= maxDailyAiFallbackTranslations) {
      Logger.warn(
        'RecipeTranslationService: Daily AI fallback translation limit reached ($maxDailyAiFallbackTranslations/day).',
      );
      return {for (final item in unique) item: item};
    }
    _aiFallbackCountToday++;

    final ai = _ai ?? FirebaseAI.googleAI();

    final result = <String, String>{};
    const maxBatchItems = 25;
    for (var start = 0; start < unique.length; start += maxBatchItems) {
      final end = (start + maxBatchItems) < unique.length
          ? start + maxBatchItems
          : unique.length;
      final batch = unique.sublist(start, end);
      final indexedInput = <String, String>{
        for (var i = 0; i < batch.length; i++) '$i': batch[i],
      };

      final prompt = '''
Translate every value in the JSON object below into language code "$targetCode"${sourceCode != null ? ' (source hint: "$sourceCode")' : ''}.
Return ONLY a valid JSON object mapping the exact same numeric string keys to their translated strings.
Keep numbers, cooking temperatures, units, and proper brand names accurate, and keep natural culinary wording in "$targetCode".

INPUT JSON:
${json.encode(indexedInput)}
''';

      final translatedBatch = await _modelRouter.runWithFallback<Map<String, String>>(
        AiModelTask.fast,
        (modelName) async {
          final model = ai.generativeModel(
            model: modelName,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
            ),
          );
          final response = await model
              .generateContent([Content.text(prompt)])
              .timeout(_aiTranslationTimeout);
          final raw = response.text;
          if (raw == null || raw.trim().isEmpty) {
            throw const FormatException(
              'Empty response from Firebase AI translation fallback',
            );
          }
          final decoded = _decodeJsonMap(raw);
          return <String, String>{
            for (var i = 0; i < batch.length; i++)
              batch[i]:
                  (decoded['$i']?.toString().trim().isNotEmpty == true)
                      ? decoded['$i']!.toString().trim()
                      : batch[i],
          };
        },
      );

      result.addAll(translatedBatch);
    }

    return result;
  }

  static Map<String, dynamic> _decodeJsonMap(String rawText) {
    var text = rawText.trim();
    final fenceMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    ).firstMatch(text);
    if (fenceMatch != null) {
      text = (fenceMatch.group(1) ?? text).trim();
    }
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end > start) {
      text = text.substring(start, end + 1);
    }
    final decoded = json.decode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('Expected JSON object from translation model');
  }

  Map<int, String> _parseIndexedBatch(String raw, int count) {
    final markerPattern = RegExp(r'\[\s*#{2,3}\s*(\d+)\s*#{2,3}\s*\]');
    final matches = markerPattern.allMatches(raw).toList();
    if (matches.isEmpty) return const {};

    final parsed = <int, String>{};
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final idx = int.tryParse(match.group(1) ?? '');
      if (idx == null || idx < 0 || idx >= count) continue;
      final start = match.end;
      final end = (i + 1 < matches.length) ? matches[i + 1].start : raw.length;
      final segment = raw.substring(start, end).trim();
      if (segment.isNotEmpty) {
        parsed[idx] = segment;
      }
    }
    return parsed;
  }
}
