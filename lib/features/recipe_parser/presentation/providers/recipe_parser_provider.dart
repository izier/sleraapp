import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../data/services/recipe_import_service.dart';
import '../../domain/entities/recipe_import_job.dart';

final recipeParserControllerProvider =
AsyncNotifierProvider<RecipeParserController, RecipeImportJob?>(
  RecipeParserController.new,
);

final isImportSheetVisibleProvider = StateProvider<bool>((ref) => false);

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

    if (user.dailyAiUsage >= 20) {
      final jobId = await ref.read(recipeImportServiceProvider).createJob(
        userId: user.id,
        input: trimmed,
        sourceUrl: null,
      );
      await ref.read(recipeImportServiceProvider).updateJobStatus(
        user.id,
        jobId,
        RecipeImportStatus.error,
        error: 'Daily AI limit reached (20 imports). Please try again tomorrow.',
      );
      return;
    }

    final currentJob = state.value;
    if (currentJob != null && currentJob.isBusy) return;

    final sourceUrl = _extractFirstUrl(trimmed);

    if (sourceUrl != null) {
      final existing = await ref.read(findRecipeByUrlProvider)(sourceUrl);
      if (existing != null) {
        final jobId = await ref.read(recipeImportServiceProvider).createJob(
          userId: user.id,
          input: trimmed,
          sourceUrl: sourceUrl,
        );
        await ref.read(recipeImportServiceProvider).updateJobStatus(
          user.id,
          jobId,
          RecipeImportStatus.success,
          parsedRecipe: existing is RecipeModel ? existing : RecipeModel.fromMap(existing.id, {
            'title': existing.title,
            'description': existing.description,
            'ingredients': existing.ingredients.map((e) => {
              'id': e.id,
              'name': e.name,
              'displayName': e.displayName,
              'quantity': e.quantity,
              'unit': e.unit,
            }).toList(),
            'steps': existing.steps.map((e) => {
              'index': e.index,
              'instruction': e.instruction,
              'timers': e.timers,
              'imageUrls': e.imageUrls,
              'videoUrl': e.videoUrl,
              'videoTimestamp': e.videoTimestamp,
            }).toList(),
            'authorId': existing.authorId,
            'createdAt': existing.createdAt,
            'servings': existing.servings,
            'sourceType': existing.sourceType,
            'sourceUrl': existing.sourceUrl,
            'sourceAuthor': existing.sourceAuthor,
            'originalLanguage': existing.originalLanguage,
            'tags': existing.tags,
            'imageUrls': existing.imageUrls,
            'videoUrl': existing.videoUrl,
            'mainImageUrl': existing.mainImageUrl,
            'thumbnailUrl': existing.thumbnailUrl,
            'translations': existing.translations,
          }),
          reusedExistingRecipe: true,
        );
        return;
      }
    }

    final inputHash = sha256.convert(utf8.encode(trimmed.toLowerCase().substring(0, trimmed.length > 500 ? 500 : trimmed.length))).toString();
    final cachedDoc = await FirebaseFirestore.instance.collection('parsed_cache').doc(inputHash).get();

    if (cachedDoc.exists) {
      final data = cachedDoc.data()!;
      final jobId = await ref.read(recipeImportServiceProvider).createJob(
        userId: user.id,
        input: trimmed,
        sourceUrl: sourceUrl,
      );
      await ref.read(recipeImportServiceProvider).updateJobStatus(
        user.id,
        jobId,
        RecipeImportStatus.success,
        parsedRecipe: RecipeModel.fromMap('', data),
        reusedExistingRecipe: false,
      );
      return;
    }

    state = const AsyncLoading();

    final jobId = await ref.read(recipeImportServiceProvider).createJob(
      userId: user.id,
      input: trimmed,
      sourceUrl: sourceUrl,
    );

    unawaited(_runParsingJob(jobId, trimmed, sourceUrl, locale, user.id, inputHash));
  }

  Future<void> _runParsingJob(
      String jobId,
      String trimmed,
      String? sourceUrl,
      String? locale,
      String userId,
      String inputHash,
      ) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      var parserInput = trimmed;
      Map<String, dynamic>? jsonLd;

      if (sourceUrl != null) {
        final extraction = await ref
            .read(webRecipeExtractorProvider)
            .extract(sourceUrl);

        if (extraction == null && _isLinkOnlyInput(trimmed, sourceUrl)) {
          parserInput =
          'URL ONLY: $sourceUrl\nNote: Fetching content failed. Try to identify if you know this recipe or return needsMoreContent.';
        } else if (extraction != null) {
          jsonLd = extraction.recipeJson;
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

      Map<String, dynamic> result;

      if (jsonLd != null &&
          jsonLd['recipeIngredient'] is List &&
          jsonLd['recipeInstructions'] is List) {
        // Instead of bypass, we use AI to refine the JSON-LD content,
        // specifically to extract timers and normalize ingredients which JSON-LD often misses.
        await ref.read(authStateProvider.notifier).incrementAiUsage();
        final parser = ref.read(aiServiceProvider);
        
        final refinedInput = '''
JSON-LD Evidence:
${json.encode(jsonLd)}

Please parse this recipe. Use the JSON-LD as primary evidence for title/ingredients/steps, 
but ensure you extract all timers/durations from the step instructions and normalize the quantities.
''';
        result = await parser.process(refinedInput, locale: locale);
        
        try {
          final tags = await parser.generateTags(result['title'], result['description']);
          if (tags.isNotEmpty) {
            result['tags'] = tags;
          }
        } catch (_) {}
      } else {
        await ref.read(authStateProvider.notifier).incrementAiUsage();
        final parser = ref.read(aiServiceProvider);
        result = await parser.process(parserInput, locale: locale);
      }

      if (result['needsMoreContent'] == true) {
        var reason = result['reason']?.toString() ??
            'Paste the caption, recipe text, or shared content from the source.';

        final lowerInput = trimmed.toLowerCase();
        if (lowerInput.contains('tiktok.com') || lowerInput.contains('instagram.com')) {
          reason = 'BUMBU could not automatically read the caption from this video. Please copy and paste the ingredients/steps from the video description here.';
        } else if (lowerInput.contains('youtube.com') || lowerInput.contains('youtu.be')) {
          reason = 'No recipe found in the YouTube description. Please paste the recipe details here.';
        }

        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason,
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
          'No recipe content found at this link. Make sure it points to a recipe with ingredients and steps.',
        );
        return;
      }

      final model = RecipeModel(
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
        tags: recipe.tags,
        imageUrls: recipe.imageUrls,
        videoUrl: recipe.videoUrl,
        mainImageUrl: recipe.mainImageUrl,
        thumbnailUrl: recipe.thumbnailUrl,
      );

      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.success,
        parsedRecipe: model,
        reusedExistingRecipe: false,
      );

      unawaited(FirebaseFirestore.instance.collection('parsed_cache').doc(inputHash).set(
          model.toMap()..remove('createdAt')..remove('authorId')..remove('id')
      ));
    } catch (e) {
      final errorMessage = e.toString();
      try {
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: errorMessage,
        );
      } catch (firestoreError) {
        if (kDebugMode) {
          print('CRITICAL PARSING ERROR: $errorMessage');
          print('FIRESTORE UPDATE FAILED: $firestoreError');
        }
      }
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

  Future<void> stop() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.value;
    if (currentJob != null && currentJob.isBusy) {
      await ref
          .read(recipeImportServiceProvider)
          .deleteJob(user.id, currentJob.id);
    }
  }

  RecipeModel _recipeFromResult(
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
        final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
        final unit = item['unit']?.toString() ?? '';
        final name = item['name']?.toString() ?? '';
        if (name.trim().isEmpty) continue;

        final isAsNeeded = qty == 0.0;
        final qtyLabel =
        qty == qty.toInt() ? qty.toInt().toString() : qty.toString();
        final displayName =
        isAsNeeded ? name : '$qtyLabel $unit $name'.trim();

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
        final stepData = parsedSteps[i];
        if (stepData is Map) {
          final instruction = stepData['instruction']?.toString().trim() ?? '';
          if (instruction.isEmpty) continue;

          final List<int> timers = [];
          if (stepData['timers'] is List) {
            timers.addAll((stepData['timers'] as List).map((e) => (e as num).toInt()));
          } else if (stepData['duration'] is num) {
            timers.add((stepData['duration'] as num).toInt());
          }

          final List<String> stepImages = [];
          if (stepData['imageUrls'] is List) {
            stepImages.addAll((stepData['imageUrls'] as List).map((e) => e.toString()));
          } else if (stepData['imageUrl'] != null) {
            stepImages.add(stepData['imageUrl'].toString());
          }

          steps.add(Step(
            index: steps.length,
            instruction: instruction,
            timers: timers,
            imageUrls: stepImages,
            videoTimestamp: (stepData['videoTimestamp'] as num?)?.toInt(),
          ));
        } else {
          final instruction = stepData.toString().trim();
          if (instruction.isEmpty) continue;
          steps.add(Step(index: steps.length, instruction: instruction));
        }
      }
    }

    final sourceUrl = detectedSourceUrl;
    final originalLanguage =
    result['originalLanguage']?.toString().trim().isNotEmpty == true
        ? result['originalLanguage'].toString().trim()
        : fallbackLanguage;

    final tags = (result['tags'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final imageUrls = (result['imageUrls'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return RecipeModel(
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
      tags: tags,
      imageUrls: imageUrls,
      videoUrl: result['videoUrl']?.toString(),
      mainImageUrl: result['mainImageUrl']?.toString(),
      thumbnailUrl: result['thumbnailUrl']?.toString(),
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