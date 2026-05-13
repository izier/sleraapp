import 'package:firebase_ai/firebase_ai.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ai_service.dart';
import 'gemini_recipe_parser.dart';
import 'recipe_translation_service.dart';
import 'web_recipe_extractor.dart';

final recipeWebDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );
});

/// Provider for the [FirebaseAI] instance, configured with App Check.
final firebaseAIProvider = Provider<FirebaseAI>((ref) {
  // Use .googleAI() or .vertexAI() instead of .instance
  return FirebaseAI.googleAI();
});

/// Provider for the Gemini Model used for recipe parsing.
final recipeParserModelProvider = Provider<GenerativeModel>((ref) {
  final ai = ref.watch(firebaseAIProvider);

  // Using Gemini 3 Flash Live for its high throughput (unlimited RPM, larger TPM)
  // Internal AppCheck handling is automatic once activated in bootstrap.
  return ai.generativeModel(
    model: 'gemini-2.5-flash',
  );
});

/// Provider for the [AIService] implementation.
final aiServiceProvider = Provider<AIService>((ref) {
  final model = ref.watch(recipeParserModelProvider);
  return GeminiRecipeParser(model);
});

final recipeTranslationServiceProvider = Provider<RecipeTranslationService>((
  ref,
) {
  final model = ref.watch(recipeParserModelProvider);
  return RecipeTranslationService(model);
});

final webRecipeExtractorProvider = Provider<WebRecipeExtractor>((ref) {
  return WebRecipeExtractor(ref.watch(recipeWebDioProvider));
});
