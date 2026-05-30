import 'package:bumbu/l10n/app_localizations_en.dart';
import 'package:bumbu/l10n/app_localizations_id.dart';
import 'package:bumbu/services/notification_service.dart';
import '../../../../features/activity/domain/entities/user_notification.dart';
import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'package:dio/dio.dart';

import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../data/services/recipe_import_service.dart';
import '../../domain/entities/recipe_import_job.dart';

String _getVideoParsingFailedMessage(String? locale) {
  if (locale == 'id') {
    return 'Kami tidak dapat mengekstrak resep dari video memasak ini. Silakan verifikasi URL atau coba tempel teks resep langsung.';
  }
  return 'We couldn\'t extract the recipe from this cooking video. Please verify the URL or try copying the recipe text directly.';
}

String _getParsingVideoMessage(String? locale) {
  if (locale == 'id') {
    return 'Meningkatkan pemrosesan video dengan Magic AI... Harap tunggu beberapa detik.';
  }
  return 'Enhancing video parsing with Magic AI... Please wait a few moments.';
}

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
    return ref.watch(
      StreamProvider((ref) => service.watchLatestJob(user.id)).future,
    );
  }

  Future<void> parse(String input, {String? locale}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.value;
    if (currentJob != null && currentJob.isBusy) return;
    if (state is AsyncLoading) return;

    final sourceUrl = _extractFirstUrl(trimmed);

    if (sourceUrl != null) {
      final existing = await ref.read(findRecipeByUrlProvider)(sourceUrl);
      if (existing != null) {
        final jobId = await ref
            .read(recipeImportServiceProvider)
            .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
        await ref
            .read(recipeImportServiceProvider)
            .updateJobStatus(
              user.id,
              jobId,
              RecipeImportStatus.success,
              parsedRecipe: existing is RecipeModel
                  ? existing
                  : RecipeModel.fromMap(existing.id, {
                      'title': existing.title,
                      'description': existing.description,
                      'ingredients': existing.ingredients
                          .map(
                            (e) => {
                              'id': e.id,
                              'name': e.name,
                              'displayName': e.displayName,
                              'quantity': e.quantity,
                              'unit': e.unit,
                            },
                          )
                          .toList(),
                      'steps': existing.steps
                          .map(
                            (e) => {
                              'index': e.index,
                              'instruction': e.instruction,
                              'timers': e.timers,
                              'imageUrls': e.imageUrls,
                              'videoUrl': e.videoUrl,
                              'videoTimestamp': e.videoTimestamp,
                            },
                          )
                          .toList(),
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

    final inputHash = sha256
        .convert(
          utf8.encode(
            trimmed.toLowerCase().substring(
              0,
              trimmed.length > 500 ? 500 : trimmed.length,
            ),
          ),
        )
        .toString();
    final cachedDoc = await FirebaseFirestore.instance
        .collection('parsed_cache')
        .doc(inputHash)
        .get();

    if (cachedDoc.exists) {
      final data = cachedDoc.data()!;
      final jobId = await ref
          .read(recipeImportServiceProvider)
          .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
      await ref
          .read(recipeImportServiceProvider)
          .updateJobStatus(
            user.id,
            jobId,
            RecipeImportStatus.success,
            parsedRecipe: RecipeModel.fromMap('', data),
            reusedExistingRecipe: false,
          );
      return;
    }

    final creditAction = _creditActionForSourceUrl(sourceUrl);
    final creditResult = await ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: creditAction,
          sourceId: sourceUrl ?? inputHash,
        );

    if (!creditResult.allowed) {
      final jobId = await ref
          .read(recipeImportServiceProvider)
          .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
      await ref
          .read(recipeImportServiceProvider)
          .updateJobStatus(
            user.id,
            jobId,
            RecipeImportStatus.error,
            error: _getAiCreditDeniedMessage(locale, creditResult.reason),
          );
      return;
    }

    state = const AsyncLoading();

    final jobId = await ref
        .read(recipeImportServiceProvider)
        .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);

    unawaited(
      _runParsingJob(
        jobId,
        trimmed,
        sourceUrl,
        locale,
        user.id,
        inputHash,
        creditResult.spend,
      ),
    );
  }

  // inside recipe_parser_provider.dart

  Future<void> _runParsingJob(
    String jobId,
    String trimmed,
    String? sourceUrl,
    String? locale,
    String userId,
    String inputHash,
    AiCreditSpend? creditSpend,
  ) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      var parserInput = trimmed;
      Map<String, dynamic>? jsonLd;
      Map<String, dynamic>? backendResult;

      if (sourceUrl != null) {
        if (kDebugMode) print('PARSER: Processing Source URL: $sourceUrl');
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.processing,
        );

        final platform =
            sourceUrl.contains('youtube.com') ||
            sourceUrl.contains('youtu.be') ||
            sourceUrl.contains('tiktok.com') ||
            sourceUrl.contains('instagram.com') ||
            sourceUrl.contains('x.com') ||
            sourceUrl.contains('twitter.com') ||
            sourceUrl.contains('reddit.com') ||
            sourceUrl.contains('facebook.com') ||
            sourceUrl.contains('pinterest.com');

        if (platform) {
          if (kDebugMode) {
            print(
              'PARSER: Social video/platform link detected. Calling backend Cloud Function.',
            );
          }
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.processing,
            error: _getParsingVideoMessage(locale),
          );

          try {
            final dio = ref.read(recipeWebDioProvider);
            final response = await dio.post<Map<String, dynamic>>(
              'https://asia-southeast2-bumbu-351fc.cloudfunctions.net/scrapevideometadata',
              data: {'url': sourceUrl},
              options: Options(
                headers: {'Content-Type': 'application/json'},
                sendTimeout: const Duration(seconds: 300),
                receiveTimeout: const Duration(seconds: 300),
              ),
            );

            if (response.data != null) {
              backendResult = response.data;
              if (backendResult!['needsMoreContent'] == true) {
                final extraction = await ref
                    .read(webRecipeExtractorProvider)
                    .extract(sourceUrl);
                if (extraction != null && extraction.hasRecipeEvidence) {
                  jsonLd = extraction.recipeJson;
                  parserInput = extraction.toPromptEvidence();
                  backendResult = null; // Forces client-side Gemini execution
                }
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print(
                'PARSER: Backend Cloud Function call failed: $e. Attempting local client-side fallback.',
              );
            }
            final extraction = await ref
                .read(webRecipeExtractorProvider)
                .extract(sourceUrl);
            if (extraction != null && extraction.hasRecipeEvidence) {
              jsonLd = extraction.recipeJson;
              parserInput = extraction.toPromptEvidence();
              backendResult = null;
            } else {
              await _refundCredit(creditSpend);
              await service.updateJobStatus(
                userId,
                jobId,
                RecipeImportStatus.error,
                error: _getVideoParsingFailedMessage(locale),
              );
              return;
            }
          }
        } else {
          // Standard web page: scrape locally (Cookpad, etc.)
          final extraction = await ref
              .read(webRecipeExtractorProvider)
              .extract(sourceUrl);

          if (extraction == null || !extraction.hasRecipeEvidence) {
            await _refundCredit(creditSpend);
            final t = locale == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
            await service.updateJobStatus(
              userId,
              jobId,
              RecipeImportStatus.needsMoreContent,
              error: t.errorRecipeEvidenceMissing,
            );
            return;
          }

          jsonLd = extraction.recipeJson;
          parserInput = extraction.toPromptEvidence();
        }
      } else {
        if (kDebugMode) {
          print('PARSER: No Source URL detected, processing as raw text');
        }
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.processing,
        );
      }

      // Single high-efficiency AI processing pass
      final Map<String, dynamic> result;
      if (backendResult != null) {
        result = backendResult;
      } else {
        if (kDebugMode) print('PARSER: Sending request to Gemini...');
        final parser = ref.read(aiServiceProvider);

        final personalization = ref.read(personalizationProvider).asData?.value;
        final context = personalization != null
            ? '''
USER CONTEXT:
- Dietary: ${personalization.dietaryPreferences.join(', ')}
- Prohibitions: ${personalization.foodProhibitions.join(', ')}
- Cuisines: ${personalization.cuisinePreferences.join(', ')}
'''
            : '';

        final promptBuffer = StringBuffer();
        if (context.isNotEmpty) {
          promptBuffer.writeln(context);
        }
        if (jsonLd != null) {
          promptBuffer.writeln('STRUCTURED DATA (JSON-LD):');
          promptBuffer.writeln(json.encode(jsonLd));
          promptBuffer.writeln('---');
        }
        promptBuffer.writeln('RAW CONTEXT / SCRAPE EVIDENCE:');
        promptBuffer.writeln(parserInput);

        result = await parser.process(promptBuffer.toString(), locale: locale);
      }
      if (kDebugMode) {
        print(
          'PARSER: Gemini response received. success: ${result['needsMoreContent'] != true}',
        );
      }

      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        final t = locale == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
        final fallback = t.errorLinkUnavailable;

        await _refundCredit(creditSpend);
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason ?? fallback,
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
        await _refundCredit(creditSpend);
        final t = locale == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: t.errorNoRecipeContent,
        );
        return;
      }

      final model = RecipeModel(
        id: '',
        title: recipe.title,
        description: recipe.description,
        ingredients: recipe.ingredients,
        steps: recipe.steps,
        authorId: userId, // ✅ User UID for imported recipes (Security Rule Alignment)
        createdAt: recipe.createdAt,
        servings: recipe.servings,
        sourceType: 'imported', // ✅ Explicitly marked as imported
        sourceUrl: recipe.sourceUrl,
        sourceAuthor: recipe.sourceAuthor,
        originalLanguage: recipe.originalLanguage,
        tags: recipe.tags,
        imageUrls: recipe.imageUrls,
        videoUrl: recipe.videoUrl,
        mainImageUrl: recipe.mainImageUrl,
        thumbnailUrl: recipe.thumbnailUrl,
        hardware: recipe.hardware,
        originRegion: recipe.originRegion,
      );

      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.success,
        parsedRecipe: model,
        reusedExistingRecipe: false,
      );

      // Task 8: Add notification
      if (locale != null) {
        try {
          final t = locale == 'id'
              ? AppLocalizationsId()
              : AppLocalizationsEn();
          await NotificationService.createNotification(
            userId: userId,
            title: t.recipeParsingFinished,
            body: t.recipeParsingFinishedBody(model.title),
            type: NotificationType.system,
          );
        } catch (e) {
          if (kDebugMode) {
            print('PARSER: Notification creation failed (silently): $e');
          }
        }
      }

      unawaited(
        FirebaseFirestore.instance
            .collection('parsed_cache')
            .doc(inputHash)
            .set(
              model.toMap(includeSearchIndex: false)
                ..remove('createdAt')
                ..remove('authorId')
                ..remove('id'),
            )
            .catchError((e) {
              if (kDebugMode) {
                print('PARSER: Cache write failed (silently): $e');
              }
            }),
      );
    } catch (e) {
      await _refundCredit(creditSpend);
      var errorMessage = e.toString();
      final isAppCheckError =
          errorMessage.contains('app-check') ||
          errorMessage.contains('appcheck') ||
          errorMessage.contains('attestation failed') ||
          errorMessage.contains('403') ||
          errorMessage.contains('AppCheck');
      final isRateLimitError =
          errorMessage.contains('too-many-attempts') ||
          errorMessage.contains('too many attempts') ||
          errorMessage.contains('429');

      if (isAppCheckError) {
        errorMessage =
            'App integrity verification failed. This usually happens on release builds if App Check or Play Integrity is not fully configured. '
            'Please ensure your SHA-256 fingerprint is registered in the Firebase Console under App Check.';
      } else if (isRateLimitError) {
        errorMessage =
            'Too many attempts. You have reached a temporary rate limit. '
            'Please wait a few minutes before trying to parse another recipe.';
      } else if (errorMessage.contains('permission-denied') ||
          errorMessage.contains('PERMISSION_DENIED')) {
        // If we have a parsed recipe, it means the main operation succeeded but a background task failed.
        // We should only show this error if we don't have a result yet.
        final currentJob = state.value;
        if (currentJob?.parsedRecipe == null) {
          errorMessage =
              'Permission denied. Ensure you are signed in and have sufficient quota for AI features.';
        } else {
          // Silent failure for background tasks if main parsing succeeded
          if (kDebugMode) {
            print(
              'PARSER: Background task permission error ignored: $errorMessage',
            );
          }
          return;
        }
      }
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

  Future<void> deleteCache(String hash) async {
    try {
      await FirebaseFirestore.instance
          .collection('parsed_cache')
          .doc(hash)
          .delete();
    } catch (e) {
      if (kDebugMode) print('RecipeParserController: Cache delete failed: $e');
    }
  }

  Future<void> _refundCredit(AiCreditSpend? creditSpend) async {
    await ref.read(aiCreditServiceProvider).refund(creditSpend);
  }

  Future<void> reset() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.value;
    if (currentJob != null) {
      try {
        await ref
            .read(recipeImportServiceProvider)
            .deleteJob(user.id, currentJob.id);
      } catch (e) {
        if (kDebugMode) print('RecipeParserController: Job delete failed: $e');
      }
    }
    state = const AsyncData(null);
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
        final qty = _safeToDouble(item['quantity']);
        final unit = item['unit']?.toString() ?? '';
        final name = item['name']?.toString() ?? '';
        if (name.trim().isEmpty) continue;

        final isAsNeeded = qty == 0.0;
        final qtyLabel = qty == qty.toInt()
            ? qty.toInt().toString()
            : qty.toString();
        final displayName = isAsNeeded ? name : '$qtyLabel $unit $name'.trim();
        final note = _cleanNullableText(item['note']);
        final ingredientId = _cleanNullableText(item['ingredientId']);

        ingredients.add(
          Ingredient(
            id:
                DateTime.now().microsecondsSinceEpoch.toString() +
                ingredients.length.toString(),
            name: name,
            displayName: displayName,
            quantity: qty,
            unit: unit,
            note: note,
            ingredientId: ingredientId,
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
            for (final e in stepData['timers'] as List) {
              final v = _safeToInt(e);
              if (v > 0) timers.add(v);
            }
          } else if (stepData['duration'] != null) {
            final v = _safeToInt(stepData['duration']);
            if (v > 0) timers.add(v);
          }

          final List<String> stepImages = [];
          if (stepData['imageUrls'] is List) {
            stepImages.addAll(
              (stepData['imageUrls'] as List).map((e) => e.toString()),
            );
          } else if (stepData['imageUrl'] != null) {
            stepImages.add(stepData['imageUrl'].toString());
          }

          steps.add(
            Step(
              index: steps.length,
              instruction: instruction,
              timers: timers,
              imageUrls: stepImages,
              videoTimestamp: _safeToInt(stepData['videoTimestamp']) > 0
                  ? _safeToInt(stepData['videoTimestamp'])
                  : null,
            ),
          );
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
        .map((e) => e.toString().trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    final mainImg = result['mainImageUrl']?.toString().trim() ?? '';
    final rawImageUrls = (result['imageUrls'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final combined = _deduplicateImageUrls([
      if (mainImg.isNotEmpty) mainImg,
      ...rawImageUrls,
    ]);

    final finalMainImg = combined.isNotEmpty ? combined.first : null;
    final finalImageUrls = combined.isNotEmpty
        ? combined.sublist(1)
        : <String>[];
    final hardware = (result['hardware'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final originRegion = _cleanNullableText(result['originRegion']);

    return RecipeModel(
      id: '',
      title: result['title']?.toString() ?? 'Untitled Recipe',
      description: result['description']?.toString() ?? '',
      ingredients: ingredients,
      steps: steps,
      authorId: 'external_source',
      createdAt: DateTime.now(),
      servings: _safeToInt(result['servings'], fallback: 1),
      sourceType: 'imported',
      sourceUrl: sourceUrl,
      sourceAuthor: _cleanNullableText(result['sourceAuthor']),
      originalLanguage: originalLanguage,
      tags: tags,
      imageUrls: finalImageUrls,
      videoUrl: result['videoUrl']?.toString(),
      mainImageUrl: finalMainImg,
      thumbnailUrl: result['thumbnailUrl']?.toString(),
      hardware: hardware,
      originRegion: originRegion,
    );
  }

  String? _extractFirstUrl(String input) {
    final match = RegExp(r'https?://\S+').firstMatch(input);
    return match?.group(0)?.replaceAll(RegExp(r'[),.]+$'), '');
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

  /// Safely converts any value (num, String, null) to double.
  /// Handles fraction strings like "1/2" → 0.5.
  double _safeToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return 0.0;
      // Try direct parse first
      final direct = double.tryParse(trimmed);
      if (direct != null) return direct;
      // Try fraction: "1/2", "3/4", "1 1/2"
      final fractionMatch = RegExp(
        r'^(\d+)?\s*(\d+)/(\d+)$',
      ).firstMatch(trimmed);
      if (fractionMatch != null) {
        final whole = int.tryParse(fractionMatch.group(1) ?? '0') ?? 0;
        final num_ = int.tryParse(fractionMatch.group(2) ?? '0') ?? 0;
        final den = int.tryParse(fractionMatch.group(3) ?? '1') ?? 1;
        if (den != 0) return whole + num_ / den;
      }
    }
    return 0.0;
  }

  /// Safely converts any value (num, String, null) to int.
  int _safeToInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed =
          int.tryParse(value.trim()) ?? double.tryParse(value.trim())?.toInt();
      return parsed ?? fallback;
    }
    return fallback;
  }

  static List<String> _deduplicateImageUrls(List<String> urls) {
    final result = <String>[];
    final seenNormalized = <String>{};

    for (final url in urls) {
      if (url.isEmpty) continue;

      var normalized = url.toLowerCase().trim();

      // 1. YouTube specific deduplication (extract video ID)
      final ytMatch = RegExp(
        r'(?:youtube\.com|img\.youtube\.com|i\.ytimg\.com)\/(?:vi|shorts)\/([^/\?]+)',
      ).firstMatch(normalized);
      if (ytMatch != null) {
        final videoId = ytMatch.group(1);
        if (seenNormalized.contains('yt_$videoId')) {
          if (url.contains('maxres') &&
              !result.any(
                (r) => r.contains('maxres') && r.contains(videoId!),
              )) {
            result.removeWhere((r) => r.contains(videoId!));
            result.add(url);
          }
          continue;
        }
        seenNormalized.add('yt_$videoId');
        result.add(url);
        continue;
      }

      // 2. Query param stripping & common crop suffix detection
      var baseUri = Uri.tryParse(normalized);
      if (baseUri != null) {
        var cleanPath = baseUri.replace(queryParameters: {}).toString();
        cleanPath = cleanPath
            .replaceAll(
              RegExp(r'[-_](?:cropped|crop)(?:\d+x\d+)?(?=\.[a-z]{3,4}$)'),
              '',
            )
            .replaceAll(RegExp(r'-\d+x\d+(?=\.[a-z]{3,4}$)'), '');

        if (seenNormalized.contains(cleanPath)) {
          final isCropped =
              url.toLowerCase().contains('crop') ||
              RegExp(r'\d+x\d+').hasMatch(url);
          if (!isCropped) {
            result.removeWhere(
              (r) =>
                  r.toLowerCase().contains(cleanPath) ||
                  r.toLowerCase().contains('crop') ||
                  RegExp(r'\d+x\d+').hasMatch(r),
            );
            result.add(url);
          }
          continue;
        }
        seenNormalized.add(cleanPath);
      }

      result.add(url);
    }
    return result;
  }
}

AiCreditAction _creditActionForSourceUrl(String? sourceUrl) {
  if (sourceUrl == null) return AiCreditAction.recipeTextImport;
  final lower = sourceUrl.toLowerCase();
  final isVideoOrSocial =
      lower.contains('youtube.com') ||
      lower.contains('youtu.be') ||
      lower.contains('tiktok.com') ||
      lower.contains('instagram.com') ||
      lower.contains('x.com') ||
      lower.contains('twitter.com') ||
      lower.contains('reddit.com') ||
      lower.contains('facebook.com') ||
      lower.contains('pinterest.com');
  return isVideoOrSocial
      ? AiCreditAction.recipeVideoImport
      : AiCreditAction.recipeWebImport;
}

String _getAiCreditDeniedMessage(String? locale, AiCreditDenialReason? reason) {
  final t = locale == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
  return switch (reason) {
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.unauthenticated => t.notAuthenticated,
    AiCreditDenialReason.unavailable => t.aiCreditsUnavailable,
    _ => t.aiCreditsInsufficient,
  };
}
