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
import '../../../recipe/domain/entities/recipe.dart';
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

    // Quota Check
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
    if (currentJob != null && currentJob.isBusy) return; // Prevent concurrent parsing

    final sourceUrl = _extractFirstUrl(trimmed);

    // URL Cache Guard (check BEFORE extraction or AI)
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
            'ingredients': existing.ingredients,
            'steps': existing.steps,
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
          }),
          reusedExistingRecipe: true,
        );
        return;
      }
    }

    // Text Hashing Deduplication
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

    // Set initial loading state manually to prevent flickering before Firestore sync
    state = const AsyncLoading();

    final jobId = await ref.read(recipeImportServiceProvider).createJob(
      userId: user.id,
      input: trimmed,
      sourceUrl: sourceUrl,
    );

    // Run the parsing process "in background"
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

      // JSON-LD Short-circuit
      if (jsonLd != null && 
          jsonLd['recipeIngredient'] is List && 
          jsonLd['recipeInstructions'] is List) {
        // Map directly from JSON-LD if complete
        result = _mapJsonLdToBumbu(jsonLd, sourceUrl);
      } else {
        // Call AI and increment usage
        await ref.read(authStateProvider.notifier).incrementAiUsage();
        final parser = ref.read(aiServiceProvider);
        result = await parser.process(parserInput, locale: locale);
      }

      if (result['needsMoreContent'] == true) {
        var reason = result['reason']?.toString() ??
              'Paste the caption, recipe text, or shared content from the source.';
        
        // Enhance reason for specific platforms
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
              tags: recipe.tags,
              imageUrls: recipe.imageUrls,
              videoUrl: recipe.videoUrl,
              mainImageUrl: recipe.mainImageUrl,
              thumbnailUrl: recipe.thumbnailUrl,
            ),
        reusedExistingRecipe: false,
      );

      // Cache the result globally
      unawaited(FirebaseFirestore.instance.collection('parsed_cache').doc(inputHash).set(
        (recipe as RecipeModel).toMap()..remove('createdAt')..remove('authorId')..remove('id')
      ));
    } catch (e) {
      // Safely handle any exception, ensuring we don't pass raw JS objects to Firebase or UI
      final errorMessage = e.toString();
      try {
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: errorMessage,
        );
      } catch (firestoreError) {
        // If updating Firestore fails too, log both to console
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
        final stepData = parsedSteps[i];
        if (stepData is Map) {
          final instruction = stepData['instruction']?.toString().trim() ?? '';
          if (instruction.isEmpty) continue;
          
          steps.add(Step(
            index: steps.length,
            instruction: instruction,
            duration: (stepData['duration'] as num?)?.toInt(),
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

  Map<String, dynamic> _mapJsonLdToBumbu(Map<String, dynamic> json, String? url) {
    // Map standard JSON-LD (Schema.org) to Bumbu JSON format
    return {
      'title': json['name']?.toString() ?? 'Untitled Recipe',
      'description': json['description']?.toString() ?? '',
      'originalLanguage': 'en', // Default, AI can refine later if needed
      'servings': _parseServings(json['recipeYield']),
      'sourceAuthor': _parseAuthor(json['author']),
      'sourceUrl': url,
      'tags': ['Imported', 'JSON-LD'],
      'mainImageUrl': _parseImage(json['image']),
      'ingredients': (json['recipeIngredient'] as List? ?? []).map((e) => {
        'name': e.toString(),
        'quantity': 1.0, // Needs AI for real parsing, but this is Rp 0
        'unit': 'pcs',
      }).toList(),
      'steps': (json['recipeInstructions'] as List? ?? []).map((e) => {
        'instruction': _parseInstruction(e),
      }).toList(),
    };
  }

  int _parseServings(dynamic yield) {
    if (yield is num) return yield.toInt();
    if (yield is String) {
      return int.tryParse(RegExp(r'\d+').firstMatch(yield)?.group(0) ?? '1') ?? 1;
    }
    return 1;
  }

  String? _parseAuthor(dynamic author) {
    if (author is String) return author;
    if (author is Map) return author['name']?.toString();
    if (author is List && author.isNotEmpty) return _parseAuthor(author.first);
    return null;
  }

  String? _parseImage(dynamic image) {
    if (image is String) return image;
    if (image is Map) return image['url']?.toString();
    if (image is List && image.isNotEmpty) return _parseImage(image.first);
    return null;
  }

  String _parseInstruction(dynamic instr) {
    if (instr is String) return instr;
    if (instr is Map) return instr['text']?.toString() ?? '';
    return '';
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
