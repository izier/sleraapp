import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model);
  final GenerativeModel _model;

  // ---------------------------------------------------------------------------
  // System prompt — static const so it is compiled once and referenced by
  // ai_providers.dart to set systemInstruction at the model level.
  // Keeping it here (not in the provider) centralises ownership.
  // ---------------------------------------------------------------------------

  static const systemPrompt = '''
You are a recipe parser for the BUMBU app. Convert any input into structured JSON.

RULES:
1. Output ONLY valid JSON. No markdown, no explanation.
2. Preserve the original language. Never translate.
3. Never invent ingredients, steps, titles, or authors.
4. If the input lacks clear ingredients AND steps, return: {"needsMoreContent":true,"reason":"BUMBU could not read the recipe from this link yet. Please paste the ingredients and steps from the description or caption."}
5. Normalize units: g, kg, ml, l, pcs, tbsp, tsp, cup.
6. Missing quantity → 1.0. "As needed"/"secukupnya" → quantity: 0.0, unit: "secukupnya".
7. servings: integer, default 1.
8. sourceAuthor: only if explicitly named in input, else null.
9. sourceUrl: copy exact URL from input, never guess or canonicalize.
10. originalLanguage: BCP-47 code (e.g. "en", "id").
11. tags: include at least one value for each — skill (Beginner/Comfortable/Advanced), cost (Budget/Flexible/Premium), cuisine, dietary, time (Quick<30m / Medium 30-60m / Long>60m).
12. Every step needs "duration" in seconds. Estimate if not stated.
13. mainImageUrl / thumbnailUrl: only if explicitly present in input, else null.
14. When input contains STRUCTURED RECIPE JSON-LD or VISIBLE PAGE TEXT EXCERPT, treat those as the ONLY evidence. Empty sections → needsMoreContent: true.

JSON SCHEMA (output must match exactly):
{"needsMoreContent":false,"title":"","description":"","originalLanguage":"en","servings":1,"sourceAuthor":null,"sourceUrl":null,"tags":[],"mainImageUrl":null,"thumbnailUrl":null,"ingredients":[{"name":"","quantity":1.0,"unit":""}],"steps":[{"instruction":"","duration":60,"videoTimestamp":null}]}
''';

  // Appended only when the input is from a video platform (~60 tokens).
  // Keeping this separate avoids paying for it on every plain-text parse.
  static const _videoAddendum = '''
VIDEO INPUT RULES:
- Extract recipe from caption/description/transcript text only.
- Map timestamp markers (e.g. "0:45", "1:30") to videoTimestamp in total seconds.
- If no recipe content found in the provided text, return {"needsMoreContent":true,"reason":"No recipe found in caption or description."}.
- Never infer a recipe solely from a URL or video title.
''';

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    final isVideo = _isVideoInput(input);
    final userText = isVideo
        ? '$_videoAddendum\n$input'
        : input;

    final response = await _model.generateContent([
      Content.text(userText),
    ]);

    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty response from Gemini');
    }

    // responseMimeType: 'application/json' is set on the model in ai_providers.dart,
    // so the response is already raw JSON — no regex stripping needed.
    return json.decode(text) as Map<String, dynamic>;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static bool _isVideoInput(String input) {
    final lower = input.toLowerCase();
    return lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('tiktok.com') ||
        lower.contains('instagram.com/reel') ||
        lower.contains('video platform: '); // set by WebRecipeExtraction.toPromptEvidence()
  }
}