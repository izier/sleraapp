import 'package:firebase_ai/firebase_ai.dart';

import 'ai_model_router.dart';

enum CookingVoiceHelpIntent {
  explainStep,
  substitutionHelp,
  scaleServings,
  reduceSpice,
}

class CookingVoiceHelpRequest {
  const CookingVoiceHelpRequest({
    required this.intent,
    required this.languageCode,
    required this.recipeTitle,
    required this.currentStepNumber,
    required this.totalSteps,
    required this.currentStepInstruction,
    required this.ingredients,
    required this.servings,
    this.subject,
  });

  final CookingVoiceHelpIntent intent;
  final String languageCode;
  final String recipeTitle;
  final int currentStepNumber;
  final int totalSteps;
  final String currentStepInstruction;
  final List<String> ingredients;
  final int servings;
  final String? subject;
}

class CookingVoiceHelpService {
  CookingVoiceHelpService(this._ai, {AiModelRouter? modelRouter})
      : _modelRouter = modelRouter ?? AiModelRouter();

  final FirebaseAI _ai;
  final AiModelRouter _modelRouter;

  static const responseTimeout = Duration(seconds: 18);

  Future<String> answer(CookingVoiceHelpRequest request) async {
    final prompt = _buildPrompt(request);
    final response = await _modelRouter.runWithFallback<GenerateContentResponse>(
      AiModelTask.fast,
      (modelName) {
        final model = _ai.generativeModel(model: modelName);
        return model
            .generateContent([
              Content.multi([TextPart(prompt)]),
            ])
            .timeout(responseTimeout);
      },
    );
    return _sanitizeResponse(response.text);
  }

  static String buildPromptForTesting(CookingVoiceHelpRequest request) =>
      _buildPrompt(request);

  static String sanitizeResponseForTesting(String? text) =>
      _sanitizeResponse(text);

  static String _buildPrompt(CookingVoiceHelpRequest request) {
    final isIndonesian = request.languageCode.toLowerCase().startsWith('id');
    final language = isIndonesian ? 'Bahasa Indonesia' : 'English';
    final intent = switch (request.intent) {
      CookingVoiceHelpIntent.explainStep =>
        'Explain the current recipe step in simpler, practical cooking terms.',
      CookingVoiceHelpIntent.substitutionHelp =>
        'Suggest a safe, realistic ingredient substitution for "${request.subject ?? 'the requested ingredient'}" using the recipe context.',
      CookingVoiceHelpIntent.scaleServings =>
        'Explain how to scale the current recipe from ${request.servings} serving(s). Mention what to adjust and what to keep guided by texture/taste.',
      CookingVoiceHelpIntent.reduceSpice =>
        'Explain how to reduce heat or spice in this recipe without making it bland.',
    };
    final ingredients = request.ingredients
        .where((value) => value.trim().isNotEmpty)
        .take(18)
        .join(', ');
    final subject = request.subject?.trim();

    return '''
You are SLERA's calm hands-free cooking companion.
Answer in $language only.
The user is cooking right now, so respond as short spoken guidance: one or two sentences, no markdown, no lists, no headings.
Be grounded in the provided recipe context. If details are missing, say a cautious kitchen-safe fallback instead of inventing exact measurements.
Do not provide medical, allergy, or food-safety guarantees. Mention obvious safety only when relevant.

User intent: $intent
Recipe: ${request.recipeTitle}
Servings: ${request.servings}
Current step: ${request.currentStepNumber} of ${request.totalSteps}
Current instruction: ${request.currentStepInstruction}
Ingredients: ${ingredients.isEmpty ? 'Not provided' : ingredients}
Requested subject: ${subject == null || subject.isEmpty ? 'Not specified' : subject}

Spoken answer:
''';
  }

  static String _sanitizeResponse(String? text) {
    final cleaned = text
        ?.replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
        .replaceAll(RegExp(r'[#*_`>-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAllMapped(RegExp(r'\s+([,.!?])'), (match) => match.group(1)!)
        .trim();
    if (cleaned == null || cleaned.isEmpty) {
      return 'Sorry, I could not prepare cooking help right now.';
    }
    if (cleaned.length <= 360) return cleaned;
    final truncated = cleaned.substring(0, 360);
    final sentenceEnd = truncated.lastIndexOf(RegExp(r'[.!?]'));
    if (sentenceEnd >= 120) return truncated.substring(0, sentenceEnd + 1);
    return '${truncated.trimRight()}...';
  }
}
