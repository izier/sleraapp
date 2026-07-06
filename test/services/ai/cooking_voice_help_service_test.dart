import 'package:slera/services/ai/cooking_voice_help_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CookingVoiceHelpService', () {
    test('builds grounded Indonesian substitution prompt', () {
      const request = CookingVoiceHelpRequest(
        intent: CookingVoiceHelpIntent.substitutionHelp,
        languageCode: 'id',
        recipeTitle: 'Ayam kecap',
        currentStepNumber: 2,
        totalSteps: 5,
        currentStepInstruction: 'Tumis bawang sampai harum.',
        ingredients: ['ayam', 'bawang putih', 'kecap manis'],
        servings: 4,
        subject: 'kecap manis',
      );

      final prompt = CookingVoiceHelpService.buildPromptForTesting(request);

      expect(prompt, contains('Bahasa Indonesia'));
      expect(prompt, contains('Ayam kecap'));
      expect(prompt, contains('Tumis bawang sampai harum.'));
      expect(prompt, contains('kecap manis'));
      expect(prompt, contains('one or two sentences'));
      expect(prompt, contains('no markdown'));
    });

    test('builds scaling prompt with current serving count', () {
      const request = CookingVoiceHelpRequest(
        intent: CookingVoiceHelpIntent.scaleServings,
        languageCode: 'en',
        recipeTitle: 'Tomato pasta',
        currentStepNumber: 1,
        totalSteps: 3,
        currentStepInstruction: 'Simmer the sauce.',
        ingredients: ['tomato', 'pasta', 'basil'],
        servings: 2,
      );

      final prompt = CookingVoiceHelpService.buildPromptForTesting(request);

      expect(prompt, contains('English'));
      expect(prompt, contains('from 2 serving(s)'));
      expect(prompt, contains('Tomato pasta'));
      expect(prompt, contains('tomato, pasta, basil'));
    });

    test('sanitizes markdown and whitespace for spoken output', () {
      final result = CookingVoiceHelpService.sanitizeResponseForTesting(
        '## Tip\n- Use *lime* instead.  \nIt works `well`.',
      );

      expect(result, 'Tip Use lime instead. It works well.');
    });

    test('returns a fallback when response is empty', () {
      final result = CookingVoiceHelpService.sanitizeResponseForTesting('   ');

      expect(result, 'Sorry, I could not prepare cooking help right now.');
    });

    test('shortens long answers at a sentence boundary', () {
      final text = '${'A helpful sentence. ' * 12}This should not remain.';
      final result = CookingVoiceHelpService.sanitizeResponseForTesting(text);

      expect(result.length, lessThanOrEqualTo(360));
      expect(result.endsWith('.'), isTrue);
    });
  });
}
