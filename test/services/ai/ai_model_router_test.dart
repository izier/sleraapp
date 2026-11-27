import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/ai/ai_model_router.dart';

void main() {
  group('AiModelRouter', () {
    test('uses rolling latest defaults and deduplicates fallback chain', () {
      final router = AiModelRouter();

      expect(
        router.resolveModels(AiModelTask.fast),
        [
          'gemini-flash-lite-latest',
          'gemini-3.5-flash-lite',
          'gemini-3.8-flash',
        ],
      );
      expect(
        router.resolveModels(AiModelTask.balanced),
        [
          'gemini-flash-latest',
          'gemini-3.5-flash-lite',
          'gemini-3.8-flash',
        ],
      );
      expect(
        router.resolveModels(AiModelTask.multimodal),
        [
          'gemini-flash-latest',
          'gemini-3.5-flash-lite',
          'gemini-3.8-flash',
        ],
      );
    });

    test('reads dynamic overrides from config provider and clears sticky demotions on reset', () {
      var configuredFast = 'gemini-2.5-flash-lite-preview';
      var configuredChain = 'gemini-2.5-flash, gemini-2.5-flash-lite-preview';

      final router = AiModelRouter(
        configOverridesProvider: () => {
          'ai_model_fast': configuredFast,
          'ai_model_fallback_chain': configuredChain,
        },
      );

      expect(
        router.resolveModels(AiModelTask.fast),
        [
          'gemini-2.5-flash-lite-preview',
          'gemini-flash-lite-latest',
          'gemini-2.5-flash',
        ],
      );

      router.markModelUnsupported('gemini-2.5-flash-lite-preview');
      expect(
        router.resolveModels(AiModelTask.fast).first,
        'gemini-flash-lite-latest',
      );
      expect(
        router.resolveModels(AiModelTask.fast).last,
        'gemini-2.5-flash-lite-preview',
      );

      router.resetSessionDemotions();
      expect(
        router.resolveModels(AiModelTask.fast).first,
        'gemini-2.5-flash-lite-preview',
      );
    });

    test('runWithFallback demotes 404 unsupported model and succeeds on next candidate', () async {
      final router = AiModelRouter();
      final attempted = <String>[];

      final output = await router.runWithFallback<String>(
        AiModelTask.fast,
        (modelName) async {
          attempted.add(modelName);
          if (modelName == 'gemini-flash-lite-latest') {
            throw Exception('404 models/gemini-flash-lite-latest is not found for API version v1beta');
          }
          return 'ok:$modelName';
        },
      );

      expect(output, 'ok:gemini-3.5-flash-lite');
      expect(attempted, ['gemini-flash-lite-latest', 'gemini-3.5-flash-lite']);
      expect(
        router.demotedModelsForTesting,
        contains('gemini-flash-lite-latest'),
      );
      expect(
        router.resolveModels(AiModelTask.fast).first,
        'gemini-3.5-flash-lite',
      );
    });

    test('isUnsupportedModelError detects 404, missing model, and deprecated model errors', () {
      expect(
        AiModelRouter.isUnsupportedModelError(
          Exception('HTTP 404: models/foo not found'),
        ),
        isTrue,
      );
      expect(
        AiModelRouter.isUnsupportedModelError(
          Exception(
            'This model models/gemini-2.5-flash-lite is no longer available to new users.',
          ),
        ),
        isTrue,
      );
      expect(
        AiModelRouter.isUnsupportedModelError(
          Exception('This model is not supported in this region'),
        ),
        isTrue,
      );
      expect(
        AiModelRouter.isUnsupportedModelError(
          Exception('SocketException: Failed host lookup'),
        ),
        isFalse,
      );
    });
  });
}
