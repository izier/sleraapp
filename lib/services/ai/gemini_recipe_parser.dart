// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:slera/core/utils/logger.dart';

import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model, this._templateId, [FirebaseAI? ai])
      : _ai = ai ?? FirebaseAI.googleAI();

  final TemplateGenerativeModel _model;
  final String _templateId;
  final FirebaseAI _ai;

  static const modelAttemptTimeout = Duration(seconds: 24);

  static const _systemPrompt = '''
You are a recipe parser for the SLERA app. Convert any input into structured JSON.

RULES:
1. Output ONLY valid JSON. No markdown, no explanation.
2. Preserve the original language. Never translate content.
3. Never invent ingredients, steps, titles, or authors.
4. If the input lacks clear ingredients AND steps, return: {"needsMoreContent":true,"reason":"SLERA could not read the recipe from this link yet. Please paste the ingredients and steps from the description or caption."}
5. PRESERVE SOURCE UNITS: Keep author's exact units verbatim (e.g., ikat, siung, lembar, sdm, sdt, bks, btg, ruas, sm, st, butir, ekor, cup, tbsp). Do not convert or normalize units.
6. CANONICAL INGREDIENT ID: Map each ingredient to an "ingredientId" in snake_case and singular form (e.g. 'bawang_putih', 'daun_salam', 'ayam', 'telur').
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

JSON SCHEMA (output must match exactly):
{"needsMoreContent":false,"reason":null,"title":"","description":"","originalLanguage":"en","servings":1,"portionSize":null,"notes":null,"sourceAuthor":null,"sourceUrl":null,"tags":[],"mainImageUrl":null,"thumbnailUrl":null,"ingredients":[{"name":"","quantity":1.0,"unit":"","note":null,"ingredientId":""}],"steps":[{"instruction":"","timers":[],"imageUrls":[],"videoTimestamp":null}]}
''';

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    // 1. Try prompt template first if available
    try {
      Logger.log('PARSER: Using recipe template ID: $_templateId');

      final response = await _model
          .generateContent(
            _templateId,
            inputs: {
              'recipeEvidence': input,
              'locale':
                  (locale != null && locale.trim().isNotEmpty) ? locale : 'en',
            },
          )
          .timeout(modelAttemptTimeout);

      final text = response.text;
      if (kDebugMode) {
        print('PARSER: Gemini template raw text: $text');
      }
      if (text != null && text.trim().isNotEmpty) {
        final decoded = _decodeJsonObject(text);
        if (decoded['needsMoreContent'] != true) {
          return decoded;
        }
        Logger.warn(
          'PARSER: Template returned needsMoreContent: true (reason: ${decoded['reason']}). Trying direct model fallback...',
        );
      }
    } catch (e, st) {
      Logger.error(
        'GeminiRecipeParser template failed; using direct model fallback',
        e,
        st,
      );
    }

    // 2. Direct model fallback
    return _processWithDirectModel(input, locale: locale);
  }

  Future<Map<String, dynamic>> _processWithDirectModel(
    String input, {
    String? locale,
  }) async {
    final isUrl = _isSingleUrl(input);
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

    if (isUrl) {
      try {
        final searchModel = _ai.generativeModel(
          model: 'gemini-3.8-flash',
          tools: [Tool.googleSearch()],
        );
        final response = await searchModel
            .generateContent([Content.text(prompt.toString())])
            .timeout(modelAttemptTimeout);
        final text = response.text;
        if (text != null && text.trim().isNotEmpty) {
          return _decodeJsonObject(text);
        }
      } catch (e, st) {
        Logger.warn('PARSER: Direct model with search grounding failed: $e\n$st');
      }
    }

    // Direct JSON model (for evidence text or fallback)
    final fallbackModel = _ai.generativeModel(
      model: 'gemini-3.8-flash',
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

    try {
      final fallbackModel = _ai.generativeModel(
        model: 'gemini-3.8-flash',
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
    } catch (_) {}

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
