import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model);
  final GenerativeModel _model;

  static const systemPrompt = '''
You are a recipe parser for the BUMBU app. Convert any input into structured JSON.

RULES:
1. Output ONLY valid JSON. No markdown, no explanation.
2. Preserve the original language. Never translate content.
3. Never invent ingredients, steps, titles, or authors.
4. If the input lacks clear ingredients AND steps, return: {"needsMoreContent":true,"reason":"BUMBU could not read the recipe from this link yet. Please paste the ingredients and steps from the description or caption."}
5. Normalize units: g, kg, ml, l, pcs, tbsp, tsp, cup.
6. Missing quantity → 0.0 (meaning "as needed"). Never default to 1.0 if not specified.
7. servings: integer, default 1.
8. portionSize: optional string describing size per serving (e.g. "250g", "1 bowl", "approx 500 kcal").
9. notes: capture any miscellaneous tips, variations, or general advice provided.
10. sourceAuthor: only if explicitly named in input, else null.
11. sourceUrl: copy exact URL from input, never guess or canonicalize.
12. originalLanguage: BCP-47 code (e.g. "en", "id").
13. tags: include at least one value for each — skill (Beginner/Comfortable/Advanced), cost (Budget/Flexible/Premium), cuisine, dietary, time (Quick<30m / Medium 30-60m / Long>60m).
    - NEVER include technical tags like "Imported" or "JSON-LD".
14. TIMERS (HIGH PRECISION): Every step MUST have a "timers" array (integers in seconds). 
    - You MUST detect time keywords in both English (hours, mins, sec) and Indonesian (jam, menit, detik).
    - Example: "Boil 2 hours" or "Rebus 2 jam" → [7200]
    - Example: "Rest 15 mins" or "Diamkan 15 menit" → [900]
    - Example: "Wait 2-3 mins" or "Tunggu 2-3 menit" → [180] (always use the longest duration/upper bound for ranges)
    - If a step mentions multiple durations, include all.
    - If no duration is mentioned, return an empty array [].
15. IMAGES: Find every single image URL for the main dish and every individual step.
16. STEP IMAGES: Identify ALL step-specific images and put them in the "imageUrls" array for that step.
17. INGREDIENT NOTES: Each ingredient has an optional "note" field for specific details like "chilled", "finely chopped", "room temperature".
18. When input contains STRUCTURED RECIPE JSON-LD or VISIBLE PAGE TEXT EXCERPT, treat those as the ONLY evidence.

JSON SCHEMA (output must match exactly):
{"needsMoreContent":false,"title":"","description":"","originalLanguage":"en","servings":1,"portionSize":null,"notes":null,"sourceAuthor":null,"sourceUrl":null,"tags":[],"mainImageUrl":null,"thumbnailUrl":null,"ingredients":[{"name":"","quantity":1.0,"unit":"","note":null}],"steps":[{"instruction":"","timers":[],"imageUrls":[],"videoTimestamp":null}]}
''';

  static const _videoAddendum = '''
VIDEO INPUT RULES:
- Extract recipe from caption/description/transcript text only.
- Map timestamp markers (e.g. "0:45", "1:30") to videoTimestamp in total seconds.
- If no recipe content found in the provided text, return {"needsMoreContent":true,"reason":"No recipe found in caption or description."}.
- Never infer a recipe solely from a URL or video title.
''';

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    final isVideo = _isVideoInput(input);
    final userText = isVideo
        ? '$_videoAddendum\n$input'
        : input;

    final response = await _model.generateContent([
      Content.text(userText),
    ]);

    var text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty response from Gemini');
    }

    // Defensive JSON cleaning
    text = text.trim();
    if (text.contains('```')) {
      final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
      if (match != null) {
        text = match.group(1)!;
      }
    }

    try {
      return json.decode(text) as Map<String, dynamic>;
    } catch (e) {
      // If still failing, maybe it's unterminated? Try to close it if it ends abruptly
      if (e is FormatException && text.length > 100) {
        try {
          return json.decode('$text"}') as Map<String, dynamic>;
        } catch (_) {}
        try {
          return json.decode('$text"]}') as Map<String, dynamic>;
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<List<String>> generateTags(String title, String description) async {
    final userText = '''
Generate short, expressive tags for this recipe. 
Title: $title
Description: $description

Include tags for:
- Skill: Beginner, Comfortable, or Advanced
- Cost: Budget, Flexible, or Premium
- Cuisine type (e.g. Indonesian, Italian, Mexican)
- Dietary fit (e.g. Vegan, Keto, Halal)
- Cooking time (e.g. Quick, Slow)

Return ONLY a JSON array of strings.
Example: ["Beginner", "Budget", "Indonesian", "Quick"]
''';

    final response = await _model.generateContent([
      Content.text(userText),
    ]);

    final text = response.text;
    if (text == null || text.trim().isEmpty) return const [];

    try {
      final List decoded = json.decode(text);
      return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }

  static bool _isVideoInput(String input) {
    final lower = input.toLowerCase();
    return lower.contains('youtube.com') ||
        lower.contains('youtu.be') ||
        lower.contains('tiktok.com') ||
        lower.contains('instagram.com/reel') ||
        lower.contains('video platform: ');
  }
}
