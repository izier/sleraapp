// ignore_for_file: experimental_member_use

import 'package:firebase_ai/firebase_ai.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../remote_config_service.dart';
import '../pantry/open_food_facts_service.dart';
import 'ai_model_router.dart';
import 'ai_service.dart';
import 'cooking_voice_help_service.dart';
import 'gemini_recipe_parser.dart';
import 'gemini_receipt_parser.dart';
import 'recipe_adaptation_service.dart';
import 'recipe_translation_service.dart';
import 'recipe_price_estimator_service.dart';
import 'web_recipe_extractor.dart';
import 'url_recipe_processor.dart';
import 'pantry_chef_service.dart';
import 'taste_rescue_ai_service.dart';

/// Provider for the unified [UrlRecipeProcessor] workflow coordinator.
final urlRecipeProcessorProvider = Provider<UrlRecipeProcessor>((ref) {
  final extractor = ref.watch(webRecipeExtractorProvider);
  final aiService = ref.watch(aiServiceProvider);

  return UrlRecipeProcessor(extractor: extractor, aiService: aiService);
});

final recipeWebDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 120),
      sendTimeout: kIsWeb ? null : const Duration(seconds: 120),
      receiveTimeout: const Duration(seconds: 300),
      headers: kIsWeb
          ? null
          : {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
            },
      validateStatus: (status) => status != null && status < 600,
    ),
  );
});

/// Provider for the [FirebaseAI] instance, configured with App Check.
final firebaseAIProvider = Provider<FirebaseAI>((ref) {
  return FirebaseAI.googleAI();
});

/// Provider for Remote Config-driven Gemini model selection and sticky fallback.
final aiModelRouterProvider = Provider<AiModelRouter>((ref) {
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  return AiModelRouter(remoteConfig: remoteConfig);
});

/// Provider for the Gemini model used for recipe parsing.
/// Uses Firebase Prompt Templates managed in the Firebase Console.
/// Note: Grounding with Google Search is enabled to allow the model to fetch URL content natively.
/// Provider for the Gemini model used for recipe parsing.
/// Uses Firebase Prompt Templates managed in the Firebase Console.
/// Note: Tools (Grounding) and JSON Generation Config are configured directly
/// on this Template ID inside the Firebase Console to keep the client codebase slim.
final recipeParserModelProvider = Provider<TemplateGenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.templateGenerativeModel(); // Cleaned up invalid parameters
});

/// Provider for the [AIService] implementation.
final aiServiceProvider = Provider<AIService>((ref) {
  final model = ref.watch(recipeParserModelProvider);
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  final ai = ref.watch(firebaseAIProvider);
  final dio = ref.watch(recipeWebDioProvider);
  final modelRouter = ref.watch(aiModelRouterProvider);
  return GeminiRecipeParser(
    model,
    remoteConfig.recipeParserTemplateId,
    ai,
    dio,
    modelRouter,
  );
});

final recipeTranslationServiceProvider = Provider<RecipeTranslationService>((
  ref,
) {
  return RecipeTranslationService(
    ai: ref.watch(firebaseAIProvider),
    modelRouter: ref.watch(aiModelRouterProvider),
  );
});

/// Dedicated model for adaptation using Firebase Prompt Templates.
final recipeAdaptationModelProvider = Provider<TemplateGenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.templateGenerativeModel();
});

final recipeAdaptationServiceProvider = Provider<RecipeAdaptationService>((
  ref,
) {
  final model = ref.watch(recipeAdaptationModelProvider);
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  return RecipeAdaptationService(model, remoteConfig.recipeAdapterTemplateId);
});

/// Dedicated model for receipt parsing using Firebase Prompt Templates.
final receiptParserModelProvider = Provider<TemplateGenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.templateGenerativeModel();
});

final receiptParserServiceProvider = Provider<GeminiReceiptParser>((ref) {
  final model = ref.watch(receiptParserModelProvider);
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  final ai = ref.watch(firebaseAIProvider);
  final modelRouter = ref.watch(aiModelRouterProvider);
  return GeminiReceiptParser(
    model,
    remoteConfig.receiptParserTemplateId,
    ai,
    modelRouter: modelRouter,
  );
});

final recipePriceEstimatorModelProvider = Provider<TemplateGenerativeModel>((
  ref,
) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.templateGenerativeModel();
});

final recipePriceEstimatorServiceProvider =
    Provider<RecipePriceEstimatorService>((ref) {
      final model = ref.watch(recipePriceEstimatorModelProvider);
      final remoteConfig = ref.watch(remoteConfigServiceProvider);
      return RecipePriceEstimatorService(
        model,
        remoteConfig.recipePriceEstimatorTemplateId,
      );
    });

final cookingVoiceHelpServiceProvider = Provider<CookingVoiceHelpService>((
  ref,
) {
  return CookingVoiceHelpService(
    ref.watch(firebaseAIProvider),
    modelRouter: ref.watch(aiModelRouterProvider),
  );
});

final openFoodFactsServiceProvider = Provider<OpenFoodFactsService>((ref) {
  return OpenFoodFactsService(ref.watch(recipeWebDioProvider));
});

final webRecipeExtractorProvider = Provider<WebRecipeExtractor>((ref) {
  return WebRecipeExtractor(ref.watch(recipeWebDioProvider));
});

final pantryChefServiceProvider = Provider<PantryChefService>((ref) {
  return PantryChefService(
    ref.watch(firebaseAIProvider),
    modelRouter: ref.watch(aiModelRouterProvider),
  );
});

final tasteRescueAiServiceProvider = Provider<TasteRescueAiService>((ref) {
  return TasteRescueAiService(
    ref.watch(firebaseAIProvider),
    modelRouter: ref.watch(aiModelRouterProvider),
  );
});
