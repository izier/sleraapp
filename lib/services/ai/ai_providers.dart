import 'package:firebase_ai/firebase_ai.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../youtube/youtube_service.dart';
import 'ai_service.dart';
import 'gemini_recipe_parser.dart';
import 'recipe_adaptation_service.dart';
import 'recipe_translation_service.dart';
import 'web_recipe_extractor.dart';
import 'url_recipe_processor.dart'; // Import your new service file here

/// Provider for the unified [UrlRecipeProcessor] workflow coordinator.
final urlRecipeProcessorProvider = Provider<UrlRecipeProcessor>((ref) {
  final extractor = ref.watch(webRecipeExtractorProvider);
  final aiService = ref.watch(aiServiceProvider);

  return UrlRecipeProcessor(extractor: extractor, aiService: aiService);
});

final recipeWebDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 300),
      validateStatus: (status) => status != null && status < 600,
    ),
  );
});

final youtubeServiceProvider = Provider<YouTubeService>((ref) {
  return YouTubeService();
});

/// Provider for the [FirebaseAI] instance, configured with App Check.
final firebaseAIProvider = Provider<FirebaseAI>((ref) {
  return FirebaseAI.googleAI();
});

/// Provider for the Gemini model used for recipe parsing.
///
/// Uses gemini-2.5-flash-lite — the lowest-cost stable model as of May 2026.
/// systemInstruction is set here at the model level so it is sent once and
/// eligible for Firebase's context caching, saving tokens on every call.
/// responseMimeType forces raw JSON output; no markdown fences to strip.
/// temperature: 0.0 keeps output deterministic, reducing wasted output tokens.
/// maxOutputTokens: 1024 is enough for any realistic recipe (~600-800 tokens).
final recipeParserModelProvider = Provider<GenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.generativeModel(
    model: 'gemini-2.5-flash-lite',
    systemInstruction: Content.system(GeminiRecipeParser.systemPrompt),
    generationConfig: GenerationConfig(
      responseMimeType: 'application/json',
      maxOutputTokens: 8192,
      temperature: 0.1,
    ),
  );
});

/// Provider for the [AIService] implementation.
final aiServiceProvider = Provider<AIService>((ref) {
  final model = ref.watch(recipeParserModelProvider);
  return GeminiRecipeParser(model);
});

/// Dedicated model for translation — separate from the parser model because:
/// - It has its own system instruction (no recipe-parsing rules needed).
/// - maxOutputTokens is 2048: translated text can be longer than the source,
///   especially in verbose languages (Indonesian, German). The parser cap of
///   1024 would silently truncate large recipes and break JSON decoding.
final recipeTranslationModelProvider = Provider<GenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.generativeModel(
    model: 'gemini-2.5-flash-lite',
    systemInstruction: Content.system(RecipeTranslationService.systemPrompt),
    generationConfig: GenerationConfig(
      responseMimeType: 'application/json',
      maxOutputTokens: 8192,
      temperature: 0.1,
    ),
  );
});

final recipeTranslationServiceProvider = Provider<RecipeTranslationService>((
  ref,
) {
  final model = ref.watch(recipeTranslationModelProvider);
  return RecipeTranslationService(model);
});

final recipeAdaptationModelProvider = Provider<GenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);
  return ai.generativeModel(
    model: 'gemini-2.5-flash-lite',
    systemInstruction: Content.system(RecipeAdaptationService.systemPrompt),
    generationConfig: GenerationConfig(
      responseMimeType: 'application/json',
      maxOutputTokens: 8192,
      temperature: 0.1,
    ),
  );
});

final recipeAdaptationServiceProvider = Provider<RecipeAdaptationService>((
  ref,
) {
  final model = ref.watch(recipeAdaptationModelProvider);
  return RecipeAdaptationService(model);
});

final webRecipeExtractorProvider = Provider<WebRecipeExtractor>((ref) {
  return WebRecipeExtractor(
    ref.watch(recipeWebDioProvider),
    youtubeService: ref.watch(youtubeServiceProvider),
  );
});
