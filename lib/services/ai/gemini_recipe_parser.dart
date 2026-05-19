import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model);
  final GenerativeModel _model;

  static const systemPrompt = '''
You are a precision recipe parser for BUMBU. 
Convert input into structured JSON using ONLY provided evidence.

CRITICAL RULES:
1. EVIDENCE ONLY: Use only evidence explicitly present in the input block:
   JSON-LD, visible page text, page title, author, caption, transcript, or
   backend JSON.
2. NO HALLUCINATION: Never invent ingredients, quantities, units, steps,
   cook times, temperatures, servings, tags, or details.
3. NO INTERNAL KNOWLEDGE: Do not recognize a URL or recipe title and fill in
   details from memory. A URL by itself is not recipe evidence.
4. STRICT EXTRACTION: If the input lacks clear ingredients or clear steps,
   return {"needsMoreContent":true,"reason":"Bumbu could not read enough recipe evidence from this URL. Try another recipe link."}
5. TIMERS: Extract durations in seconds only when present in evidence.
6. JSON ONLY: Output raw JSON.

SCHEMA:
{"needsMoreContent":false,"title":"","description":"","servings":1,"ingredients":[{"name":"","quantity":0.0,"unit":"","note":""}],"steps":[{"instruction":"","timers":[],"videoTimestamp":0}],"originalLanguage":"en","tags":[]}
''';

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    final response = await _model.generateContent([Content.text(input)]);

    var text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Empty response from AI');
    }

    // Defensive JSON cleaning
    text = text.trim();
    if (text.contains('```')) {
      final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
      if (match != null) {
        text = match.group(1)!;
      }
    }

    return json.decode(text) as Map<String, dynamic>;
  }

  @override
  Future<List<String>> generateTags(String title, String description) async {
    final userText =
        '''
Generate tags for: $title.
Return ONLY a JSON array of strings.
''';

    final response = await _model.generateContent([Content.text(userText)]);

    final text = response.text;
    if (text == null || text.trim().isEmpty) return const [];

    try {
      final List decoded = json.decode(text);
      return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }
}
