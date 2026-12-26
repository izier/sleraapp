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
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../core/utils/canonical_recipe_url.dart';
import '../../../../core/utils/logger.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/ai_service.dart';
import '../../../../services/ai/gemini_recipe_parser.dart';
import '../../../../services/ai/web_recipe_extractor.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../services/media/image_optimization_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../nutrition/domain/entities/nutrition_info.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/step.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../cooking/presentation/widgets/step_youtube_embed.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../data/services/paprika_import_service.dart';
import '../../data/services/recipe_import_service.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../domain/services/recipe_import_input.dart';

final schemaOnlyLookupProvider =
    Provider<Future<Map<String, dynamic>?> Function(String url)>((ref) {
      return (String url) async {
        if (CloudFunctionsConfig.baseUrl.trim().isEmpty) return null;
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) return null;
          final idToken = await user.getIdToken();
          if (idToken == null || idToken.isEmpty) return null;
          String? appCheckToken;
          try {
            appCheckToken = await FirebaseAppCheck.instance.getToken();
          } catch (_) {}
          final response = await DioClient.createDio().post<Map<String, dynamic>>(
            CloudFunctionsConfig.endpoint('scrapevideometadata'),
            data: <String, dynamic>{'url': url, 'schemaOnly': true},
            options: Options(
              headers: <String, String>{
                'Authorization': 'Bearer $idToken',
                'Content-Type': 'application/json',
                if (appCheckToken != null && appCheckToken.isNotEmpty)
                  'X-Firebase-AppCheck': appCheckToken,
              },
              validateStatus: (status) => status != null && status < 500,
            ),
          );
          if (response.statusCode == 200 && response.data != null) {
            return Map<String, dynamic>.from(response.data!);
          }
        } catch (e) {
          Logger.warn('Schema-only backend lookup skipped: $e');
        }
        return null;
      };
    });

String? recipeImportBackupFilePathFromInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty || trimmed.contains('\n')) return null;
  if (recipeImportUrlFromInput(trimmed) != null) return null;

  var candidate = trimmed;
  if (candidate.startsWith('file://')) {
    final parsed = Uri.tryParse(candidate);
    candidate = parsed != null
        ? Uri.decodeComponent(parsed.path)
        : candidate.substring(7);
    if (RegExp(r'^\/[A-Za-z]:[\\/]').hasMatch(candidate)) {
      candidate = candidate.substring(1);
    }
  }
  final lower = candidate.toLowerCase();
  if (lower.endsWith('.paprikarecipes') ||
      lower.endsWith('.paprikarecipe') ||
      lower.endsWith('.json')) {
    return candidate;
  }
  return null;
}

final recipeParserControllerProvider =
    AsyncNotifierProvider<RecipeParserController, RecipeImportJob?>(
      RecipeParserController.new,
    );

final latestRecipeImportJobProvider = StreamProvider.autoDispose
    .family<RecipeImportJob?, String>((ref, userId) {
      final service = ref.watch(recipeImportServiceProvider);
      return service.watchLatestJob(userId);
    });

/// Stores metadata of the most recently succeeded recipe import so
/// [RecipeImportSheet] can show a non-intrusive "Last Imported" card
/// instead of hijacking navigation away from the user's current page.
typedef LastSucceededImport = ({
  String id,
  String title,
  String? imageUrl,
  DateTime importedAt,
});

final lastSucceededImportProvider = StateProvider<LastSucceededImport?>(
  (ref) => null,
);

final isImportSheetVisibleProvider = StateProvider<bool>((ref) => false);

class RecipeParserController extends AsyncNotifier<RecipeImportJob?> {
  final Set<String> _cancelledJobIds = <String>{};
  bool _isStopping = false;

  bool _isJobCancelled(String jobId) => _cancelledJobIds.contains(jobId);

  @override
  Future<RecipeImportJob?> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;

    final latestJobProvider = latestRecipeImportJobProvider(userId);
    ref.listen<AsyncValue<RecipeImportJob?>>(latestJobProvider, (
      previous,
      next,
    ) {
      if (next.hasValue) {
        final job = next.value;
        if (job != null &&
            (_isJobCancelled(job.id) || (_isStopping && job.isBusy))) {
          return;
        }
        state = AsyncData(job);
        return;
      }
      if (next.hasError) {
        state = AsyncError(next.error!, next.stackTrace ?? StackTrace.current);
      }
    }, fireImmediately: true);

    final initial = ref.read(latestJobProvider).asData?.value;
    if (initial != null && _isJobCancelled(initial.id)) {
      return null;
    }
    return initial;
  }

  Future<void> parse(String input, {String? locale}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.asData?.value;
    if (currentJob != null && currentJob.isBusy) return;
    if (state is AsyncLoading) return;

    final t = _localizationsFor(locale);
    final backupPath = recipeImportBackupFilePathFromInput(trimmed);
    if (backupPath != null) {
      await parseLocalBackupFilePath(backupPath, locale: locale);
      return;
    }

    final localMedia = recipeImportLocalMediaFromInput(trimmed);
    if (localMedia != null) {
      await parseLocalFilePath(localMedia.path, locale: locale);
      return;
    }

    final sourceUrl = recipeImportUrlFromInput(trimmed);

    if (sourceUrl == null) {
      if (PaprikaImportService.looksLikeStructuredBackupJson(trimmed)) {
        final importedCount = await parsePaprikaOrJsonBytes(
          bytes: Uint8List.fromList(utf8.encode(trimmed)),
          fileName: 'pasted-backup.json',
          locale: locale,
        );
        if (importedCount <= 0 &&
            state.asData?.value?.status != RecipeImportStatus.importError &&
            !state.hasError) {
          await _rejectBeforeSpend(
            user.id,
            trimmed,
            null,
            t.errorNoRecipeContent,
            status: RecipeImportStatus.error,
          );
        }
        return;
      }

      if (trimmed.length < 15) {
        await _rejectBeforeSpend(
          user.id,
          trimmed,
          null,
          t.errorRecipeUrlRequired,
        );
        return;
      }

      const requiredFeature = AppFeature.aiRecipeParserWeb;
      final accessStatus = ref
          .read(featureFlagServiceProvider)
          .checkAccess(
            requiredFeature,
            userTier: user.effectiveSubscriptionTier(),
          );
      if (!accessStatus.isAvailable) {
        final message = accessStatus.isGloballyDisabled
            ? '${requiredFeature.displayName} is temporarily unavailable.'
            : 'Upgrade your plan to use ${requiredFeature.displayName}.';
        await _rejectBeforeSpend(
          user.id,
          trimmed,
          null,
          message,
          status: RecipeImportStatus.error,
        );
        return;
      }

      final textHash = sha256
          .convert(utf8.encode(trimmed.toLowerCase()))
          .toString();
      final creditResult = await ref
          .read(aiCreditServiceProvider)
          .spend(
            user: user,
            action: AiCreditAction.recipeTextImport,
            sourceId: textHash,
          );

      if (!creditResult.allowed) {
        await _rejectBeforeSpend(
          user.id,
          trimmed,
          null,
          _getAiCreditDeniedMessage(locale, creditResult.reason),
          status: RecipeImportStatus.error,
        );
        return;
      }

      final jobId = await _createJobAfterSpend(
        userId: user.id,
        input: trimmed,
        sourceUrl: null,
        creditSpend: creditResult.spend,
      );
      if (jobId == null) return;

      unawaited(
        _runTextParsingJob(
          jobId,
          trimmed,
          locale,
          user.id,
          textHash,
          creditResult.spend,
        ),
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
      final service = ref.read(recipeImportServiceProvider);
      final jobId = await service.createJob(
        userId: user.id,
        input: trimmed,
        sourceUrl: sourceUrl,
      );
      try {
        await service.updateJobStatus(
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
                          'videoEndTimestamp': e.videoEndTimestamp,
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
                  if (existing.nutrition != null)
                    'nutrition': existing.nutrition!.toMap(),
                  'translations': existing.translations,
                }),
          importedRecipeId: existing.id,
          reusedExistingRecipe: true,
        );
      } catch (e, st) {
        Logger.error(
          'RecipeParserController: Duplicate URL fast-path update failed',
          e,
          st,
        );
        await _markJobErrorSafely(
          service: service,
          userId: user.id,
          jobId: jobId,
          message: _importErrorMessage(e),
          originalError: e,
          originalStackTrace: st,
        );
      }
      return;
    }

    // `parsed_cache` is server-only (`TECH_SECURITY_RULES.md`); compute
    // `inputHash` for job tracking while backend `scrapevideometadata` checks
    // `parsed_cache` authoritatively during schemaOnly lookup.
    final canonical = canonicalizeRecipeUrl(sourceUrl);
    final inputHash =
        canonical?.cacheHash ??
        sha256
            .convert(
              utf8.encode(
                sourceUrl.toLowerCase().substring(
                  0,
                  sourceUrl.length > 500 ? 500 : sourceUrl.length,
                ),
              ),
            )
            .toString();

    final isVideoUrl = isVideoRecipeSourceUrl(sourceUrl);
    WebRecipeExtraction? prefetchedExtraction;

    // Deterministic Schema.org / JSON-LD check (0 Sparks) BEFORE spending credits
    // for web pages, and server `parsed_cache` lookup (0 Sparks) for ALL URLs
    // including videos.
    if (!isVideoUrl) {
      prefetchedExtraction = await ref
          .read(webRecipeExtractorProvider)
          .extract(sourceUrl);
      if (prefetchedExtraction != null &&
          prefetchedExtraction.isDeterministicSchemaOrg &&
          prefetchedExtraction.recipeJson != null &&
          _hasSufficientStructuredRecipe(prefetchedExtraction.recipeJson!)) {
        final schemaResult = _recipeMapFromSchemaOrgJsonLd(
          prefetchedExtraction.recipeJson!,
          detectedSourceUrl: sourceUrl,
          fallbackLanguage: locale ?? 'en',
        );
        final schemaRecipes = _recipesFromResult(
          schemaResult,
          input: trimmed,
          detectedSourceUrl: sourceUrl,
          fallbackVideoUrl: prefetchedExtraction.videoUrl,
          fallbackLanguage: locale ?? 'en',
          fallbackAuthor: prefetchedExtraction.author,
          fallbackThumbUrl:
              prefetchedExtraction.metaImages?.isNotEmpty == true
              ? prefetchedExtraction.metaImages!.first
              : null,
        );
        if (schemaRecipes.isNotEmpty) {
          final jobId = await ref
              .read(recipeImportServiceProvider)
              .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
          await _completeParsedRecipesImport(
            userId: user.id,
            jobId: jobId,
            recipes: schemaRecipes,
            locale: locale,
          );
          return;
        }
      }
    }

    // Check backend schemaOnly (Schema.org + `parsed_cache`) before spending
    // any Spark or invoking Gemini, for both web and video URLs.
    final schemaBackend = await ref.read(schemaOnlyLookupProvider)(sourceUrl);
    if (schemaBackend != null && schemaBackend['needsMoreContent'] != true) {
      final effectiveUrl =
          schemaBackend['canonicalUrl']?.toString().trim().isNotEmpty == true
          ? schemaBackend['canonicalUrl'].toString().trim()
          : sourceUrl;
      final backendSchemaRecipes = _recipesFromResult(
        schemaBackend,
        input: trimmed,
        detectedSourceUrl: effectiveUrl,
        fallbackVideoUrl: schemaBackend['videoUrl']?.toString(),
        fallbackLanguage: locale ?? 'en',
        fallbackAuthor: schemaBackend['sourceAuthor']?.toString(),
        fallbackThumbUrl: schemaBackend['mainImageUrl']?.toString(),
      );
      if (backendSchemaRecipes.isNotEmpty) {
        final jobId = await ref
            .read(recipeImportServiceProvider)
            .createJob(userId: user.id, input: trimmed, sourceUrl: sourceUrl);
        await _completeParsedRecipesImport(
          userId: user.id,
          jobId: jobId,
          recipes: backendSchemaRecipes,
          locale: locale,
        );
        return;
      }
    }

    final requiredFeature = isVideoUrl
        ? AppFeature.aiRecipeParserVideo
        : AppFeature.aiRecipeParserWeb;
    final accessStatus = ref
        .read(featureFlagServiceProvider)
        .checkAccess(
          requiredFeature,
          userTier: user.effectiveSubscriptionTier(),
        );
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

    final jobId = await _createJobAfterSpend(
      userId: user.id,
      input: trimmed,
      sourceUrl: sourceUrl,
      creditSpend: creditResult.spend,
    );
    if (jobId == null) return;

    unawaited(
      _runParsingJob(
        jobId,
        trimmed,
        sourceUrl,
        locale,
        user.id,
        inputHash,
        creditResult.spend,
        prefetchedExtraction: prefetchedExtraction,
      ),
    );
  }

  /// Deterministically imports a `.paprikarecipes`, `.paprikarecipe`, or Slera
  /// JSON backup file with zero Sparks and zero AI calls. Imported recipes are
  /// always saved privately (`visibility: 'private'`).
  Future<int> parsePaprikaOrJsonBytes({
    required Uint8List bytes,
    String? fileName,
    String? locale,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return 0;

    final currentJob = state.asData?.value;
    if (currentJob != null && currentJob.isBusy) return 0;
    if (state is AsyncLoading) return 0;

    final label = (fileName != null && fileName.trim().isNotEmpty)
        ? 'Backup: ${fileName.trim()}'
        : 'Recipe Backup';
    final result = PaprikaImportService.parseBytes(
      bytes,
      authorId: user.id,
      fileName: fileName,
    );
    if (result.recipes.isEmpty) {
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        _localizationsFor(locale).importBackupEmptyError,
        status: RecipeImportStatus.error,
      );
      return 0;
    }

    final service = ref.read(recipeImportServiceProvider);
    final jobId = await service.createJob(
      userId: user.id,
      input: label,
      sourceUrl: null,
    );
    return await _completeParsedRecipesImport(
      userId: user.id,
      jobId: jobId,
      recipes: result.recipes,
      locale: locale,
    );
  }

  Future<int> parseLocalBackupFilePath(
    String filePath, {
    String? locale,
  }) async {
    try {
      final xFile = XFile(filePath);
      final bytes = await xFile.readAsBytes();
      return await parsePaprikaOrJsonBytes(
        bytes: bytes,
        fileName: xFile.name,
        locale: locale,
      );
    } catch (e, st) {
      Logger.error('Failed to read backup file for parsing', e, st);
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        await _rejectBeforeSpend(
          user.id,
          filePath,
          null,
          _localizationsFor(locale).importBackupEmptyError,
          status: RecipeImportStatus.error,
        );
      }
      return 0;
    }
  }

  static const int maxLocalVideoBytes = 30 * 1024 * 1024;

  /// Parses a recipe directly from a local device video or image file path
  /// (e.g. from OS Share Intent or Gallery/Camera pickers).
  Future<void> parseLocalFilePath(
    String filePath, {
    String? additionalContext,
    String? locale,
  }) async {
    final backupPath = recipeImportBackupFilePathFromInput(filePath);
    if (backupPath != null) {
      await parseLocalBackupFilePath(backupPath, locale: locale);
      return;
    }

    final media = recipeImportLocalMediaFromInput(filePath);
    if (media == null) return;

    try {
      final xFile = XFile(media.path);
      final bytes = await xFile.readAsBytes();
      final mimeType = recipeImportMimeTypeForPath(
        media.path,
        kind: media.kind,
      );
      if (media.kind == RecipeLocalMediaKind.video) {
        await parseLocalVideo(
          bytes: bytes,
          fileName: xFile.name,
          mimeType: mimeType,
          additionalContext: additionalContext,
          locale: locale,
        );
      } else {
        await parseLocalImages(
          images: [RecipeMediaPart(bytes: bytes, mimeType: mimeType)],
          additionalContext: additionalContext,
          locale: locale,
        );
      }
    } catch (e, st) {
      Logger.error('Failed to read local media file for parsing', e, st);
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        await _rejectBeforeSpend(
          user.id,
          filePath,
          null,
          _localizationsFor(locale).failedToParse,
          status: RecipeImportStatus.error,
        );
      }
    }
  }

  /// Parses a recipe from raw local video bytes (screen recordings, downloaded
  /// Reels/TikToks, WhatsApp videos, or camera videos). Videos <= 18 MB are
  /// sent inline directly to Gemini; larger videos (up to 95 MB) are uploaded
  /// temporarily to private user storage for server-side Gemini File API
  /// processing and deleted immediately afterwards.
  Future<void> parseLocalVideo({
    required Uint8List bytes,
    String? fileName,
    String? mimeType,
    String? additionalContext,
    String? locale,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.asData?.value;
    if (currentJob != null && currentJob.isBusy) return;
    if (state is AsyncLoading) return;

    final label = (fileName != null && fileName.trim().isNotEmpty)
        ? 'Video: ${fileName.trim()}'
        : 'Video upload';

    if (bytes.isEmpty) {
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        _localizationsFor(locale).errorNoRecipeContent,
      );
      return;
    }

    if (bytes.length > maxLocalVideoBytes) {
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        'Video file is too large to parse (max 30 MB). Try trimming the clip.',
        status: RecipeImportStatus.error,
      );
      return;
    }

    const requiredFeature = AppFeature.aiRecipeParserVideo;
    final accessStatus = ref
        .read(featureFlagServiceProvider)
        .checkAccess(
          requiredFeature,
          userTier: user.effectiveSubscriptionTier(),
        );
    if (!accessStatus.isAvailable) {
      final message = accessStatus.isGloballyDisabled
          ? '${requiredFeature.displayName} is temporarily unavailable.'
          : 'Upgrade your plan to use ${requiredFeature.displayName}.';
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        message,
        status: RecipeImportStatus.error,
      );
      return;
    }

    final mediaHash = sha256
        .convert(bytes.length > 65536 ? bytes.sublist(0, 65536) : bytes)
        .toString();
    final creditResult = await ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: AiCreditAction.recipeVideoImport,
          sourceId: 'local_video_$mediaHash',
        );

    if (!creditResult.allowed) {
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        _getAiCreditDeniedMessage(locale, creditResult.reason),
        status: RecipeImportStatus.error,
      );
      return;
    }

    final jobId = await _createJobAfterSpend(
      userId: user.id,
      input: label,
      sourceUrl: null,
      creditSpend: creditResult.spend,
    );
    if (jobId == null) return;

    unawaited(
      _runLocalVideoParsingJob(
        jobId: jobId,
        bytes: bytes,
        label: label,
        fileName: fileName,
        mimeType: mimeType ?? 'video/mp4',
        additionalContext: additionalContext,
        locale: locale,
        userId: user.id,
        creditSpend: creditResult.spend,
      ),
    );
  }

  /// Parses a recipe from one or more local photos, cookbook pages, or screenshots.
  Future<void> parseLocalImages({
    required List<RecipeMediaPart> images,
    String? additionalContext,
    String? locale,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.asData?.value;
    if (currentJob != null && currentJob.isBusy) return;
    if (state is AsyncLoading) return;

    final validImages = images
        .where((img) => img.bytes.isNotEmpty)
        .take(6)
        .toList(growable: false);
    if (validImages.isEmpty) return;

    final label = validImages.length == 1
        ? 'Photo recipe scan'
        : 'Photo recipe scan (${validImages.length} photos)';

    const requiredFeature = AppFeature.aiRecipeParserWeb;
    final accessStatus = ref
        .read(featureFlagServiceProvider)
        .checkAccess(
          requiredFeature,
          userTier: user.effectiveSubscriptionTier(),
        );
    if (!accessStatus.isAvailable) {
      final message = accessStatus.isGloballyDisabled
          ? '${requiredFeature.displayName} is temporarily unavailable.'
          : 'Upgrade your plan to use ${requiredFeature.displayName}.';
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        message,
        status: RecipeImportStatus.error,
      );
      return;
    }

    final firstBytes = validImages.first.bytes;
    final mediaHash = sha256
        .convert(
          firstBytes.length > 65536 ? firstBytes.sublist(0, 65536) : firstBytes,
        )
        .toString();
    final creditResult = await ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: AiCreditAction.recipeTextImport,
          sourceId: 'local_photo_$mediaHash',
        );

    if (!creditResult.allowed) {
      await _rejectBeforeSpend(
        user.id,
        label,
        null,
        _getAiCreditDeniedMessage(locale, creditResult.reason),
        status: RecipeImportStatus.error,
      );
      return;
    }

    final jobId = await _createJobAfterSpend(
      userId: user.id,
      input: label,
      sourceUrl: null,
      creditSpend: creditResult.spend,
    );
    if (jobId == null) return;

    unawaited(
      _runLocalImagesParsingJob(
        jobId: jobId,
        images: validImages,
        label: label,
        additionalContext: additionalContext,
        locale: locale,
        userId: user.id,
        creditSpend: creditResult.spend,
      ),
    );
  }

  Future<void> _runLocalVideoParsingJob({
    required String jobId,
    required Uint8List bytes,
    required String label,
    required String? fileName,
    required String mimeType,
    required String? additionalContext,
    required String? locale,
    required String userId,
    required AiCreditSpend? creditSpend,
  }) async {
    final service = ref.read(recipeImportServiceProvider);
    String? tempUploadedUrl;

    try {
      if (_isJobCancelled(jobId)) return;
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.processing,
      );

      Map<String, dynamic> result;
      if (bytes.length <= GeminiRecipeParser.maxInlineMediaBytes) {
        final parser = ref.read(aiServiceProvider);
        result = await parser.processMedia(
          mediaParts: [RecipeMediaPart(bytes: bytes, mimeType: mimeType)],
          additionalContext: additionalContext,
          locale: locale,
        );
      } else {
        final storage = ref.read(storageServiceProvider);
        final ext = (fileName != null && fileName.contains('.'))
            ? fileName.split('.').last
            : 'mp4';
        tempUploadedUrl = await storage.uploadTempParseMedia(
          userId: userId,
          bytes: bytes,
          mimeType: mimeType,
          extension: ext,
        );
        if (_isJobCancelled(jobId)) return;
        result = await service.scrapeVideoMetadata(
          tempUploadedUrl,
          sharedText: additionalContext,
          creditLedgerId: creditSpend?.ledgerId,
          creditAccountId: creditSpend?.accountId,
          creditPeriodId: creditSpend?.periodId,
        );
        // Never persist an ephemeral deleted temporary Storage URL on the recipe.
        result = Map<String, dynamic>.from(result)
          ..['videoUrl'] = null
          ..['sourceUrl'] = null;
      }

      if (_isJobCancelled(jobId)) return;
      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason ?? _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      final recipes = _recipesFromResult(
        result,
        input: label,
        detectedSourceUrl: null,
        fallbackLanguage: locale ?? 'en',
      );
      if (recipes.isEmpty) {
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      await _completeParsedRecipesImport(
        userId: userId,
        jobId: jobId,
        recipes: recipes,
        locale: locale,
      );
    } catch (e, st) {
      if (_isJobCancelled(jobId)) return;
      Logger.error('Local video recipe parser job failed', e, st);
      await _refundCredit(creditSpend);
      await _markJobErrorSafely(
        service: service,
        userId: userId,
        jobId: jobId,
        message: _localizationsFor(locale).failedToParse,
        originalError: e,
        originalStackTrace: st,
      );
    } finally {
      if (tempUploadedUrl != null) {
        unawaited(
          ref.read(storageServiceProvider).deleteFile(tempUploadedUrl),
        );
      }
    }
  }

  Future<void> _runLocalImagesParsingJob({
    required String jobId,
    required List<RecipeMediaPart> images,
    required String label,
    required String? additionalContext,
    required String? locale,
    required String userId,
    required AiCreditSpend? creditSpend,
  }) async {
    final service = ref.read(recipeImportServiceProvider);
    final optimizer = ref.read(imageOptimizationServiceProvider);
    final parser = ref.read(aiServiceProvider);

    try {
      if (_isJobCancelled(jobId)) return;
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.processing,
      );

      final optimizedParts = <RecipeMediaPart>[];
      for (final img in images) {
        if (_isJobCancelled(jobId)) return;
        try {
          final opt = await optimizer.optimizeRecipeImage(img.bytes);
          optimizedParts.add(
            RecipeMediaPart(bytes: opt.bytes, mimeType: opt.mimeType),
          );
        } catch (_) {
          optimizedParts.add(img);
        }
      }

      if (_isJobCancelled(jobId)) return;
      final result = await parser.processMedia(
        mediaParts: optimizedParts,
        additionalContext: additionalContext,
        locale: locale,
      );

      if (_isJobCancelled(jobId)) return;
      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason ?? _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      final recipes = _recipesFromResult(
        result,
        input: label,
        detectedSourceUrl: null,
        fallbackLanguage: locale ?? 'en',
      );
      if (recipes.isEmpty) {
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      await _completeParsedRecipesImport(
        userId: userId,
        jobId: jobId,
        recipes: recipes,
        locale: locale,
      );
    } catch (e, st) {
      if (_isJobCancelled(jobId)) return;
      Logger.error('Local image recipe parser job failed', e, st);
      await _refundCredit(creditSpend);
      await _markJobErrorSafely(
        service: service,
        userId: userId,
        jobId: jobId,
        message: _localizationsFor(locale).failedToParse,
        originalError: e,
        originalStackTrace: st,
      );
    }
  }

  Future<void> _rejectBeforeSpend(
    String userId,
    String input,
    String? sourceUrl,
    String message, {
    RecipeImportStatus status = RecipeImportStatus.needsMoreContent,
  }) async {
    final service = ref.read(recipeImportServiceProvider);
    final jobId = await service.createJob(
      userId: userId,
      input: input,
      sourceUrl: sourceUrl,
    );
    try {
      await service.updateJobStatus(userId, jobId, status, error: message);
    } catch (e, st) {
      Logger.error(
        'RecipeParserController: _rejectBeforeSpend updateJobStatus failed',
        e,
        st,
      );
      if (status != RecipeImportStatus.error) {
        await _markJobErrorSafely(
          service: service,
          userId: userId,
          jobId: jobId,
          message: message,
          originalError: e,
          originalStackTrace: st,
        );
      } else {
        state = AsyncError(e, st);
      }
    }
  }

  Future<void> _runTextParsingJob(
    String jobId,
    String trimmed,
    String? locale,
    String userId,
    String inputHash,
    AiCreditSpend? creditSpend,
  ) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      if (_isJobCancelled(jobId)) return;
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.processing,
      );

      final parser = ref.read(aiServiceProvider);
      final result = await parser.process(trimmed, locale: locale);
      if (_isJobCancelled(jobId)) return;
      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason ?? _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      final recipes = _recipesFromResult(
        result,
        input: trimmed,
        detectedSourceUrl: null,
        fallbackLanguage: locale ?? 'en',
      );
      if (recipes.isEmpty) {
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      await _completeParsedRecipesImport(
        userId: userId,
        jobId: jobId,
        recipes: recipes,
        locale: locale,
      );
    } catch (e, st) {
      if (_isJobCancelled(jobId)) return;
      Logger.error('Text recipe parser job failed', e, st);
      await _refundCredit(creditSpend);
      await _markJobErrorSafely(
        service: service,
        userId: userId,
        jobId: jobId,
        message: _localizationsFor(locale).errorNoRecipeContent,
        originalError: e,
        originalStackTrace: st,
      );
    }
  }

  Future<void> _runParsingJob(
    String jobId,
    String trimmed,
    String sourceUrl,
    String? locale,
    String userId,
    String inputHash,
    AiCreditSpend? creditSpend, {
    WebRecipeExtraction? prefetchedExtraction,
  }) async {
    final service = ref.read(recipeImportServiceProvider);

    try {
      if (_isJobCancelled(jobId)) return;
      var parserInput = trimmed;
      final sharedText = recipeImportAdditionalContextFromInput(trimmed);
      Map<String, dynamic>? jsonLd;

      if (kDebugMode) print('PARSER: Processing Source URL: $sourceUrl');
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.processing,
      );
      if (_isJobCancelled(jobId)) return;

      if (_isVideoOnlyRecipeSource(sourceUrl)) {
        final isYouTubeSource =
            WebRecipeExtractor.videoPlatformForUrl(sourceUrl) == 'youtube';

        // On Web, browser CORS prevents shortlink resolution and direct social
        // video downloads for non-YouTube platforms, so route non-YouTube
        // video links directly to the server-side Cloud Function first.
        final shouldTryClientFirst = isYouTubeSource || !kIsWeb;

        WebRecipeExtraction? extraction;
        if (shouldTryClientFirst) {
          // 1. Try client-side metadata, transcript, direct video stream, carousel images,
          // or native YouTube video inspection first.
          extraction = await ref
              .read(webRecipeExtractorProvider)
              .extract(sourceUrl);

          final hasSubstantialSharedText =
              sharedText != null && sharedText.trim().length >= 80;
          final canTryClientVideoParse =
              (extraction != null &&
                  (extraction.hasRecipeEvidence ||
                      extraction.videoPlatform == 'youtube' ||
                      extraction.hasMultimodalMedia)) ||
              hasSubstantialSharedText;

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
                // Keep Google Search Grounding off before backend video inspection
                // on non-YouTube sources so the backend watches the real video first.
                allowSearchGrounding: isYouTubeSource,
              );
            } catch (e) {
              Logger.warn(
                'PARSER: Client video parse attempt failed; falling back to backend: $e',
              );
            }

            if (clientResult != null &&
                clientResult['needsMoreContent'] != true) {
              final recipes = _recipesFromResult(
                clientResult,
                input: trimmed,
                detectedSourceUrl: sourceUrl,
                fallbackVideoUrl:
                    extraction?.videoUrl ?? extraction?.embeddedYouTubeUrl,
                fallbackLanguage: locale ?? 'en',
                fallbackAuthor: extraction?.author,
                fallbackThumbUrl: extraction?.metaImages?.isNotEmpty == true
                    ? extraction!.metaImages!.first
                    : null,
              );

              if (recipes.isNotEmpty) {
                await _completeParsedRecipesImport(
                  userId: userId,
                  jobId: jobId,
                  recipes: recipes,
                  locale: locale,
                );

                _persistParsedCacheEntries(
                  inputHash: inputHash,
                  sourceUrl: sourceUrl,
                  recipes: recipes,
                );
                return;
              }
            }
          }
        }

        // 2. Cloud Function universal video pipeline (YouTube, Shorts, TikTok, Instagram,
        // Facebook, X, Reddit video+audio, Pinterest, Vimeo, Dailymotion, Streamable, direct MP4).
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.processing,
        );
        if (_isJobCancelled(jobId)) return;
        Map<String, dynamic> result;
        var backendCacheHit = false;
        try {
          result = await service.scrapeVideoMetadata(
            sourceUrl,
            sharedText: sharedText,
            creditLedgerId: creditSpend?.ledgerId,
            creditAccountId: creditSpend?.accountId,
            creditPeriodId: creditSpend?.periodId,
          );
          backendCacheHit = result['cacheHit'] == true;
        } catch (e, st) {
          Logger.warn('PARSER: Video backend scraper fallback error: $e\n$st');
          result = {
            'needsMoreContent': true,
            'reason': _localizationsFor(locale).errorLinkUnavailable,
          };
        }

        if (result['needsMoreContent'] == true &&
            result['rawEvidence'] is String &&
            (result['rawEvidence'] as String).trim().isNotEmpty) {
          final rawEvidence = result['rawEvidence'] as String;
          try {
            final parser = ref.read(aiServiceProvider);
            result = await parser.process(
              rawEvidence,
              locale: locale,
              allowSearchGrounding: false,
            );
          } catch (_) {}
        }

        if (result['needsMoreContent'] == true) {
          try {
            final parser = ref.read(aiServiceProvider);
            final groundingResult = await parser.process(
              sourceUrl,
              locale: locale,
              allowSearchGrounding: true,
            );
            if (groundingResult['needsMoreContent'] != true) {
              result = groundingResult;
            }
          } catch (_) {}
        }

        if (_isJobCancelled(jobId)) return;
        if (result['needsMoreContent'] == true) {
          final reason = result['reason']?.toString();
          final fallback = _localizationsFor(locale).errorLinkUnavailable;

          await _refundCredit(creditSpend);
          if (_isJobCancelled(jobId)) return;
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.needsMoreContent,
            error: reason ?? fallback,
          );
          return;
        }

        final resolvedCanonicalSourceUrl =
            result['canonicalUrl']?.toString().trim();
        final effectiveSourceUrl =
            (resolvedCanonicalSourceUrl != null &&
                resolvedCanonicalSourceUrl.isNotEmpty &&
                _isHttpUrl(resolvedCanonicalSourceUrl))
            ? resolvedCanonicalSourceUrl
            : sourceUrl;

        final recipes = _recipesFromResult(
          result,
          input: trimmed,
          detectedSourceUrl: effectiveSourceUrl,
          fallbackVideoUrl: extraction?.videoUrl,
          fallbackLanguage: locale ?? 'en',
          fallbackAuthor: extraction?.author,
          fallbackThumbUrl: extraction?.metaImages?.isNotEmpty == true
              ? extraction!.metaImages!.first
              : null,
        );

        if (recipes.isEmpty) {
          await _refundCredit(creditSpend);
          if (_isJobCancelled(jobId)) return;
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.error,
            error: _localizationsFor(locale).errorNoRecipeContent,
          );
          return;
        }

        if (backendCacheHit) {
          await _refundCredit(creditSpend);
        }

        await _completeParsedRecipesImport(
          userId: userId,
          jobId: jobId,
          recipes: recipes,
          locale: locale,
        );

        _persistParsedCacheEntries(
          inputHash: inputHash,
          sourceUrl: sourceUrl,
          resolvedCanonicalUrl: result['canonicalUrl']?.toString(),
          recipes: recipes,
          skipWrite: backendCacheHit,
        );
        return;
      }

      // Standard web page (or embedded-video blog, PDF, image, plain text):
      final extraction =
          prefetchedExtraction ??
          await ref.read(webRecipeExtractorProvider).extract(sourceUrl);

      Map<String, dynamic> result = const {'needsMoreContent': true};
      Map<String, dynamic>? backendResult;
      if (extraction != null &&
          (extraction.hasRecipeEvidence || extraction.hasMultimodalMedia)) {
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
            allowSearchGrounding: extraction.hasRecipeEvidence,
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
      }

      if (result['needsMoreContent'] == true) {
        // Fallback: Local scrape failed, lacked evidence, or returned needsMoreContent
        // (e.g. Web CORS proxy blocked, anti-bot, JS-rendered page, PDF/image URL, or embedded video).
        try {
          if (kDebugMode) {
            print(
              'PARSER: Escalating web source to backend universal scraper Cloud Function...',
            );
          }
          backendResult = await service.scrapeVideoMetadata(
            sourceUrl,
            sharedText: sharedText,
            creditLedgerId: creditSpend?.ledgerId,
            creditAccountId: creditSpend?.accountId,
            creditPeriodId: creditSpend?.periodId,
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

      if (_isJobCancelled(jobId)) return;
      if (result['needsMoreContent'] == true) {
        final reason = result['reason']?.toString();
        final fallback = _localizationsFor(locale).errorLinkUnavailable;

        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.needsMoreContent,
          error: reason ?? fallback,
        );
        return;
      }

      final recipes = _recipesFromResult(
        result,
        input: trimmed,
        detectedSourceUrl: sourceUrl,
        fallbackVideoUrl: extraction?.videoUrl,
        fallbackLanguage: locale ?? 'en',
        fallbackAuthor: extraction?.author,
        fallbackThumbUrl: extraction?.metaImages?.isNotEmpty == true
            ? extraction!.metaImages!.first
            : null,
      );

      if (recipes.isEmpty) {
        await _refundCredit(creditSpend);
        if (_isJobCancelled(jobId)) return;
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.error,
          error: _localizationsFor(locale).errorNoRecipeContent,
        );
        return;
      }

      final backendCacheHit =
          backendResult != null &&
          backendResult['needsMoreContent'] != true &&
          backendResult['cacheHit'] == true;
      if (backendCacheHit) {
        await _refundCredit(creditSpend);
      }

      await _completeParsedRecipesImport(
        userId: userId,
        jobId: jobId,
        recipes: recipes,
        locale: locale,
      );

      _persistParsedCacheEntries(
        inputHash: inputHash,
        sourceUrl: sourceUrl,
        resolvedCanonicalUrl: backendResult?['canonicalUrl']?.toString(),
        recipes: recipes,
        skipWrite: backendCacheHit,
      );
    } catch (e, st) {
      if (_isJobCancelled(jobId)) return;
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
        // Only ignore as a non-fatal background permission error if THIS job
        // has already transitioned out of busy state with a parsed recipe.
        final currentJob = state.asData?.value;
        final isSameJobCompleted =
            currentJob != null &&
            currentJob.id == jobId &&
            !currentJob.isBusy &&
            currentJob.parsedRecipe != null;
        if (!isSameJobCompleted) {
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
      } catch (firestoreError, firestoreSt) {
        if (kDebugMode) {
          print('CRITICAL PARSING ERROR: $errorMessage');
          print('FIRESTORE UPDATE FAILED: $firestoreError');
        }
        state = AsyncError(firestoreError, firestoreSt);
      }
    }
  }

  Future<String?> _createJobAfterSpend({
    required String userId,
    required String input,
    required String? sourceUrl,
    required AiCreditSpend? creditSpend,
  }) async {
    state = const AsyncLoading();
    try {
      return await ref
          .read(recipeImportServiceProvider)
          .createJob(userId: userId, input: input, sourceUrl: sourceUrl);
    } catch (e, st) {
      Logger.error(
        'RecipeParserController: createJob failed after credit spend',
        e,
        st,
      );
      await _refundCredit(creditSpend);
      state = AsyncError(e, st);
      return null;
    }
  }

  Future<void> _markJobErrorSafely({
    required RecipeImportService service,
    required String userId,
    required String jobId,
    required String message,
    required Object originalError,
    required StackTrace originalStackTrace,
  }) async {
    try {
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.error,
        error: message,
      );
    } catch (_) {
      state = AsyncError(originalError, originalStackTrace);
    }
  }

  void _persistParsedCacheEntries({
    required String inputHash,
    required String sourceUrl,
    required List<RecipeModel> recipes,
    String? resolvedCanonicalUrl,
    bool skipWrite = false,
  }) {
    // Client parsed_cache writes are intentionally omitted because parsed_cache
    // is server-write-only (managed by Cloud Functions video.js).
  }

  Future<void> _refundCredit(AiCreditSpend? creditSpend) async {
    await ref.read(aiCreditServiceProvider).refund(creditSpend);
  }

  Future<int> _completeParsedRecipesImport({
    required String userId,
    required String jobId,
    required List<RecipeModel> recipes,
    required String? locale,
  }) async {
    if (recipes.isEmpty || _isJobCancelled(jobId)) return 0;
    final service = ref.read(recipeImportServiceProvider);
    final primary = recipes.first;

    try {
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.importing,
        parsedRecipe: primary,
        parsedRecipes: recipes,
        reusedExistingRecipe: false,
      );

      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final region = personalization.region.trim().isNotEmpty
          ? personalization.region
          : null;
      final currency = personalization.currency.trim().isNotEmpty
          ? personalization.currency
          : null;

      final importedIds = <String>[];
      final importedRecipes = <RecipeModel>[];
      for (final recipe in recipes) {
        if (_isJobCancelled(jobId)) return 0;
        final recipeId = await service.importParsedRecipe(
          recipe,
          sourceJobId: jobId,
          region: region,
          currency: currency,
          multiRecipeCount: recipes.length,
        );
        importedIds.add(recipeId);
        importedRecipes.add(recipe.copyWith(id: recipeId));
      }

      if (_isJobCancelled(jobId)) return 0;
      final primaryImported = importedRecipes.first;
      final primaryId = importedIds.first;
      await service.updateJobStatus(
        userId,
        jobId,
        RecipeImportStatus.imported,
        parsedRecipe: primaryImported,
        parsedRecipes: importedRecipes,
        importedRecipeId: primaryId,
        importedRecipeIds: importedIds,
        reusedExistingRecipe: false,
      );

      if (locale != null) {
        try {
          final notificationText = _localizationsFor(locale);
          final notificationBody = importedRecipes.length > 1
              ? notificationText.importedRecipesCount(importedRecipes.length)
              : notificationText.recipeParsingFinishedBody(
                  primaryImported.title,
                );
          await NotificationService.createNotification(
            userId: userId,
            title: notificationText.recipeParsingFinished,
            body: notificationBody,
            type: NotificationType.system,
            metadata: {
              'recipeId': primaryId,
              'recipeIds': importedIds,
              'sourceJobId': jobId,
              if (primaryImported.sourceUrl != null)
                'sourceUrl': primaryImported.sourceUrl,
            },
          );

          final localNotificationService = ref.read(
            notificationServiceProvider,
          );
          final notifMetadata = {
            'recipeId': primaryId,
            'sourceJobId': jobId,
            if (primaryImported.sourceUrl != null)
              'sourceUrl': primaryImported.sourceUrl,
            'type': NotificationType.system.name,
          };
          await localNotificationService.showLocalNotification(
            title: notificationText.recipeParsingFinished,
            body: notificationBody,
            type: NotificationType.system,
            saveToHistory: false,
            metadata: notifMetadata,
            payload: json.encode(notifMetadata),
          );
        } catch (e) {
          if (kDebugMode) {
            print('PARSER: Notification creation failed (silently): $e');
          }
        }
      }
      return importedIds.length;
    } catch (e, st) {
      if (_isJobCancelled(jobId)) return 0;
      final errorMessage = _importErrorMessage(e);
      try {
        await service.updateJobStatus(
          userId,
          jobId,
          RecipeImportStatus.importError,
          error: errorMessage,
          parsedRecipe: primary,
          parsedRecipes: recipes,
          reusedExistingRecipe: false,
        );
      } catch (_) {
        try {
          await service.updateJobStatus(
            userId,
            jobId,
            RecipeImportStatus.importError,
            error: errorMessage,
            reusedExistingRecipe: false,
          );
        } catch (fallbackError, fallbackSt) {
          Logger.error(
            'RecipeParserController: Failed to transition import job to importError',
            fallbackError,
            fallbackSt,
          );
          state = AsyncError(e, st);
        }
      }
      return 0;
    }
  }

  Future<void> reset() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final currentJob = state.asData?.value;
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

    final currentJob = state.asData?.value;
    final includeJobId =
        (currentJob != null && currentJob.isBusy) ? currentJob.id : null;
    if (includeJobId != null) {
      _cancelledJobIds.add(includeJobId);
    }
    state = const AsyncData(null);

    _isStopping = true;
    try {
      await ref
          .read(recipeImportServiceProvider)
          .deleteBusyJobs(user.id, includeJobId: includeJobId);
    } catch (e) {
      if (kDebugMode) print('RecipeParserController: Job stop failed: $e');
    } finally {
      _isStopping = false;
    }
  }

  List<RecipeModel> _recipesFromResult(
    Map<String, dynamic> result, {
    required String input,
    required String? detectedSourceUrl,
    String? fallbackVideoUrl,
    required String fallbackLanguage,
    String? fallbackAuthor,
    String? fallbackThumbUrl,
  }) {
    final recipeMaps = GeminiRecipeParser.extractRecipeMaps(result);
    if (recipeMaps.isEmpty) {
      final single = _recipeFromResult(
        result,
        input: input,
        detectedSourceUrl: detectedSourceUrl,
        fallbackVideoUrl: fallbackVideoUrl,
        fallbackLanguage: fallbackLanguage,
      );
      if (single.ingredients.isEmpty || single.steps.isEmpty) return const [];
      return [_withFallbackMetadata(single, fallbackAuthor, fallbackThumbUrl)];
    }

    final models = <RecipeModel>[];
    for (final map in recipeMaps) {
      final parsed = _recipeFromResult(
        map,
        input: input,
        detectedSourceUrl: detectedSourceUrl,
        fallbackVideoUrl:
            fallbackVideoUrl ?? result['videoUrl']?.toString(),
        fallbackLanguage:
            fallbackLanguage.isNotEmpty
                ? fallbackLanguage
                : (result['originalLanguage']?.toString() ?? 'en'),
      );
      if (parsed.ingredients.isEmpty || parsed.steps.isEmpty) continue;
      models.add(
        _withFallbackMetadata(
          parsed,
          fallbackAuthor ?? result['sourceAuthor']?.toString(),
          fallbackThumbUrl ??
              result['mainImageUrl']?.toString() ??
              result['thumbnailUrl']?.toString(),
        ),
      );
    }
    return models;
  }

  RecipeModel _withFallbackMetadata(
    RecipeModel recipe,
    String? fallbackAuthor,
    String? fallbackThumbUrl,
  ) {
    final resolvedThumb =
        recipe.mainImageUrl ??
        fallbackThumbUrl ??
        youtubeVideoThumbnailUrl(recipe.videoUrl ?? recipe.sourceUrl);
    return RecipeModel(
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
      sourceAuthor: recipe.sourceAuthor ?? fallbackAuthor,
      originalLanguage: recipe.originalLanguage,
      visibility: 'private',
      tags: recipe.tags,
      imageUrls: recipe.imageUrls,
      videoUrl: recipe.videoUrl,
      mainImageUrl: resolvedThumb,
      thumbnailUrl: recipe.thumbnailUrl ?? resolvedThumb,
      notes: recipe.notes,
      portionSize: recipe.portionSize,
      videoDurationSeconds: recipe.videoDurationSeconds,
      hardware: recipe.hardware,
      originRegion: recipe.originRegion,
      nutrition: recipe.nutrition,
    );
  }

  RecipeModel _recipeFromResult(
    Map<String, dynamic> result, {
    required String input,
    required String? detectedSourceUrl,
    String? fallbackVideoUrl,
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
        final rawIngredientId = _cleanNullableText(item['ingredientId']);
        final ingredientId = PantryIngredientIds.canonicalize(
          ingredientId: rawIngredientId,
          name: name,
        );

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
            ingredientId: ingredientId.length > 160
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
                    (e) =>
                        e.isNotEmpty &&
                        e.length < 1500 &&
                        isPlayableRecipeVideoUrl(e),
                  )
                  .take(12),
            );
          } else if (stepData['videoUrl'] != null) {
            final u = stepData['videoUrl'].toString().trim();
            if (u.isNotEmpty &&
                u.length < 1500 &&
                isPlayableRecipeVideoUrl(u)) {
              stepVideos.add(u);
            }
          }

          final rawStart = stepData['videoTimestamp'];
          final parsedStart = rawStart != null
              ? _safeToInt(rawStart, fallback: -1)
              : -1;
          final videoTimestamp = parsedStart >= 0 ? parsedStart : null;
          final rawEnd = stepData['videoEndTimestamp'];
          final parsedEnd = rawEnd != null
              ? _safeToInt(rawEnd, fallback: -1)
              : -1;
          final videoEndTimestamp =
              videoTimestamp != null && parsedEnd > videoTimestamp
              ? parsedEnd
              : null;

          steps.add(
            Step(
              index: steps.length,
              instruction: instruction.length > 2000
                  ? instruction.substring(0, 2000)
                  : instruction,
              timers: timers.take(20).toList(),
              imageUrls: stepImages,
              videoUrls: stepVideos,
              videoTimestamp: videoTimestamp,
              videoEndTimestamp: videoEndTimestamp,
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

    final maxDurationSeconds =
        (result['videoDurationSeconds'] as num?)?.toInt();
    final resolvedSteps = normalizeParsedStepClips(
      steps,
      maxDurationSeconds: maxDurationSeconds,
    );
    final videoUrlRaw = result['videoUrl']?.toString().trim() ?? '';
    final fallbackYouTubeVideoUrl = sourceUrl != null
        ? _normalizedYouTubeWatchUrl(sourceUrl)
        : null;
    final playableRaw = isPlayableRecipeVideoUrl(videoUrlRaw)
        ? (_normalizedYouTubeWatchUrl(videoUrlRaw) ?? videoUrlRaw)
        : null;
    final playableFallback = isPlayableRecipeVideoUrl(fallbackVideoUrl)
        ? (_normalizedYouTubeWatchUrl(fallbackVideoUrl!) ??
              fallbackVideoUrl.trim())
        : null;
    final effectiveVideoUrl =
        playableRaw ?? playableFallback ?? (fallbackYouTubeVideoUrl ?? '');
    final thumbnailUrlRaw = result['thumbnailUrl']?.toString().trim() ?? '';

    final rawSourceAuthor = _cleanNullableText(result['sourceAuthor']);
    final nutrition = NutritionInfo.tryFromMap(
      result['nutrition'],
      fallbackBasis: 'per_serving',
      fallbackSource: 'ai_estimate',
      fallbackConfidence: 'medium',
    );

    return RecipeModel(
      id: '',
      title: rawTitle.length > 200 ? rawTitle.substring(0, 200) : rawTitle,
      description: rawDescription.length > 3000
          ? rawDescription.substring(0, 3000)
          : rawDescription,
      ingredients: ingredients,
      steps: resolvedSteps,
      authorId: ref.read(authStateProvider).asData?.value?.id ?? '',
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
      visibility: 'private',
      tags: tags,
      imageUrls: finalImageUrls,
      videoUrl: effectiveVideoUrl.isEmpty
          ? null
          : (effectiveVideoUrl.length > 1500
                ? effectiveVideoUrl.substring(0, 1500)
                : effectiveVideoUrl),
      videoDurationSeconds: maxDurationSeconds,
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
      nutrition: nutrition,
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
    'nutrition',
    'translations',
    'variations',
  };
  payload.removeWhere((key, _) => !allowedKeys.contains(key));
  return payload;
}

Map<String, dynamic> parsedRecipesCachePayload(
  List<RecipeModel> recipes, {
  String? canonicalUrl,
  bool includeTimestamp = false,
}) {
  if (recipes.isEmpty) return const {};
  final primary = parsedRecipeCachePayload(recipes.first);
  return {
    ...primary,
    if (recipes.length > 1)
      'recipes': recipes.map(parsedRecipeCachePayload).toList(),
    if (canonicalUrl != null && canonicalUrl.trim().isNotEmpty)
      'canonicalUrl': canonicalUrl.trim(),
    if (includeTimestamp) 'cachedAt': FieldValue.serverTimestamp(),
  };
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

String? _normalizedYouTubeWatchUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri != null) {
    final host = uri.host.toLowerCase();
    if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
      final vParam = uri.queryParameters['v'];
      if (vParam != null && RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(vParam)) {
        return 'https://www.youtube.com/watch?v=$vParam';
      }
    }
  }
  final match = RegExp(
    r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:[^#\s]*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{6,20})',
    caseSensitive: false,
  ).firstMatch(url);
  final videoId = match?.group(1);
  if (videoId == null || videoId.isEmpty) return null;
  return 'https://www.youtube.com/watch?v=$videoId';
}

/// Normalizes extracted step video clip bounds so each timestamped step has a
/// valid `[videoTimestamp, videoEndTimestamp]` range within [maxDurationSeconds].
List<Step> normalizeParsedStepClips(
  List<Step> steps, {
  int? maxDurationSeconds,
}) {
  if (steps.isEmpty) return steps;

  final maxSec =
      maxDurationSeconds != null && maxDurationSeconds > 0
          ? maxDurationSeconds
          : null;

  final updated = <Step>[
    for (var i = 0; i < steps.length; i++) steps[i],
  ];

  for (var i = 0; i < updated.length; i++) {
    final step = updated[i];
    final rawStart = step.videoTimestamp;
    if (rawStart == null || rawStart < 0) continue;
    if (maxSec != null && rawStart >= maxSec) {
      updated[i] = Step(
        index: step.index,
        instruction: step.instruction,
        timers: step.timers,
        imageUrls: step.imageUrls,
        videoUrls: step.videoUrls,
        videoTimestamp: null,
        videoEndTimestamp: null,
      );
      continue;
    }
    final start = rawStart;

    var end = step.videoEndTimestamp;
    if (end != null && maxSec != null && end > maxSec) {
      end = maxSec > start ? maxSec : null;
    }
    if (end == null || end <= start) {
      end = null;
      for (var j = i + 1; j < updated.length; j++) {
        final nextStart = updated[j].videoTimestamp;
        if (nextStart != null &&
            nextStart > start &&
            (maxSec == null || nextStart <= maxSec)) {
          end = nextStart;
          break;
        }
      }
    }

    // Clear degenerate 0s start when neither an end bound nor another step's
    // later timestamp establishes an actual timeline range.
    final normalizedStart = (start == 0 && end == null) ? null : start;
    updated[i] = Step(
      index: step.index,
      instruction: step.instruction,
      timers: step.timers,
      imageUrls: step.imageUrls,
      videoUrls: step.videoUrls,
      videoTimestamp: normalizedStart,
      videoEndTimestamp: normalizedStart == null ? null : end,
    );
  }

  return updated;
}

bool _isVideoOnlyRecipeSource(String sourceUrl) {
  return WebRecipeExtractor.isVideoPlatformUrl(sourceUrl);
}

/// Returns true only when [url] is a playable media source: either a YouTube
/// URL (handled by [StepYouTubeEmbed]) or a direct video stream URL (handled by
/// [VideoPlayerController]), rejecting HTML social post permalinks.
bool isPlayableRecipeVideoUrl(String? url) {
  if (url == null) return false;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return false;
  }

  if (_normalizedYouTubeWatchUrl(trimmed) != null) {
    return true;
  }

  final lowerUrl = trimmed.toLowerCase();
  final lowerPath = uri.path.toLowerCase();
  final lowerHost = uri.host.toLowerCase();

  if (RegExp(r'\.(jpe?g|png|webp|gif|svg|heic|avif)$').hasMatch(lowerPath)) {
    return false;
  }

  if (lowerPath.endsWith('.mp4') ||
      lowerPath.endsWith('.m3u8') ||
      lowerPath.endsWith('.webm') ||
      lowerPath.endsWith('.mov') ||
      lowerPath.endsWith('.m4v') ||
      lowerPath.endsWith('.3gp') ||
      lowerPath.endsWith('.mpd')) {
    return true;
  }

  if (lowerHost.contains('video.twimg.com') ||
      lowerHost.contains('googlevideo.com') ||
      lowerHost.contains('tiktokcdn') ||
      (lowerHost.contains('cdninstagram.com') &&
          (lowerUrl.contains('.mp4') || lowerPath.contains('/v/t'))) ||
      (lowerHost.contains('fbcdn.net') &&
          (lowerUrl.contains('.mp4') || lowerUrl.contains('video'))) ||
      lowerHost.contains('xhscdn.com') ||
      lowerHost.contains('vimeocdn.com') ||
      lowerHost.contains('cdn-cf-east.streamable.com') ||
      lowerUrl.contains('pinimg.com/videos/') ||
      (lowerHost.contains('v.redd.it') &&
          (lowerPath.contains('dash_') ||
              lowerPath.contains('cmaf_') ||
              lowerPath.contains('hls'))) ||
      (lowerHost.contains('firebasestorage.googleapis.com') &&
          RegExp(r'\.(mp4|mov|webm|m4v)').hasMatch(Uri.decodeFull(lowerPath)))) {
    return true;
  }

  if (uri.queryParameters.values.any(
    (v) => v.toLowerCase().contains('video/mp4'),
  )) {
    return true;
  }

  return false;
}

String _getAiCreditDeniedMessage(String? locale, AiCreditDenialReason? reason) {
  final t = _localizationsFor(locale);
  return switch (reason) {
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.guestAiLimitReached =>
      'GUEST_AI_LIMIT_REACHED: You have used your 1 free guest AI preview. Sign up free to keep all your saved recipes and continue.',
    AiCreditDenialReason.guestAiDisabled =>
      'Guest AI preview is temporarily unavailable. Sign up free to continue.',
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
      'videoEndTimestamp': null,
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

  final nutritionInfo = NutritionInfo.tryFromMap(
    jsonLd['nutrition'],
    fallbackBasis: 'per_serving',
    fallbackSource: 'manual',
    fallbackConfidence: 'high',
  );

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
    if (nutritionInfo != null) 'nutrition': nutritionInfo.toMap(),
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

