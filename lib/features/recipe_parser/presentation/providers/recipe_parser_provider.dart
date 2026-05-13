import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../data/services/recipe_import_service.dart';
import '../../domain/entities/recipe_import_job.dart';

final recipeParserControllerProvider =
    AsyncNotifierProvider<RecipeParserController, RecipeImportJob?>(
      RecipeParserController.new,
    );

class RecipeParserController extends AsyncNotifier<RecipeImportJob?> {
  @override
  Future<RecipeImportJob?> build() async {
    final user = ref.watch(authStateProvider).value;
    if (user == null) return null;

    final service = ref.watch(recipeImportServiceProvider);
    return ref.watch(StreamProvider((ref) => service.watchLatestJob(user.id)).future);
  }

  Future<void> parse(String input, {String? locale}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final service = ref.read(recipeImportServiceProvider);
    final sourceUrl = _extractFirstUrl(trimmed);

    final jobId = await service.createJob(
      userId: user.id,
      input: trimmed,
      sourceUrl: sourceUrl,
    );

    // Run the parsing process "in background"
    unawaited(_runParsingJob(jobId, trimmed, sourceUrl, locale, user.id));
  }

  Future<void> _runParsingJob(
    String jobId,
    String trimmed,
    String? sourceUrl,
    String? locale,
    String userId,
  ) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      var parserInput = trimmed;
      if (sourceUrl != null) {
        final existing = await ref.read(findRecipeByUrlProvider)(sourceUrl);
        if (existing != null) {
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.success,
            parsedRecipe:
                existing is RecipeModel
                    ? existing
                    : RecipeModel.fromMap(existing.id, {
                      'title': existing.title,
                      'description': existing.description,
                      'ingredients': [], // Simplification for existing check
                      'steps': [],
                      'authorId': existing.authorId,
                      'createdAt': existing.createdAt,
                      'servings': existing.servings,
                      'sourceType': existing.sourceType,
                      'sourceUrl': existing.sourceUrl,
                      'sourceAuthor': existing.sourceAuthor,
                      'originalLanguage': existing.originalLanguage,
                    }), // We should ideally have a better mapper
            reusedExistingRecipe: true,
          );
          return;
        }

        final extraction = await ref
            .read(webRecipeExtractorProvider)
            .extract(sourceUrl);

        if (extraction == null && _isLinkOnlyInput(trimmed, sourceUrl)) {
          parserInput =
              'URL ONLY: $sourceUrl\nNote: Fetching content failed. Try to identify if you know this recipe or return needsMoreContent.';
        } else if (extraction != null) {
          parserInput = [
            extraction.toPromptEvidence(),
            if (!_isLinkOnlyInput(trimmed, sourceUrl)) ...[
              'USER PROVIDED EXTRA TEXT:',
              trimmed,
            ],
          ].join('\n');
        }

        await service.updateJobStatus(userId, jobId, RecipeImportStatus.processing);
      } else {
        await service.updateJobStatus(userId, jobId, RecipeImportStatus.processing);
      }

      final parser = ref.read(aiServiceProvider);
      final result = await parser.process(parserInput, locale: locale);

      if (result['needsMoreContent'] == true) {
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error:
              result['reason']?.toString() ??
              'Paste the caption, recipe text, or shared content from the source.',
        );
        return;
      }

      final recipe = _recipeFromResult(
        result,
        input: trimmed,
        detectedSourceUrl: sourceUrl,
        fallbackLanguage: locale ?? 'en',
      );

      if (recipe.ingredients.isEmpty || recipe.steps.isEmpty) {
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error:
              'The parser could not find enough real recipe content. Paste the caption, ingredients, or steps from the source.',
        );
        return;
      }

      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.success,
        parsedRecipe:
            RecipeModel(
              id: '',
              title: recipe.title,
              description: recipe.description,
              ingredients: recipe.ingredients,
              steps: recipe.steps,
              authorId: recipe.authorId,
              createdAt: recipe.createdAt,
              servings: recipe.servings,
              sourceType: recipe.sourceType,
              sourceUrl: recipe.sourceUrl,
              sourceAuthor: recipe.sourceAuthor,
              originalLanguage: recipe.originalLanguage,
            ),
        reusedExistingRecipe: false,
      );
    } catch (e) {
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.error,
        error: e.toString(),
      );
    }
  }

  Future<void> reset() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.value;
    if (currentJob != null) {
      await ref.read(recipeImportServiceProvider).deleteJob(user.id, currentJob.id);
    }
  }

  Recipe _recipeFromResult(
    Map<String, dynamic> result, {
    required String input,
    required String? detectedSourceUrl,
    required String fallbackLanguage,
  }) {
    final ingredients = <Ingredient>[];
    final parsedIngredients = result['ingredients'];
    if (parsedIngredients is List) {
      for (final item in parsedIngredients) {
        if (item is! Map) continue;
        final qty = double.tryParse(item['quantity']?.toString() ?? '1') ?? 1.0;
        final unit = item['unit']?.toString() ?? '';
        final name = item['name']?.toString() ?? '';
        if (name.trim().isEmpty) continue;

        final isAsNeeded = qty == 0.0 && unit.toLowerCase() == 'secukupnya';
        final qtyLabel =
            qty == qty.toInt() ? qty.toInt().toString() : qty.toString();
        final displayName =
            isAsNeeded ? '$unit $name'.trim() : '$qtyLabel $unit $name'.trim();

        ingredients.add(
          Ingredient(
            id:
                DateTime.now().microsecondsSinceEpoch.toString() +
                ingredients.length.toString(),
            name: name,
            displayName: displayName,
            quantity: qty,
            unit: unit,
          ),
        );
      }
    }

    final steps = <Step>[];
    final parsedSteps = result['steps'];
    if (parsedSteps is List) {
      for (var i = 0; i < parsedSteps.length; i++) {
        final instruction = parsedSteps[i].toString().trim();
        if (instruction.isEmpty) continue;
        steps.add(Step(index: steps.length, instruction: instruction));
      }
    }

    final sourceUrl = detectedSourceUrl;
    final originalLanguage =
        result['originalLanguage']?.toString().trim().isNotEmpty == true
        ? result['originalLanguage'].toString().trim()
        : fallbackLanguage;

    return Recipe(
      id: '',
      title: result['title']?.toString() ?? 'Untitled Recipe',
      description: result['description']?.toString() ?? '',
      ingredients: ingredients,
      steps: steps,
      authorId: 'external_source',
      createdAt: DateTime.now(),
      servings: (result['servings'] as num?)?.toInt() ?? 1,
      sourceType: 'imported',
      sourceUrl: sourceUrl,
      sourceAuthor: _cleanNullableText(result['sourceAuthor']),
      originalLanguage: originalLanguage,
    );
  }

  String? _extractFirstUrl(String input) {
    final match = RegExp(r'https?:\/\/[^\s]+').firstMatch(input);
    return match?.group(0)?.replaceAll(RegExp(r'[),.]+$'), '');
  }

  bool _isLinkOnlyInput(String input, String sourceUrl) {
    final withoutUrl = input.replaceFirst(sourceUrl, '').trim();
    return withoutUrl.isEmpty;
  }

  String? _cleanNullableText(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    final lower = text.toLowerCase();
    if (lower == 'null' ||
        lower == 'unknown' ||
        lower == 'original creator name' ||
        lower == 'creator' ||
        lower == 'source author') {
      return null;
    }
    return text;
  }
}
