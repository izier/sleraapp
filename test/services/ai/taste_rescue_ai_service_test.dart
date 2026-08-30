import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/ai/taste_rescue_ai_service.dart';

void main() {
  group('TasteRescueAiService Tests', () {
    test('buildPromptForTesting formats grounded prompt with pantry and recipe', () {
      const request = TasteRescueAiRequest(
        problemDescription: 'Added double amount of soy sauce, now it is too salty',
        recipeTitle: 'Chicken Noodle Soup',
        currentStepInstruction: 'Simmer the broth and add soy sauce',
        recipeIngredients: ['Chicken', 'Noodles', 'Soy Sauce', 'Water'],
        availablePantryIngredients: ['Potato', 'Lemon', 'Vinegar', 'Rice'],
        languageCode: 'en',
        currentStepNumber: 3,
        totalSteps: 5,
      );

      final prompt = TasteRescueAiService.buildPromptForTesting(request);

      expect(prompt, contains('Chicken Noodle Soup'));
      expect(prompt, contains('Step 3 of 5'));
      expect(prompt, contains('Added double amount of soy sauce'));
      expect(prompt, contains('Potato, Lemon, Vinegar, Rice'));
      expect(prompt, contains('English'));
      expect(prompt, contains('SUMMARY:'));
      expect(prompt, contains('STEPS:'));
      expect(prompt, contains('PANTRY_USED:'));
      expect(prompt, contains('REASONING:'));
    });

    test('parseResponseForTesting parses structured Gemini output', () {
      const sampleResponse = '''
SUMMARY: Squeeze fresh lemon juice or drop a raw potato chunk to cut the sodium.
STEPS:
- Squeeze 1/2 tsp fresh lemon juice into the simmering soup.
- If still salty, drop a peeled quartered raw potato and simmer for 8 minutes.
- Remove potato before serving.
PANTRY_USED: Lemon
REASONING: Citric acid distracts sodium receptors on the palate while raw potato starch absorbs salty liquid.
''';

      final result = TasteRescueAiService.parseResponseForTesting(
        sampleResponse,
        false,
      );

      expect(result.summary, equals('Squeeze fresh lemon juice or drop a raw potato chunk to cut the sodium.'));
      expect(result.actionSteps.length, equals(3));
      expect(result.actionSteps[0], equals('Squeeze 1/2 tsp fresh lemon juice into the simmering soup.'));
      expect(result.pantryRemedyUsed, equals('Lemon'));
      expect(result.culinaryReasoning, contains('Citric acid distracts sodium receptors'));
    });

    test('fallback response provides safe defaults', () {
      final fallbackEn = TasteRescueAiResponse.fallback(isIndonesian: false);
      expect(fallbackEn.summary.isNotEmpty, isTrue);
      expect(fallbackEn.actionSteps.length, greaterThanOrEqualTo(2));
      expect(fallbackEn.culinaryReasoning.isNotEmpty, isTrue);

      final fallbackId = TasteRescueAiResponse.fallback(isIndonesian: true);
      expect(fallbackId.summary, contains('Koreksi'));
      expect(fallbackId.actionSteps.length, greaterThanOrEqualTo(2));
    });
  });
}
