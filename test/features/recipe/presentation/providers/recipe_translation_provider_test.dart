import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_translation_provider.dart';

void main() {
  group('formatRecipeTranslationError', () {
    test('maps upstream AI Studio billing and quota errors clearly', () {
      const billingError =
          'Your prepayment credits are depleted. Please go to AI Studio to add more.';
      const quotaError = 'ClientException: 429 RESOURCE_EXHAUSTED quota exceeded';

      expect(
        formatRecipeTranslationError(Exception(billingError)),
        'AI translation service is temporarily unavailable. Please try again later.',
      );
      expect(
        formatRecipeTranslationError(Exception(quotaError)),
        'AI translation service is temporarily unavailable. Please try again later.',
      );
    });

    test('preserves unrelated translation error details', () {
      const error = 'FormatException: Unexpected character';
      expect(formatRecipeTranslationError(error), error);
    });
  });
}

