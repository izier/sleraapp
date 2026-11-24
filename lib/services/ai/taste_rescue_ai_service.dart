import 'package:firebase_ai/firebase_ai.dart';

import 'ai_model_router.dart';

class TasteRescueAiRequest {
  const TasteRescueAiRequest({
    required this.problemDescription,
    required this.recipeTitle,
    required this.currentStepInstruction,
    required this.recipeIngredients,
    required this.availablePantryIngredients,
    required this.languageCode,
    this.currentStepNumber = 1,
    this.totalSteps = 1,
  });

  final String problemDescription;
  final String recipeTitle;
  final String currentStepInstruction;
  final List<String> recipeIngredients;
  final List<String> availablePantryIngredients;
  final String languageCode;
  final int currentStepNumber;
  final int totalSteps;
}

class TasteRescueAiResponse {
  const TasteRescueAiResponse({
    required this.summary,
    required this.actionSteps,
    required this.pantryRemedyUsed,
    required this.culinaryReasoning,
    this.isFallback = false,
  });

  factory TasteRescueAiResponse.fallback({bool isIndonesian = false}) {
    if (isIndonesian) {
      return const TasteRescueAiResponse(
        summary: 'Koreksi rasa dengan asam atau pengenceran cairan.',
        actionSteps: [
          'Kecilkan api kompor terlebih dahulu.',
          'Tambahkan sedikit cairan hangat (air/kaldu) atau perasan jeruk nipis/lemon 1/2 sendok teh.',
          'Aduk rata selama 1 menit dan cicipi kembali sebelum menambah bumbu lain.',
        ],
        pantryRemedyUsed: null,
        culinaryReasoning: 'Menurunkan konsentrasi bumbu yang berlebih dan menyeimbangkan reseptor rasa di lidah.',
        isFallback: true,
      );
    }
    return const TasteRescueAiResponse(
      summary: 'Counterbalance with acid, starch, or mild dilution.',
      actionSteps: [
        'Turn heat to low to prevent further reduction.',
        'Add a splash of warm water or broth, or 1/2 tsp of lemon juice or vinegar.',
        'Stir thoroughly for 1 minute and taste before making further adjustments.',
      ],
      pantryRemedyUsed: null,
      culinaryReasoning: 'Dilution and acid directly cut excess flavor compounds without muddying the dish.',
      isFallback: true,
    );
  }

  final String summary;
  final List<String> actionSteps;
  final String? pantryRemedyUsed;
  final String culinaryReasoning;
  final bool isFallback;
}

class TasteRescueAiService {
  TasteRescueAiService(this._ai, {AiModelRouter? modelRouter})
      : _modelRouter = modelRouter ?? AiModelRouter();

  final FirebaseAI _ai;
  final AiModelRouter _modelRouter;

  static const responseTimeout = Duration(seconds: 15);

  Future<TasteRescueAiResponse> diagnoseAndRescue(TasteRescueAiRequest request) async {
    try {
      final prompt = _buildPrompt(request);
      final text = await _modelRouter.runWithFallback<String>(
        AiModelTask.fast,
        (modelName) async {
          final model = _ai.generativeModel(model: modelName);
          final response = await model
              .generateContent([
                Content.multi([TextPart(prompt)]),
              ])
              .timeout(responseTimeout);
          final raw = response.text;
          if (raw == null || raw.trim().isEmpty) {
            throw const FormatException('Empty response from TasteRescueAiService');
          }
          return raw;
        },
      );

      return _parseResponse(text, request.languageCode.toLowerCase().startsWith('id'));
    } catch (_) {
      return TasteRescueAiResponse.fallback(
        isIndonesian: request.languageCode.toLowerCase().startsWith('id'),
      );
    }
  }

  static String buildPromptForTesting(TasteRescueAiRequest request) =>
      _buildPrompt(request);

  static TasteRescueAiResponse parseResponseForTesting(String text, bool isIndonesian) =>
      _parseResponse(text, isIndonesian);

  static String _buildPrompt(TasteRescueAiRequest request) {
    final isIndonesian = request.languageCode.toLowerCase().startsWith('id');
    final language = isIndonesian ? 'Bahasa Indonesia' : 'English';

    final pantryList = request.availablePantryIngredients
        .where((e) => e.trim().isNotEmpty)
        .take(20)
        .join(', ');

    final recipeIngredientsList = request.recipeIngredients
        .where((e) => e.trim().isNotEmpty)
        .take(15)
        .join(', ');

    return '''
You are SLERA's master culinary emergency chef.
The user is actively cooking and encountered an urgent taste or texture accident.
Answer in $language only.

Recipe: ${request.recipeTitle}
Step ${request.currentStepNumber} of ${request.totalSteps}: ${request.currentStepInstruction}
Recipe Ingredients: ${recipeIngredientsList.isEmpty ? 'Not specified' : recipeIngredientsList}
Available in Cook's Pantry: ${pantryList.isEmpty ? 'None listed' : pantryList}
Problem: "${request.problemDescription}"

Instructions:
1. Provide a quick, direct 1-sentence summary of the fix.
2. Provide 2-3 concise, bulleted actionable steps. PRIORITIZE ingredients the cook actually has in their pantry!
3. Explain the 1-sentence food-science or culinary reasoning why this fix works.

Format your response exactly as:
SUMMARY: <1 sentence quick fix>
STEPS:
- <Step 1>
- <Step 2>
- <Step 3 (optional)>
PANTRY_USED: <Name of pantry ingredient utilized, or "None">
REASONING: <1 sentence culinary reason>
''';
  }

  static TasteRescueAiResponse _parseResponse(String text, bool isIndonesian) {
    String summary = '';
    final List<String> steps = [];
    String? pantryUsed;
    String reasoning = '';

    final lines = text.split('\n');
    String currentSection = '';

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.toUpperCase().startsWith('SUMMARY:')) {
        currentSection = 'summary';
        summary = line.substring(8).trim();
      } else if (line.toUpperCase().startsWith('STEPS:')) {
        currentSection = 'steps';
      } else if (line.toUpperCase().startsWith('PANTRY_USED:')) {
        currentSection = 'pantry';
        final val = line.substring(12).trim();
        if (val.isNotEmpty && !val.toLowerCase().contains('none') && !val.toLowerCase().contains('tidak')) {
          pantryUsed = val;
        }
      } else if (line.toUpperCase().startsWith('REASONING:')) {
        currentSection = 'reasoning';
        reasoning = line.substring(10).trim();
      } else {
        if (currentSection == 'summary' && summary.isEmpty) {
          summary = line;
        } else if (currentSection == 'steps') {
          final cleanStep = line.replaceFirst(RegExp(r'^[-*•\d.]+\s*'), '').trim();
          if (cleanStep.isNotEmpty) {
            steps.add(cleanStep);
          }
        } else if (currentSection == 'reasoning' && reasoning.isEmpty) {
          reasoning = line;
        }
      }
    }

    if (summary.isEmpty && steps.isEmpty) {
      return TasteRescueAiResponse.fallback(isIndonesian: isIndonesian);
    }

    return TasteRescueAiResponse(
      summary: summary.isNotEmpty
          ? summary
          : (isIndonesian ? 'Langkah koreksi rasa darurat' : 'Emergency taste rescue step'),
      actionSteps: steps.isNotEmpty
          ? steps
          : [
              isIndonesian
                  ? 'Kecilkan api kompor dan tambahkan sedikit cairan atau asam secara bertahap.'
                  : 'Lower the heat and add a small splash of liquid or acid gradually.'
            ],
      pantryRemedyUsed: pantryUsed,
      culinaryReasoning: reasoning.isNotEmpty
          ? reasoning
          : (isIndonesian
              ? 'Menyeimbangkan profil rasa masakan secara kimiawi.'
              : 'Chemically rebalances the sensory profile of the dish.'),
    );
  }
}
