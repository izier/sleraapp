import 'package:slera/l10n/app_localizations_en.dart';
import 'package:slera/l10n/app_localizations_id.dart';
import 'package:slera/services/notification_service.dart';
import 'package:slera/services/firebase/notification_service.dart'
    hide NotificationService;
import '../../../../features/activity/domain/entities/user_notification.dart';
import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/recipe_price_estimator_service.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../../shopping/domain/services/generated_ingredient_price_cache_service.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../data/services/recipe_import_service.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../domain/services/recipe_import_input.dart';

final recipeParserControllerProvider =
    AsyncNotifierProvider<RecipeParserController, RecipeImportJob?>(
      RecipeParserController.new,
    );

final latestRecipeImportJobProvider = StreamProvider.autoDispose
    .family<RecipeImportJob?, String>((ref, userId) {
      final service = ref.watch(recipeImportServiceProvider);
      return service.watchLatestJob(userId);
    });

final isImportSheetVisibleProvider = StateProvider<bool>((ref) => false);

class RecipeParserController extends AsyncNotifier<RecipeImportJob?> {
  @override
  Future<RecipeImportJob?> build() async {
    final user = ref.watch(authStateProvider).value;
    if (user == null) return null;

    final latestJobProvider = latestRecipeImportJobProvider(user.id);
    ref.listen<AsyncValue<RecipeImportJob?>>(latestJobProvider, (
      previous,
      next,
    ) {
      if (next.hasValue) {
        state = AsyncData(next.value);
        return;
      }
      if (next.hasError) {
        state = AsyncError(next.error!, next.stackTrace ?? StackTrace.current);
      }
    }, fireImmediately: true);

    return ref.read(latestJobProvider).asData?.value;
  }

  Future<void> parse(String input, {String? locale}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.value;
    if (currentJob != null && currentJob.isBusy) return;
    if (state is AsyncLoading) return;

    final t = _localizationsFor(locale);
    final sourceUrl = recipeImportUrlFromInput(trimmed);

    if (sourceUrl == null) {
      await _rejectBeforeSpend(
        user.id,
        trimmed,
        null,
        t.errorRecipeUrlRequired,
      );
      return;
    }

    Recipe? existing;
    try {
      existing = await ref.read(findRecipeByUrlProvider)(sourceUrl);
    } catch (e) {
      Logger.warn('Recipe duplicate check by URL skipped: $e');
    }
    if (existing != null) {
      final jobId = await ref
          .read(recipeImportServiceProvider)
          .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
      await ref
          .read(recipeImportServiceProvider)
          .updateJobStatus(
            user.id,
            jobId,
            RecipeImportStatus.imported,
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
                            'note': e.note,
                            'ingredientId': e.ingredientId,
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
                            'videoUrls': e.videoUrls,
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
            importedRecipeId: existing.id,
            reusedExistingRecipe: true,
          );
      return;
    }

    final inputHash = sha256
        .convert(
          utf8.encode(
            sourceUrl.toLowerCase().substring(
              0,
              sourceUrl.length > 500 ? 500 : sourceUrl.length,
            ),
          ),
        )
        .toString();
    DocumentSnapshot<Map<String, dynamic>>? cachedDoc;
    try {
      cachedDoc = await FirebaseFirestore.instance
          .collection('parsed_cache')
          .doc(inputHash)
          .get();
    } catch (e) {
      Logger.warn('Parser cache read skipped: $e');
    }

    if (cachedDoc != null && cachedDoc.exists && cachedDoc.data() != null) {
      final data = cachedDoc.data()!;
      final jobId = await ref
          .read(recipeImportServiceProvider)
          .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
      final cachedRecipe = RecipeModel.fromMap(
        '',
        data,
      ).copyWith(authorId: 'external_source');
      final priceEstimates = await _estimateNationalPricesForJob(
        recipe: cachedRecipe,
        userId: user.id,
      );
      await _completeParsedRecipeImport(
        userId: user.id,
        jobId: jobId,
        recipe: cachedRecipe,
        nationalPriceEstimates: priceEstimates,
        locale: locale,
      );
      return;
    }

    final requiredFeature = isVideoRecipeSourceUrl(sourceUrl)
        ? AppFeature.aiRecipeParserVideo
        : AppFeature.aiRecipeParserWeb;
    final accessStatus = ref
        .read(featureFlagServiceProvider)
        .checkAccess(requiredFeature, userTier: user.subscriptionTier);
    if (!accessStatus.isAvailable) {
      final message = accessStatus.isGloballyDisabled
          ? '${requiredFeature.displayName} is temporarily unavailable.'
          : 'Upgrade your plan to use ${requiredFeature.displayName}.';
      await _rejectBeforeSpend(
        user.id,
        trimmed,
        sourceUrl,
        message,
        status: RecipeImportStatus.error,
      );
      return;
    }

    final creditResult = await ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: _creditActionForSourceUrl(sourceUrl),
          sourceId: sourceUrl,
        );

    if (!creditResult.allowed) {
      await _rejectBeforeSpend(
        user.id,
        trimmed,
        sourceUrl,
        _getAiCreditDeniedMessage(locale, creditResult.reason),
        status: RecipeImportStatus.error,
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

  Future<void> _rejectBeforeSpend(
    String userId,
    String input,
    String? sourceUrl,
    String message, {
    RecipeImportStatus status = RecipeImportStatus.needsMoreContent,
  }) async {
    final jobId = await ref
        .read(recipeImportServiceProvider)
        .createJob(userId: userId, input: input, sourceUrl: sourceUrl);
    await ref
        .read(recipeImportServiceProvider)
        .updateJobStatus(userId, jobId, status, error: message);
  }

  Future<void> _runParsingJob(
    String jobId,
    String trimmed,
    String sourceUrl,
    String? locale,
    String userId,
    String inputHash,
    AiCreditSpend? creditSpend,
  ) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      var parserInput = trimmed;
      final sharedText = recipeImportAdditionalContextFromInput(trimmed);
      Map<String, dynamic>? jsonLd;

      if (kDebugMode) print('PARSER: Processing Source URL: $sourceUrl');
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.processing,
      );

      if (_isVideoOnlyRecipeSource(sourceUrl)) {
        // 1. Try client-side metadata, transcript, or native YouTube video inspection first.
        final extraction = await ref
            .read(webRecipeExtractorProvider)
            .extract(sourceUrl);

        final canTryClientVideoParse =
            (extraction != null &&
                (extraction.hasRecipeEvidence ||
                    extraction.videoPlatform == 'youtube')) ||
            (sharedText != null && sharedText.isNotEmpty);

        if (canTryClientVideoParse) {
          if (kDebugMode) {
            print(
              'PARSER: Attempting client Gemini video/evidence parse for $sourceUrl...',
            );
          }
          final parser = ref.read(aiServiceProvider);
          final evidenceBuffer = StringBuffer();
          if (extraction != null) {
            evidenceBuffer.writeln(extraction.toPromptEvidence());
          } else {
            evidenceBuffer.writeln('SOURCE URL: $sourceUrl');
          }
          if (sharedText != null && sharedText.isNotEmpty) {
            evidenceBuffer
              ..writeln('USER SHARED CAPTION / TEXT:')
              ..writeln(sharedText);
          }

          Map<String, dynamic>? clientResult;
          try {
            clientResult = await parser.process(
              evidenceBuffer.toString(),
              locale: locale,
            );
          } catch (e) {
            Logger.warn(
              'PARSER: Client video parse attempt failed; falling back to backend: $e',
            );
          }

          if (clientResult != null && clientResult['needsMoreContent'] != true) {
            final recipe = _recipeFromResult(
              clientResult,
              input: trimmed,
              detectedSourceUrl: sourceUrl,
              fallbackLanguage: locale ?? 'en',
            );

            if (recipe.ingredients.isNotEmpty && recipe.steps.isNotEmpty) {
              final model = RecipeModel(
                id: '',
                title: recipe.title,
                description: recipe.description,
                ingredients: recipe.ingredients,
                steps: recipe.steps,
                authorId: recipe.authorId,
                createdAt: recipe.createdAt,
                servings: recipe.servings,
                sourceType: 'imported',
                sourceUrl: recipe.sourceUrl,
                sourceAuthor: recipe.sourceAuthor ?? extraction?.author,
                originalLanguage: recipe.originalLanguage,
                visibility: 'public',
                tags: recipe.tags,
                imageUrls: recipe.imageUrls,
                videoUrl: recipe.videoUrl,
                mainImageUrl:
                    recipe.mainImageUrl ??
                    (extraction?.metaImages?.isNotEmpty == true
                        ? extraction!.metaImages!.first
                        : null),
                thumbnailUrl:
                    recipe.thumbnailUrl ??
                    (extraction?.metaImages?.isNotEmpty == true
                        ? extraction!.metaImages!.first
                        : null),
                hardware: recipe.hardware,
                originRegion: recipe.originRegion,
              );
              final priceEstimates = await _estimateNationalPricesForJob(
                recipe: model,
                userId: userId,
              );

              await _completeParsedRecipeImport(
                userId: userId,
                jobId: jobId,
                recipe: model,
                nationalPriceEstimates: priceEstimates,
                locale: locale,
              );

              unawaited(
                FirebaseFirestore.instance
                    .collection('parsed_cache')
                    .doc(inputHash)
                    .set(parsedRecipeCachePayload(model))
                    .catchError((e) {
                      Logger.error('Parser cache write failed', e, null, {
                        'sourceUrl': sourceUrl,
                        'cacheHashPrefix': inputHash.substring(0, 8),
                      });
                    }),
              );
              return;
            }
          }
        }

        // 2. Fall back to Cloud Function pipeline (handles YouTube, Shorts, TikTok, Instagram, Facebook, X, Reddit).
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.processing,
        );
        var result = await service.scrapeVideoMetadata(
          sourceUrl,
          sharedText: sharedText,
        );

        if (result['needsMoreContent'] == true &&
            result['rawEvidence'] is String &&
            (result['rawEvidence'] as String).trim().isNotEmpty) {
          final rawEvidence = result['rawEvidence'] as String;
          try {
            final parser = ref.read(aiServiceProvider);
            result = await parser.process(rawEvidence, locale: locale);
          } catch (_) {}
        }

        if (result['needsMoreContent'] == true) {
          final reason = result['reason']?.toString();
          final fallback = _localizationsFor(locale).errorLinkUnavailable;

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
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.error,
            error: _localizationsFor(locale).errorNoRecipeContent,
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
          sourceType: 'imported',
          sourceUrl: recipe.sourceUrl,
          sourceAuthor: recipe.sourceAuthor ?? extraction?.author,
          originalLanguage: recipe.originalLanguage,
          visibility: 'public',
          tags: recipe.tags,
          imageUrls: recipe.imageUrls,
          videoUrl: recipe.videoUrl,
          mainImageUrl:
              recipe.mainImageUrl ??
              (extraction?.metaImages?.isNotEmpty == true
                  ? extraction!.metaImages!.first
                  : null),
          thumbnailUrl:
              recipe.thumbnailUrl ??
              (extraction?.metaImages?.isNotEmpty == true
                  ? extraction!.metaImages!.first
                  : null),
          hardware: recipe.hardware,
          originRegion: recipe.originRegion,
        );
        final priceEstimates = await _estimateNationalPricesForJob(
          recipe: model,
          userId: userId,
        );

        await _completeParsedRecipeImport(
          userId: userId,
          jobId: jobId,
          recipe: model,
          nationalPriceEstimates: priceEstimates,
          locale: locale,
        );

        unawaited(
          FirebaseFirestore.instance
              .collection('parsed_cache')
              .doc(inputHash)
              .set(parsedRecipeCachePayload(model))
              .catchError((e) {
                Logger.error('Parser cache write failed', e, null, {
                  'sourceUrl': sourceUrl,
                  'cacheHashPrefix': inputHash.substring(0, 8),
                });
              }),
        );
        return;
      }

      // Standard text web page: scrape locally across recipe sites.
      final extraction = await ref
          .read(webRecipeExtractorProvider)
          .extract(sourceUrl);

      Map<String, dynamic> result;
      Map<String, dynamic>? backendResult;
      if (extraction != null && extraction.hasRecipeEvidence) {
        jsonLd = extraction.recipeJson;
        parserInput = extraction.toPromptEvidence();

        // Single high-efficiency AI processing pass
        if (kDebugMode) {
          print(
            'PARSER: Sending request to Gemini with local scraped evidence...',
          );
        }
        final parser = ref.read(aiServiceProvider);

        final promptBuffer = StringBuffer();
        if (jsonLd != null) {
          promptBuffer.writeln('STRUCTURED DATA (JSON-LD):');
          promptBuffer.writeln(json.encode(jsonLd));
          promptBuffer.writeln('---');
        }
        promptBuffer.writeln('RAW CONTEXT / SCRAPE EVIDENCE:');
        promptBuffer.writeln(parserInput);
        if (sharedText != null && sharedText.isNotEmpty) {
          promptBuffer.writeln('USER SHARED CAPTION / TEXT:');
          promptBuffer.writeln(sharedText);
        }

        try {
          result = await parser.process(
            promptBuffer.toString(),
            locale: locale,
          );
        } on FormatException catch (e) {
          Logger.log('Parser client process returned non-JSON text: $e');
          result = {
            'needsMoreContent': true,
            'reason': _localizationsFor(locale).errorLinkUnavailable,
          };
        } catch (e, st) {
          Logger.warn('Parser client AI processing error: $e\n$st');
          if (jsonLd != null && _hasSufficientStructuredRecipe(jsonLd)) {
            Logger.log(
              'PARSER: AI processing failed, recovering via local Schema.org JSON-LD.',
            );
            result = _recipeMapFromSchemaOrgJsonLd(
              jsonLd,
              detectedSourceUrl: sourceUrl,
              fallbackLanguage: locale ?? 'en',
            );
          } else {
            result = {
              'needsMoreContent': true,
              'reason': _localizationsFor(locale).errorLinkUnavailable,
            };
          }
        }
      } else {
        // Fallback: Local scrape failed or lacks evidence (e.g. Web CORS proxy blocked, or anti-bot).
        // First try the backend scraper Cloud Function which bypasses browser CORS.
        try {
          if (kDebugMode) {
            print(
              'PARSER: Local scrape failed or lacks evidence. Attempting backend scraper Cloud Function...',
            );
          }
          backendResult = await service.scrapeVideoMetadata(
            sourceUrl,
            sharedText: sharedText,
          );
        } catch (e, st) {
          Logger.warn('PARSER: Backend scraper fallback error: $e\n$st');
        }

        if (backendResult != null && backendResult['needsMoreContent'] != true) {
          result = backendResult;
        } else if (backendResult != null &&
            backendResult['jsonLd'] is Map &&
            _hasSufficientStructuredRecipe(
              backendResult['jsonLd'] as Map<String, dynamic>,
            )) {
          Logger.log(
            'PARSER: Backend scraper provided structured Schema.org JSON-LD evidence, recovering...',
          );
          result = _recipeMapFromSchemaOrgJsonLd(
            backendResult['jsonLd'] as Map<String, dynamic>,
            detectedSourceUrl: sourceUrl,
            fallbackLanguage: locale ?? 'en',
          );
        } else {
          final rawEvidence = backendResult != null &&
                  backendResult['rawEvidence'] is String &&
                  (backendResult['rawEvidence'] as String).trim().isNotEmpty
              ? backendResult['rawEvidence'] as String
              : null;

          if (rawEvidence != null) {
            if (kDebugMode) {
              print(
                'PARSER: Backend scraper provided raw evidence. Sending evidence to Gemini parser...',
              );
            }
            final parser = ref.read(aiServiceProvider);
            try {
              result = await parser.process(
                rawEvidence,
                locale: locale,
              );
            } catch (e) {
              result = {
                'needsMoreContent': true,
                'reason': _localizationsFor(locale).errorLinkUnavailable,
              };
            }
          } else {
            // Send the raw URL to Gemini directly to let it use Google Search Grounding to fetch the content natively.
            if (kDebugMode) {
              print(
                'PARSER: Backend scraper did not produce a full recipe. Sending raw URL to Gemini (grounding mode)...',
              );
            }
            final parser = ref.read(aiServiceProvider);
            try {
              result = await parser.process(sourceUrl, locale: locale);
            } on FormatException catch (e) {
              Logger.log(
                'Parser client grounding fallback returned non-JSON text: $e',
              );
              result = {
                'needsMoreContent': true,
                'reason': _localizationsFor(locale).errorLinkUnavailable,
              };
            } catch (e, st) {
              Logger.warn('Parser client grounding fallback failed: $e\n$st');
              result = {
                'needsMoreContent': true,
                'reason': _localizationsFor(locale).errorLinkUnavailable,
              };
            }
          }
        }
      }

      if (kDebugMode) {
        print(
          'PARSER: Gemini response received. success: ${result['needsMoreContent'] != true}',
        );
      }

      if (result['needsMoreContent'] == true) {
        final candidateJsonLd = jsonLd ??
            (backendResult != null && backendResult['jsonLd'] is Map
                ? backendResult['jsonLd'] as Map<String, dynamic>
                : null);
        if (candidateJsonLd != null &&
            _hasSufficientStructuredRecipe(candidateJsonLd)) {
          Logger.log(
            'PARSER: AI reported needsMoreContent, recovering from structured Schema.org JSON-LD evidence...',
          );
          result = _recipeMapFromSchemaOrgJsonLd(
            candidateJsonLd,
            detectedSourceUrl: sourceUrl,
            fallbackLanguage: locale ?? 'en',
          );
        }
      }

      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        final fallback = _localizationsFor(locale).errorLinkUnavailable;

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
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: _localizationsFor(locale).errorNoRecipeContent,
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
        sourceType: 'imported',
        sourceUrl: recipe.sourceUrl,
        sourceAuthor: recipe.sourceAuthor,
        originalLanguage: recipe.originalLanguage,
        visibility: 'public',
        tags: recipe.tags,
        imageUrls: recipe.imageUrls,
        videoUrl: recipe.videoUrl,
        mainImageUrl: recipe.mainImageUrl,
        thumbnailUrl: recipe.thumbnailUrl,
        hardware: recipe.hardware,
        originRegion: recipe.originRegion,
      );
      final priceEstimates = await _estimateNationalPricesForJob(
        recipe: model,
        userId: userId,
      );

      await _completeParsedRecipeImport(
        userId: userId,
        jobId: jobId,
        recipe: model,
        nationalPriceEstimates: priceEstimates,
        locale: locale,
      );

      unawaited(
        FirebaseFirestore.instance
            .collection('parsed_cache')
            .doc(inputHash)
            .set(parsedRecipeCachePayload(model))
            .catchError((e) {
              Logger.error('Parser cache write failed', e, null, {
                'sourceUrl': sourceUrl,
                'cacheHashPrefix': inputHash.substring(0, 8),
              });
            }),
      );
    } catch (e, st) {
      Logger.error('Recipe parser job failed', e, st);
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

      final loc = _localizationsFor(locale);
      if (isAppCheckError) {
        errorMessage = loc.errorAppIntegrityFailed;
      } else if (isRateLimitError) {
        errorMessage = loc.errorTooManyAttemptsRateLimit;
      } else if (errorMessage.contains('permission-denied') ||
          errorMessage.contains('PERMISSION_DENIED')) {
        // If we have a parsed recipe, it means the main operation succeeded but a background task failed.
        // We should only show this error if we don't have a result yet.
        final currentJob = state.value;
        if (currentJob?.parsedRecipe == null) {
          errorMessage = loc.errorAiQuotaPermissionDenied;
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

  Future<void> _refundCredit(AiCreditSpend? creditSpend) async {
    await ref.read(aiCreditServiceProvider).refund(creditSpend);
  }

  Future<void> _completeParsedRecipeImport({
    required String userId,
    required String jobId,
    required RecipeModel recipe,
    required List<GeneratedIngredientPriceEstimate> nationalPriceEstimates,
    required String? locale,
  }) async {
    final service = ref.read(recipeImportServiceProvider);
    final priceSummary = _priceEstimateSummary(nationalPriceEstimates);

    await service.updateJobStatus(
      userId,
      jobId,
      RecipeImportStatus.importing,
      parsedRecipe: recipe,
      reusedExistingRecipe: false,
      nationalPriceEstimates: nationalPriceEstimates,
      priceEstimateSummary: priceSummary,
    );

    try {
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final region = personalization.region.trim().isNotEmpty
          ? personalization.region
          : priceSummary['region']?.toString();
      final currency = personalization.currency.trim().isNotEmpty
          ? personalization.currency
          : priceSummary['currency']?.toString();
      final recipeId = await service.importParsedRecipe(
        recipe,
        nationalPriceEstimates: nationalPriceEstimates,
        sourceJobId: jobId,
        region: region,
        currency: currency,
      );
      final importedRecipe = recipe.copyWith(id: recipeId);
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.imported,
        parsedRecipe: importedRecipe,
        importedRecipeId: recipeId,
        reusedExistingRecipe: false,
        nationalPriceEstimates: nationalPriceEstimates,
        priceEstimateSummary: priceSummary,
      );

      if (locale != null) {
        try {
          final notificationText = _localizationsFor(locale);
          await NotificationService.createNotification(
            userId: userId,
            title: notificationText.recipeParsingFinished,
            body: notificationText.recipeParsingFinishedBody(recipe.title),
            type: NotificationType.system,
            metadata: {
              'recipeId': recipeId,
              'sourceJobId': jobId,
              if (recipe.sourceUrl != null) 'sourceUrl': recipe.sourceUrl,
            },
          );

          // Trigger local heads-up push alert notification
          final localNotificationService = ref.read(
            notificationServiceProvider,
          );
          final notifMetadata = {
            'recipeId': recipeId,
            'sourceJobId': jobId,
            if (recipe.sourceUrl != null) 'sourceUrl': recipe.sourceUrl,
            'type': NotificationType.system.name,
          };
          await localNotificationService.showLocalNotification(
            title: notificationText.recipeParsingFinished,
            body: notificationText.recipeParsingFinishedBody(recipe.title),
            type: NotificationType.system,
            saveToHistory:
                false, // Already saved via Firestore NotificationService.createNotification
            metadata: notifMetadata,
            payload: json.encode(notifMetadata),
          );
        } catch (e) {
          if (kDebugMode) {
            print('PARSER: Notification creation failed (silently): $e');
          }
        }
      }
    } catch (e) {
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.importError,
        error: _importErrorMessage(e),
        parsedRecipe: recipe,
        reusedExistingRecipe: false,
        nationalPriceEstimates: nationalPriceEstimates,
        priceEstimateSummary: priceSummary,
      );
    }
  }

  Future<List<GeneratedIngredientPriceEstimate>> _estimateNationalPricesForJob({
    required RecipeModel recipe,
    required String userId,
  }) async {
    try {
      final user = ref.read(authStateProvider).value;
      if (user == null) return const [];

      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final targets = parsedRecipePriceTargets(
        recipe: recipe,
        personalization: personalization,
      );
      if (targets.isEmpty || recipe.ingredients.isEmpty) return const [];
      final allEstimates = <GeneratedIngredientPriceEstimate>[];

      for (final target in targets) {
        final targetEstimates = await _estimateNationalPricesForTarget(
          recipe: recipe,
          userId: userId,
          user: user,
          region: target.region,
          currency: target.currency,
        );
        allEstimates.addAll(targetEstimates);
      }

      return allEstimates;
    } catch (e) {
      if (kDebugMode) {
        print('PARSER: National price estimate enrichment failed: $e');
      }
      return const [];
    }
  }

  Future<List<GeneratedIngredientPriceEstimate>>
  _estimateNationalPricesForTarget({
    required RecipeModel recipe,
    required String userId,
    required AppUser user,
    required String region,
    required String currency,
  }) async {
    AiCreditSpend? creditSpend;
    try {
      if (region.isEmpty || currency.isEmpty) return const [];

      final requests = recipe.ingredients
          .where((ingredient) => ingredient.name.trim().isNotEmpty)
          .where((ingredient) => ingredient.quantity > 0)
          .map((ingredient) {
            final ingredientId =
                ingredient.ingredientId?.trim().isNotEmpty == true
                ? ingredient.ingredientId!.trim()
                : PantryIngredientIds.localFromDisplayName(ingredient.name);
            return _ParsedRecipePriceRequest(
              ingredient: ingredient,
              ingredientId: ingredientId,
              request: IngredientPriceRequest(
                name: ingredient.name,
                quantity: ingredient.quantity,
                unit: ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
              ),
            );
          })
          .take(80)
          .toList();
      if (requests.isEmpty) return const [];

      final cached = <GeneratedIngredientPriceEstimate>[];
      final missing = <_ParsedRecipePriceRequest>[];
      final cacheService = ref.read(
        generatedIngredientPriceCacheServiceProvider,
      );
      for (final request in requests) {
        final estimate = await cacheService.getFreshEstimate(
          userId: userId,
          ingredientId: request.ingredientId,
          ingredient: request.ingredient.name,
          region: region,
          currency: currency,
          quantity: request.request.quantity,
          unit: request.request.unit,
        );
        if (estimate != null) {
          cached.add(estimate);
        } else {
          missing.add(request);
        }
      }

      if (missing.isEmpty) return cached;

      final creditResult = await ref
          .read(aiCreditServiceProvider)
          .spend(
            user: user,
            action: AiCreditAction.recipePriceEstimate,
            sourceId: _recipeImportPriceSourceId(
              recipe: recipe,
              region: region,
              currency: currency,
            ),
          );
      if (!creditResult.allowed) return cached;
      creditSpend = creditResult.spend;

      final estimator = ref.read(recipePriceEstimatorServiceProvider);
      final aiEstimates = await estimator.estimatePrices(
        ingredients: missing.map((item) => item.request).toList(),
        location: region,
        currency: currency,
        servings: recipe.servings,
      );

      if (aiEstimates.isEmpty) {
        await ref.read(aiCreditServiceProvider).refund(creditResult.spend);
        return cached;
      }

      final generated = <GeneratedIngredientPriceEstimate>[];
      final matchedIds = <String>{};
      for (final estimate in aiEstimates) {
        final request = _matchParsedRecipePriceRequest(
          estimate,
          missing,
          matchedIds,
        );
        if (request == null || estimate.price <= 0) continue;
        matchedIds.add(request.ingredient.id);
        generated.add(
          _generatedEstimateFromParsedRecipePrice(
            estimate,
            request,
            userId,
            region,
            currency,
            estimator.templateVersion,
          ),
        );
      }

      if (generated.isNotEmpty) {
        await cacheService.setEstimates(userId, generated);
      }
      return [...cached, ...generated];
    } catch (e) {
      await _refundCredit(creditSpend);
      if (kDebugMode) {
        print('PARSER: National price estimate enrichment failed: $e');
      }
      return const [];
    }
  }

  String _recipeImportPriceSourceId({
    required RecipeModel recipe,
    required String region,
    required String currency,
  }) {
    final stableKey = [
      recipe.sourceUrl ?? recipe.title,
      region,
      currency,
      recipe.servings,
      for (final ingredient in recipe.ingredients)
        [
          ingredient.ingredientId ?? ingredient.id,
          ingredient.name,
          ingredient.quantity,
          ingredient.unit,
        ].join(':'),
    ].join('|').toLowerCase();
    final hash = sha256.convert(utf8.encode(stableKey)).toString();
    return 'recipe_import_price_$hash';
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
        final unit = (item['unit']?.toString() ?? '').trim();
        final name = (item['name']?.toString() ?? '').trim();
        if (name.isEmpty) continue;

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
            name: name.length > 160 ? name.substring(0, 160) : name,
            displayName: displayName.length > 200
                ? displayName.substring(0, 200)
                : displayName,
            quantity: qty,
            unit: unit.length > 40 ? unit.substring(0, 40) : unit,
            note: note != null && note.length > 500
                ? note.substring(0, 500)
                : note,
            ingredientId: ingredientId != null && ingredientId.length > 160
                ? ingredientId.substring(0, 160)
                : ingredientId,
          ),
        );
        if (ingredients.length >= 120) break;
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
              (stepData['imageUrls'] as List)
                  .map((e) => e.toString().trim())
                  .where(
                    (e) => e.isNotEmpty && e.length < 1500 && _isHttpUrl(e),
                  )
                  .take(12),
            );
          } else if (stepData['imageUrl'] != null) {
            final u = stepData['imageUrl'].toString().trim();
            if (u.isNotEmpty && u.length < 1500 && _isHttpUrl(u)) {
              stepImages.add(u);
            }
          }

          final List<String> stepVideos = [];
          if (stepData['videoUrls'] is List) {
            stepVideos.addAll(
              (stepData['videoUrls'] as List)
                  .map((e) => e.toString().trim())
                  .where(
                    (e) => e.isNotEmpty && e.length < 1500 && _isHttpUrl(e),
                  )
                  .take(12),
            );
          } else if (stepData['videoUrl'] != null) {
            final u = stepData['videoUrl'].toString().trim();
            if (u.isNotEmpty && u.length < 1500 && _isHttpUrl(u)) {
              stepVideos.add(u);
            }
          }

          steps.add(
            Step(
              index: steps.length,
              instruction: instruction.length > 2000
                  ? instruction.substring(0, 2000)
                  : instruction,
              timers: timers.take(20).toList(),
              imageUrls: stepImages,
              videoUrls: stepVideos,
              videoTimestamp: _safeToInt(stepData['videoTimestamp']) > 0
                  ? _safeToInt(stepData['videoTimestamp'])
                  : null,
            ),
          );
        } else {
          final instruction = stepData.toString().trim();
          if (instruction.isEmpty) continue;
          steps.add(
            Step(
              index: steps.length,
              instruction: instruction.length > 2000
                  ? instruction.substring(0, 2000)
                  : instruction,
            ),
          );
        }
        if (steps.length >= 100) break;
      }
    }

    final sourceUrl = detectedSourceUrl;
    var originalLanguage =
        result['originalLanguage']?.toString().trim().isNotEmpty == true
        ? result['originalLanguage'].toString().trim()
        : fallbackLanguage;
    if (originalLanguage.length > 20) {
      originalLanguage = originalLanguage.substring(0, 2);
    }

    final rawTags = (result['tags'] as List? ?? [])
        .map((e) => e.toString().trim().toLowerCase())
        .where((e) => e.isNotEmpty && e.length < 50)
        .take(30)
        .toList();

    final mainImg = result['mainImageUrl']?.toString().trim() ?? '';
    final rawImageUrls = (result['imageUrls'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty && e.length < 1500 && _isHttpUrl(e))
        .toList();

    final combined = _deduplicateImageUrls([
      if (mainImg.isNotEmpty && mainImg.length < 1500 && _isHttpUrl(mainImg))
        mainImg,
      ...rawImageUrls,
    ]).take(30).toList();

    final finalMainImg = combined.isNotEmpty ? combined.first : null;
    final finalImageUrls = combined.isNotEmpty
        ? combined.sublist(1)
        : <String>[];
    final hardware = (result['hardware'] as List? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty && e.length < 80)
        .take(30)
        .toList();

    final originRegion = _cleanNullableText(result['originRegion']);
    final rawTitle = result['title']?.toString().trim() ?? 'Untitled Recipe';
    final rawDescription = result['description']?.toString().trim() ?? '';
    final rawNotes = result['notes']?.toString().trim() ?? '';
    final tags = _sanitizeRecipeTags(
      rawTags,
      title: rawTitle,
      description: rawDescription,
      ingredients: ingredients.map((ingredient) => ingredient.name),
    );

    final videoUrlRaw = result['videoUrl']?.toString().trim() ?? '';
    final thumbnailUrlRaw = result['thumbnailUrl']?.toString().trim() ?? '';

    final rawSourceAuthor = _cleanNullableText(result['sourceAuthor']);

    return RecipeModel(
      id: '',
      title: rawTitle.length > 200 ? rawTitle.substring(0, 200) : rawTitle,
      description: rawDescription.length > 3000
          ? rawDescription.substring(0, 3000)
          : rawDescription,
      ingredients: ingredients,
      steps: steps,
      authorId: 'external_source',
      createdAt: DateTime.now(),
      servings: _safeToInt(result['servings'], fallback: 1).clamp(1, 100),
      sourceType: 'imported',
      sourceUrl: sourceUrl != null && sourceUrl.length > 1500
          ? sourceUrl.substring(0, 1500)
          : sourceUrl,
      sourceAuthor: rawSourceAuthor != null && rawSourceAuthor.length > 160
          ? rawSourceAuthor.substring(0, 160)
          : rawSourceAuthor,
      originalLanguage: originalLanguage,
      visibility: 'public',
      tags: tags,
      imageUrls: finalImageUrls,
      videoUrl: videoUrlRaw.isEmpty
          ? null
          : (videoUrlRaw.length > 1500
                ? videoUrlRaw.substring(0, 1500)
                : videoUrlRaw),
      mainImageUrl: finalMainImg,
      thumbnailUrl: thumbnailUrlRaw.isEmpty
          ? null
          : (thumbnailUrlRaw.length > 1500
                ? thumbnailUrlRaw.substring(0, 1500)
                : thumbnailUrlRaw),
      notes: rawNotes.length > 3000
          ? rawNotes.substring(0, 3000)
          : (rawNotes.isEmpty ? null : rawNotes),
      hardware: hardware,
      originRegion: originRegion != null && originRegion.length > 120
          ? originRegion.substring(0, 120)
          : originRegion,
    );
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
  /// Handles fraction strings like "1/2" -> 0.5.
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

  static List<String> _sanitizeRecipeTags(
    List<String> tags, {
    required String title,
    required String description,
    required Iterable<String> ingredients,
  }) {
    final evidence = _normalizedEvidence(
      [title, description, ...ingredients].join(' '),
    );
    final hasExplicitPork = RegExp(
      r'(^| )(pork|babi|bacon|ham|lard|pepperoni|prosciutto|pancetta|porcine)( |$)',
    ).hasMatch(evidence);

    return tags
        .where((tag) {
          final normalized = _normalizedEvidence(tag);
          if (normalized == 'contains pork' && !hasExplicitPork) return false;
          return true;
        })
        .toList(growable: false);
  }

  static String _normalizedEvidence(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
  }
}

class _ParsedRecipePriceRequest {
  const _ParsedRecipePriceRequest({
    required this.ingredient,
    required this.ingredientId,
    required this.request,
  });

  final Ingredient ingredient;
  final String ingredientId;
  final IngredientPriceRequest request;
}

class ParsedRecipePriceTarget {
  const ParsedRecipePriceTarget({required this.region, required this.currency});

  final String region;
  final String currency;
}

Map<String, dynamic> parsedRecipeCachePayload(RecipeModel recipe) {
  final payload = recipe.toMap(includeSearchIndex: false);
  const allowedKeys = {
    'title',
    'description',
    'ingredients',
    'steps',
    'servings',
    'sourceType',
    'sourceUrl',
    'sourceAuthor',
    'originalLanguage',
    'tags',
    'imageUrls',
    'videoUrl',
    'mainImageUrl',
    'thumbnailUrl',
    'notes',
    'portionSize',
    'hardware',
    'originRegion',
    'translations',
    'variations',
  };
  payload.removeWhere((key, _) => !allowedKeys.contains(key));
  return payload;
}

List<ParsedRecipePriceTarget> parsedRecipePriceTargets({
  required RecipeModel recipe,
  required UserPersonalization personalization,
}) {
  final targets = <ParsedRecipePriceTarget>[];
  final seen = <String>{};

  void addTarget(String? region, String? currency) {
    final resolvedRegion = region?.trim() ?? '';
    if (resolvedRegion.isEmpty) return;
    final resolvedCurrency = currency?.trim().isNotEmpty == true
        ? currency!.trim().toUpperCase()
        : _currencyForRegion(resolvedRegion);
    if (resolvedCurrency.isEmpty) return;
    final key = '${resolvedRegion.toLowerCase()}|$resolvedCurrency';
    if (!seen.add(key)) return;
    targets.add(
      ParsedRecipePriceTarget(
        region: resolvedRegion,
        currency: resolvedCurrency,
      ),
    );
  }

  addTarget(personalization.region, personalization.currency);
  addTarget(recipe.originRegion, null);

  return targets;
}

String _currencyForRegion(String region) {
  final normalized = region.trim().toLowerCase();
  if (normalized.contains('indonesia')) return 'IDR';
  if (normalized == 'usa' || normalized.contains('united states')) return 'USD';
  if (normalized == 'uk' || normalized.contains('united kingdom')) return 'GBP';
  if (normalized.contains('europe')) return 'EUR';
  if (normalized.contains('australia')) return 'AUD';
  if (normalized.contains('japan')) return 'JPY';
  if (normalized.contains('korea')) return 'KRW';
  if (normalized.contains('mexico')) return 'MXN';
  if (normalized.contains('india')) return 'INR';
  return 'USD';
}

_ParsedRecipePriceRequest? _matchParsedRecipePriceRequest(
  IngredientPriceEstimate estimate,
  List<_ParsedRecipePriceRequest> requests,
  Set<String> alreadyMatchedIds,
) {
  final estimateName = _normalizedPriceName(estimate.name);
  if (estimateName.isEmpty) {
    return _firstUnmatchedPriceRequest(requests, alreadyMatchedIds);
  }

  for (final request in requests) {
    if (alreadyMatchedIds.contains(request.ingredient.id)) continue;
    if (_normalizedPriceName(request.request.name) == estimateName) {
      return request;
    }
  }

  for (final request in requests) {
    if (alreadyMatchedIds.contains(request.ingredient.id)) continue;
    final requestName = _normalizedPriceName(request.request.name);
    if (requestName.contains(estimateName) ||
        estimateName.contains(requestName)) {
      return request;
    }
  }

  return _firstUnmatchedPriceRequest(requests, alreadyMatchedIds);
}

_ParsedRecipePriceRequest? _firstUnmatchedPriceRequest(
  List<_ParsedRecipePriceRequest> requests,
  Set<String> alreadyMatchedIds,
) {
  for (final request in requests) {
    if (!alreadyMatchedIds.contains(request.ingredient.id)) return request;
  }
  return null;
}

GeneratedIngredientPriceEstimate _generatedEstimateFromParsedRecipePrice(
  IngredientPriceEstimate estimate,
  _ParsedRecipePriceRequest request,
  String userId,
  String region,
  String currency,
  String templateVersion,
) {
  final now = DateTime.now();
  final requestedQuantity = request.request.quantity > 0
      ? request.request.quantity
      : 1.0;
  final requestedUnit = request.request.unit.isNotEmpty
      ? request.request.unit
      : 'pcs';
  final resolvedCurrency = estimate.currency.isNotEmpty
      ? estimate.currency
      : currency;
  final id = GeneratedIngredientPriceCacheService.estimateId(
    ingredientId: request.ingredientId,
    ingredient: request.ingredient.name,
    region: region,
    currency: resolvedCurrency,
    quantity: requestedQuantity,
    unit: requestedUnit,
  );
  final price = estimate.price;

  return GeneratedIngredientPriceEstimate(
    id: id,
    userId: userId,
    ingredientId: request.ingredientId,
    ingredient: request.ingredient.name,
    region: region,
    currency: resolvedCurrency,
    quantity: requestedQuantity,
    unit: requestedUnit,
    estimatedPrice: price,
    minPrice: estimate.minPrice ?? price,
    maxPrice: estimate.maxPrice ?? price,
    confidence: estimate.confidence,
    source: 'generated_national',
    generatedAt: now,
    expiresAt: now.add(const Duration(days: 14)),
    model: 'firebase_ai',
    templateVersion: templateVersion,
  );
}

Map<String, dynamic> _priceEstimateSummary(
  List<GeneratedIngredientPriceEstimate> estimates,
) {
  final totalCost = estimates.fold<double>(
    0,
    (runningTotal, estimate) => runningTotal + estimate.estimatedPrice,
  );
  final totalMin = estimates.fold<double>(
    0,
    (runningTotal, estimate) => runningTotal + estimate.minPrice,
  );
  final totalMax = estimates.fold<double>(
    0,
    (runningTotal, estimate) => runningTotal + estimate.maxPrice,
  );
  final first = estimates.isEmpty ? null : estimates.first;
  return {
    'source': 'generated_national',
    'priceCount': estimates.length,
    'totalCost': totalCost,
    'totalMin': totalMin,
    'totalMax': totalMax,
    'region': first?.region,
    'currency': first?.currency,
  };
}

String _normalizedPriceName(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}

AppLocalizations _localizationsFor(String? locale) {
  return locale == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
}

AiCreditAction _creditActionForSourceUrl(String sourceUrl) {
  return _isVideoOnlyRecipeSource(sourceUrl)
      ? AiCreditAction.recipeVideoImport
      : AiCreditAction.recipeWebImport;
}

bool isVideoRecipeSourceUrl(String sourceUrl) =>
    _isVideoOnlyRecipeSource(sourceUrl);

bool _isVideoOnlyRecipeSource(String sourceUrl) {
  final host =
      Uri.tryParse(sourceUrl)?.host.toLowerCase() ?? sourceUrl.toLowerCase();
  return host.contains('youtube.com') ||
      host.contains('youtu.be') ||
      host.contains('tiktok.com') ||
      host.contains('instagram.com') ||
      host.contains('facebook.com') ||
      host.contains('fb.watch') ||
      host == 'x.com' ||
      host.endsWith('.x.com') ||
      host.contains('twitter.com');
}

String _getAiCreditDeniedMessage(String? locale, AiCreditDenialReason? reason) {
  final t = _localizationsFor(locale);
  return switch (reason) {
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.unauthenticated => t.notAuthenticated,
    AiCreditDenialReason.unavailable => t.aiCreditsUnavailable,
    _ => t.aiCreditsInsufficient,
  };
}

String _importErrorMessage(Object error) {
  final text = error.toString();
  if (text.contains('not-authenticated')) {
    return 'Recipe parsed, but import could not finish because you are not signed in.';
  }
  if (text.contains('recipe-import-failed')) {
    return 'Recipe parsed, but SLERA could not save the imported recipe.';
  }
  if (text.contains('permission-denied') ||
      text.contains('PERMISSION_DENIED')) {
    return 'Recipe parsed, but SLERA could not save it because of a permission issue.';
  }
  return 'Recipe parsed, but import failed. Try opening the parser again or retry later.';
}

bool _hasSufficientStructuredRecipe(Map<String, dynamic> jsonLd) {
  final ingredients = jsonLd['recipeIngredient'] ?? jsonLd['ingredients'];
  final instructions =
      jsonLd['recipeInstructions'] ??
      jsonLd['instructions'] ??
      jsonLd['directions'] ??
      jsonLd['steps'];
  final hasIngredients = ingredients is List && ingredients.isNotEmpty;
  final extractedSteps = _extractSchemaOrgSteps(instructions);
  return hasIngredients && extractedSteps.isNotEmpty;
}

List<Map<String, dynamic>> _extractSchemaOrgSteps(dynamic rawSteps) {
  final stepsList = <Map<String, dynamic>>[];

  void addInstruction(String rawText, List<String> stepImages) {
    final instruction = _decodeBasicHtmlEntities(rawText).trim();
    if (instruction.isEmpty) return;
    stepsList.add({
      'instruction': instruction,
      'timers': _extractTimersFromText(instruction),
      'imageUrls': stepImages,
      'videoTimestamp': null,
    });
  }

  List<String> extractStepImages(dynamic rawImg) {
    final images = <String>[];
    if (rawImg is String && rawImg.trim().isNotEmpty) {
      images.add(rawImg.trim());
    } else if (rawImg is Map) {
      final url =
          rawImg['url']?.toString() ??
          rawImg['contentUrl']?.toString() ??
          rawImg['thumbnailUrl']?.toString();
      if (url != null && url.trim().isNotEmpty) images.add(url.trim());
    } else if (rawImg is List) {
      for (final item in rawImg) {
        images.addAll(extractStepImages(item));
      }
    }
    return images;
  }

  void visitStepNode(dynamic node) {
    if (node == null) return;
    if (node is String) {
      final lines = node
          .split(RegExp(r'\r?\n'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      for (final line in lines) {
        addInstruction(line, <String>[]);
      }
      return;
    }
    if (node is List) {
      for (final item in node) {
        visitStepNode(item);
      }
      return;
    }
    if (node is Map) {
      final itemList = node['itemListElement'];
      if (itemList is List && itemList.isNotEmpty) {
        visitStepNode(itemList);
        return;
      }
      final instruction =
          (node['text'] ??
                  node['instruction'] ??
                  node['description'] ??
                  node['name'] ??
                  '')
              .toString()
              .trim();
      if (instruction.isNotEmpty) {
        addInstruction(instruction, extractStepImages(node['image']));
      }
    }
  }

  visitStepNode(rawSteps);
  return stepsList;
}

String _decodeBasicHtmlEntities(String input) {
  return input
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&#x27;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('&frac12;', '1/2')
      .replaceAll('&frac14;', '1/4')
      .replaceAll('&frac34;', '3/4')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Map<String, dynamic> _recipeMapFromSchemaOrgJsonLd(
  Map<String, dynamic> jsonLd, {
  String? detectedSourceUrl,
  String fallbackLanguage = 'en',
}) {
  final title = _decodeBasicHtmlEntities(
    jsonLd['name']?.toString() ??
        jsonLd['headline']?.toString() ??
        'Imported Recipe',
  );
  final description = _decodeBasicHtmlEntities(
    jsonLd['description']?.toString() ?? '',
  );

  String? author;
  final rawAuthor = jsonLd['author'];
  if (rawAuthor is Map && rawAuthor['name'] != null) {
    author = rawAuthor['name']?.toString();
  } else if (rawAuthor is String) {
    author = rawAuthor;
  } else if (rawAuthor is List && rawAuthor.isNotEmpty) {
    final first = rawAuthor.first;
    if (first is Map) {
      author = first['name']?.toString();
    } else {
      author = first?.toString();
    }
  }

  String? mainImageUrl;
  final rawImage = jsonLd['image'];
  if (rawImage is String && rawImage.isNotEmpty) {
    mainImageUrl = rawImage;
  } else if (rawImage is List && rawImage.isNotEmpty) {
    final first = rawImage.first;
    if (first is String) {
      mainImageUrl = first;
    } else if (first is Map && first['url'] != null) {
      mainImageUrl = first['url']?.toString();
    }
  } else if (rawImage is Map && rawImage['url'] != null) {
    mainImageUrl = rawImage['url']?.toString();
  }

  int servings = 1;
  final rawYield = jsonLd['recipeYield'] ?? jsonLd['yield'];
  if (rawYield is num) {
    servings = rawYield.toInt().clamp(1, 100);
  } else if (rawYield is String) {
    final match = RegExp(r'\d+').firstMatch(rawYield);
    if (match != null) {
      servings = int.tryParse(match.group(0)!)?.clamp(1, 100) ?? 1;
    }
  } else if (rawYield is List && rawYield.isNotEmpty) {
    final match = RegExp(r'\d+').firstMatch(rawYield.first.toString());
    if (match != null) {
      servings = int.tryParse(match.group(0)!)?.clamp(1, 100) ?? 1;
    }
  }

  final ingredientsList = <Map<String, dynamic>>[];
  final rawIngredients = jsonLd['recipeIngredient'] ?? jsonLd['ingredients'];
  if (rawIngredients is List) {
    for (final raw in rawIngredients) {
      final line = _decodeBasicHtmlEntities(raw?.toString() ?? '');
      if (line.isEmpty) continue;
      ingredientsList.add(_parseStructuredIngredientLine(line));
    }
  }

  final rawSteps =
      jsonLd['recipeInstructions'] ??
      jsonLd['instructions'] ??
      jsonLd['directions'] ??
      jsonLd['steps'];
  final stepsList = _extractSchemaOrgSteps(rawSteps);

  String originalLanguage = fallbackLanguage;
  final inLanguage = jsonLd['inLanguage']?.toString();
  if (inLanguage != null && inLanguage.isNotEmpty) {
    originalLanguage = inLanguage.split('-').first.toLowerCase();
  } else if (RegExp(r'\b(dan|yang|dengan|secukupnya|menit|rebus|goreng|tumis)\b', caseSensitive: false).hasMatch('$title $description')) {
    originalLanguage = 'id';
  }

  return {
    'needsMoreContent': false,
    'reason': null,
    'title': title,
    'description': description,
    'originalLanguage': originalLanguage,
    'servings': servings,
    'portionSize': null,
    'notes': null,
    'sourceAuthor': author,
    'sourceUrl': detectedSourceUrl,
    'tags': <String>['Beginner', 'Homemade'],
    'mainImageUrl': mainImageUrl,
    'thumbnailUrl': mainImageUrl,
    'ingredients': ingredientsList,
    'steps': stepsList,
  };
}

Map<String, dynamic> _parseStructuredIngredientLine(String line) {
  final secukupnyaMatch = RegExp(
    r'^(?:secukupnya|sesuai\s+selera|to\s+taste|as\s+needed)\s+(.*)$',
    caseSensitive: false,
  ).firstMatch(line);

  if (secukupnyaMatch != null) {
    final name = secukupnyaMatch.group(1)?.trim() ?? line;
    return {
      'name': name,
      'quantity': 0.0,
      'unit': 'secukupnya',
      'note': null,
      'ingredientId': _slugifyIngredient(name),
    };
  }

  final measureRegex = RegExp(
    r'^([\d\/\.,\s\-]+)?\s*(?:(sdm|sdt|kg|gram|gr|g|ons|oz|ounce|ounces|lb|lbs|pound|pounds|ml|liter|l|cup|cups|tbsp|tablespoon|tablespoons|tsp|teaspoon|teaspoons|can|cans|clove|cloves|stalk|stalks|pinch|pinches|dash|piece|pieces|pcs|siung|buah|lembar|lbr|batang|btg|bks|bungkus|butir|ekor|ruas|ikat|jumput|potong|iris|sm|st)\b)?\s*(?:(?:dari|of)\s+)?(.*)$',
    caseSensitive: false,
  );

  final match = measureRegex.firstMatch(line);
  if (match != null) {
    final qtyStr = match.group(1)?.trim();
    final unitStr = match.group(2)?.trim() ?? '';
    var name = match.group(3)?.trim() ?? line;

    double quantity = 1.0;
    if (qtyStr != null && qtyStr.isNotEmpty) {
      if (qtyStr.contains('/')) {
        final parts = qtyStr.split('/');
        final numVal = double.tryParse(parts[0].trim());
        final denomVal = double.tryParse(parts[1].trim());
        if (numVal != null && denomVal != null && denomVal > 0) {
          quantity = numVal / denomVal;
        }
      } else {
        quantity = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 1.0;
      }
    } else {
      quantity = 0.0;
    }

    if (name.isEmpty) name = line;

    return {
      'name': name,
      'quantity': quantity,
      'unit': unitStr,
      'note': null,
      'ingredientId': _slugifyIngredient(name),
    };
  }

  return {
    'name': line,
    'quantity': 1.0,
    'unit': '',
    'note': null,
    'ingredientId': _slugifyIngredient(line),
  };
}

List<int> _extractTimersFromText(String text) {
  final timers = <int>[];
  final matches = RegExp(
    r'(\d+)(?:\s*(?:-|sampai|hingga|to)\s*(\d+))?\s*(menit|jam|detik|mins?|minutes?|hours?|hrs?|sec|seconds?)',
    caseSensitive: false,
  ).allMatches(text);

  for (final m in matches) {
    final valStr = m.group(2) ?? m.group(1);
    final unit = m.group(3)?.toLowerCase() ?? '';
    final val = int.tryParse(valStr ?? '');
    if (val != null && val > 0) {
      if (unit.startsWith('j') || unit.startsWith('h')) {
        timers.add(val * 3600);
      } else if (unit.startsWith('d') || unit.startsWith('s')) {
        timers.add(val);
      } else {
        timers.add(val * 60);
      }
    }
  }
  return timers;
}

String _slugifyIngredient(String name) {
  return name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), '_');
}

@visibleForTesting
bool hasSufficientStructuredRecipeForTesting(Map<String, dynamic> jsonLd) =>
    _hasSufficientStructuredRecipe(jsonLd);

@visibleForTesting
Map<String, dynamic> recipeMapFromSchemaOrgJsonLdForTesting(
  Map<String, dynamic> jsonLd, {
  String? detectedSourceUrl,
  String fallbackLanguage = 'en',
}) =>
    _recipeMapFromSchemaOrgJsonLd(
      jsonLd,
      detectedSourceUrl: detectedSourceUrl,
      fallbackLanguage: fallbackLanguage,
    );

@visibleForTesting
Map<String, dynamic> parseStructuredIngredientLineForTesting(String line) =>
    _parseStructuredIngredientLine(line);

