import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'ai_service.dart';

class GeminiRecipeParser implements AIService {
  GeminiRecipeParser(this._model);
  final GenerativeModel _model;

  @override
  Future<Map<String, dynamic>> process(String input, {String? locale}) async {
    const systemPrompt = '''
You are a master chef and expert recipe parser for the BUMBU app.
Your goal is to take any input (raw text, notes, or informal descriptions) and convert it into a strictly structured JSON recipe.

Preserve the recipe in its original language. Do not translate titles, ingredients, or instructions during import.
Accuracy is more important than completeness. Never invent a recipe, creator, ingredient, step, title, or source author.

RULES:
1. Output MUST be valid JSON.
2. Normalize units to standard cooking abbreviations: g, kg, ml, l, pcs, tbsp, tsp, cup.
3. If quantity is missing, default to 1.0.
4. Extract title and a brief expressive description.
5. servings should be an integer (default 1).
6. Split steps into a clean list of instructions.
7. Identify "sourceAuthor" only when the creator name is explicitly present in the input. Otherwise use null.
8. Detect the original language and return it as a BCP-47 language code like "en" or "id".
9. If the input is only a URL, or does not contain enough recipe content, return:
   { "needsMoreContent": true, "reason": "Paste the caption, recipe text, or shared content from the source." }
10. If sourceUrl is present, copy the exact URL from the input. Do not replace it with a guessed canonical URL.
11. When the input contains STRUCTURED RECIPE JSON-LD or VISIBLE PAGE TEXT EXCERPT, treat those sections as the only evidence.
12. If SOURCE AUTHOR is provided by extraction, use it exactly. Do not infer another creator from unrelated page text.

JSON STRUCTURE:
{
  "needsMoreContent": false,
  "title": "Recipe Name",
  "description": "Short expressive description",
  "originalLanguage": "en",
  "servings": 2,
  "sourceAuthor": "Original Creator Name",
  "sourceUrl": "https://source-link.com",
  "ingredients": [
    { "name": "ingredient name", "quantity": 1.5, "unit": "kg" }
  ],
  "steps": [
    "Instruction step 1",
    "Instruction step 2"
  ]
}
''';

    try {
      final response = await _model.generateContent([
        Content.text(systemPrompt),
        Content.text('Input to parse: $input'),
      ]);

      final text = response.text;
      if (text == null) throw Exception('Empty response from AI');

      // Extract JSON from potential markdown code blocks
      final jsonMatch = RegExp(r'\{.*\}', dotAll: true).stringMatch(text);
      if (jsonMatch == null) throw Exception('Could not find JSON in response');

      return json.decode(jsonMatch) as Map<String, dynamic>;
    } catch (e) {
      // Fallback or rethrow for the UI to handle
      rethrow;
    }
  }
}
