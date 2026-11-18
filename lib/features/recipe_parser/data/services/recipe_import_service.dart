import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../../recipe/data/services/recipe_cost_sidecar_service.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../../../core/utils/logger.dart';

import '../../../../services/analytics/kitchen_metrics_tracker.dart';

final recipeImportServiceProvider = Provider((ref) {
  return RecipeImportService(
    dio: DioClient.createDio(),
    auth: FirebaseAuth.instance,
    appCheck: FirebaseAppCheck.instance,
    costSidecarService: ref.watch(recipeCostSidecarServiceProvider),
    metricsTracker: ref.watch(kitchenMetricsTrackerProvider),
  );
});

class RecipeImportService {
  RecipeImportService({
    required Dio dio,
    required FirebaseAuth auth,
    required FirebaseAppCheck appCheck,
    required RecipeCostSidecarService costSidecarService,
    KitchenMetricsTracker? metricsTracker,
  }) : _dio = dio,
       _auth = auth,
       _appCheck = appCheck,
       _costSidecarService = costSidecarService,
       _metricsTracker = metricsTracker;

  final _db = FirebaseFirestore.instance;
  final Dio _dio;
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;
  final RecipeCostSidecarService _costSidecarService;
  final KitchenMetricsTracker? _metricsTracker;

  Stream<RecipeImportJob?> watchLatestJob(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .handleError((error, stackTrace) {
          Logger.warn('watchLatestJob snapshot error: $error');
        })
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return _mapFromFirestore(snapshot.docs.first);
        });
  }

  Future<String> createJob({
    required String userId,
    required String input,
    String? sourceUrl,
  }) async {
    final doc = _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc();

    await doc.set({
      'id': doc.id,
      'userId': userId,
      'input': input,
      'sourceUrl': sourceUrl,
      'status': RecipeImportStatus.checkingDuplicate.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  Future<void> updateJobStatus(
    String userId,
    String jobId,
    RecipeImportStatus status, {
    String? error,
    RecipeModel? parsedRecipe,
    String? importedRecipeId,
    bool? reusedExistingRecipe,
    List<GeneratedIngredientPriceEstimate>? nationalPriceEstimates,
    Map<String, dynamic>? priceEstimateSummary,
  }) async {
    final updates = <String, dynamic>{
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (error != null) {
      updates['error'] = error.substring(
        0,
        error.length > 1000 ? 1000 : error.length,
      );
    }
    if (parsedRecipe != null) {
      updates['parsedRecipe'] = parsedRecipe.toMap(includeSearchIndex: false);
    }
    if (importedRecipeId != null) {
      updates['importedRecipeId'] = importedRecipeId;
    }
    if (reusedExistingRecipe != null) {
      updates['reusedExistingRecipe'] = reusedExistingRecipe;
    }
    if (nationalPriceEstimates != null) {
      updates['nationalPriceEstimates'] = nationalPriceEstimates
          .map((estimate) => estimate.toMap())
          .toList();
    }
    if (priceEstimateSummary != null) {
      updates['priceEstimateSummary'] = priceEstimateSummary;
    }

    await _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc(jobId)
        .update(updates);
  }

  Future<void> deleteJob(String userId, String jobId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc(jobId)
        .delete();
  }

  Future<String> importParsedRecipe(
    Recipe recipe, {
    List<GeneratedIngredientPriceEstimate> nationalPriceEstimates = const [],
    String? sourceJobId,
    String? region,
    String? currency,
  }) async {
    final idToken = await _auth.currentUser?.getIdToken();
    final userId = _auth.currentUser?.uid;
    if (idToken == null || idToken.isEmpty || userId == null) {
      throw StateError('not-authenticated');
    }

    final response = await _dio.post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('importparsedrecipe'),
      data: {
        'recipe': _jsonPayloadForRecipe(recipe),
        'nationalPriceEstimates': nationalPriceEstimates.map((estimate) {
          final map = estimate.toMap();
          map['generatedAt'] = estimate.generatedAt.toIso8601String();
          map['expiresAt'] = estimate.expiresAt.toIso8601String();
          return map;
        }).toList(),
        if (region != null && region.trim().isNotEmpty) 'priceRegion': region,
        if (currency != null && currency.trim().isNotEmpty)
          'priceCurrency': currency,
        if (sourceJobId != null && sourceJobId.trim().isNotEmpty)
          'sourceJobId': sourceJobId,
      },
      options: Options(headers: await _headers(idToken)),
    );

    final recipeId = response.data?['recipeId']?.toString();
    if (recipeId == null || recipeId.isEmpty) {
      throw StateError('recipe-import-failed');
    }
    for (final entry in _estimateGroups(nationalPriceEstimates).entries) {
      final groupRegion = entry.key.$1;
      final groupCurrency = entry.key.$2;
      final sidecar = RecipeCostSidecarService.buildFromGeneratedEstimates(
        userId: userId,
        recipe: recipe,
        recipeId: recipeId,
        region: groupRegion,
        currency: groupCurrency,
        estimates: entry.value,
        sourceJobId: sourceJobId,
        sourceUrl: recipe.sourceUrl,
      );
      if (sidecar != null) {
        await _costSidecarService.setSidecar(sidecar);
      }
    }
    return recipeId;
  }

  Future<Map<String, dynamic>> scrapeVideoMetadata(
    String url, {
    String? sharedText,
  }) async {
    final startTime = DateTime.now();
    await _metricsTracker?.trackImportStarted(
      url: url,
      sourceType: url.contains('youtube') || url.contains('youtu.be') ? 'youtube' : 'web',
    );

    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      await _metricsTracker?.trackImportFailed(
        url: url,
        reason: 'not-authenticated',
        errorCode: 'UNAUTHENTICATED',
      );
      throw StateError('not-authenticated');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('scrapevideometadata'),
        data: {
          'url': url,
          if (sharedText != null && sharedText.trim().isNotEmpty)
            'sharedText': sharedText.trim(),
        },
        options: Options(
          headers: await _headers(idToken),
          receiveTimeout: const Duration(seconds: 180),
          sendTimeout: kIsWeb ? null : const Duration(seconds: 60),
        ),
      );

      final data = response.data ?? const {};
      if (data['needsMoreContent'] == true) {
        await _metricsTracker?.trackImportFailed(
          url: url,
          reason: data['reason']?.toString() ?? 'insufficient-evidence',
          errorCode: 'NEEDS_MORE_CONTENT',
        );
      } else {
        await _metricsTracker?.trackImportCompleted(
          url: url,
          recipeId: data['id']?.toString() ?? 'scraped_recipe',
          duration: DateTime.now().difference(startTime),
        );
      }

      return data;
    } catch (e) {
      await _metricsTracker?.trackImportFailed(
        url: url,
        reason: e.toString(),
        errorCode: 'HTTP_ERROR',
      );
      rethrow;
    }
  }

  Map<(String, String), List<GeneratedIngredientPriceEstimate>> _estimateGroups(
    Iterable<GeneratedIngredientPriceEstimate> estimates,
  ) {
    final groups = <(String, String), List<GeneratedIngredientPriceEstimate>>{};
    for (final estimate in estimates) {
      final region = estimate.region.trim();
      final currency = estimate.currency.trim().toUpperCase();
      if (region.isEmpty || currency.isEmpty) continue;
      final key = (region, currency);
      groups.putIfAbsent(key, () => []).add(estimate);
    }
    return groups;
  }

  RecipeImportJob _mapFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return RecipeImportJob(
      id: data['id'] ?? doc.id,
      userId: data['userId'] ?? '',
      input: data['input'] ?? '',
      sourceUrl: data['sourceUrl'],
      status: RecipeImportStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => RecipeImportStatus.idle,
      ),
      parsedRecipe: data['parsedRecipe'] != null
          ? RecipeModel.fromMap(
              data['importedRecipeId']?.toString() ?? '',
              data['parsedRecipe'] as Map<String, dynamic>,
            )
          : null,
      error: data['error'],
      importedRecipeId: data['importedRecipeId']?.toString(),
      reusedExistingRecipe: data['reusedExistingRecipe'] ?? false,
      nationalPriceEstimates: (data['nationalPriceEstimates'] as List? ?? [])
          .whereType<Map>()
          .map((item) {
            return GeneratedIngredientPriceEstimate.fromMap(
              item['id']?.toString() ?? '',
              Map<String, dynamic>.from(item),
            );
          })
          .where((estimate) => estimate.estimatedPrice > 0)
          .toList(),
      priceEstimateSummary: Map<String, dynamic>.from(
        data['priceEstimateSummary'] ?? const {},
      ),
      createdAt: _dateTimeFromMap(data['createdAt']),
      updatedAt: _dateTimeFromMap(data['updatedAt']),
    );
  }

  DateTime _dateTimeFromMap(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  Future<Map<String, String>> _headers(String idToken) async {
    final appCheckToken = await _appCheck.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
      if (appCheckToken != null && appCheckToken.isNotEmpty)
        'X-Firebase-AppCheck': appCheckToken,
    };
  }

  Map<String, dynamic> _jsonPayloadForRecipe(Recipe recipe) {
    return {
      'title': recipe.title,
      'description': recipe.description,
      'ingredients': recipe.ingredients
          .map(
            (ingredient) => {
              'id': ingredient.id,
              'name': ingredient.name,
              'displayName': ingredient.displayName,
              'quantity': ingredient.quantity,
              'unit': ingredient.unit,
              'note': ingredient.note,
              'ingredientId': ingredient.ingredientId,
            },
          )
          .toList(),
      'steps': recipe.steps
          .map(
            (step) => {
              'index': step.index,
              'instruction': step.instruction,
              'timers': step.timers,
              'imageUrls': step.imageUrls,
              'videoUrls': step.videoUrls,
              'videoTimestamp': step.videoTimestamp,
              'videoEndTimestamp': step.videoEndTimestamp,
            },
          )
          .toList(),
      'servings': recipe.servings,
      'sourceUrl': recipe.sourceUrl,
      'sourceAuthor': recipe.sourceAuthor,
      'originalLanguage': recipe.originalLanguage,
      'tags': recipe.tags,
      'imageUrls': recipe.imageUrls,
      'videoUrl': recipe.videoUrl,
      'mainImageUrl': recipe.mainImageUrl,
      'thumbnailUrl': recipe.thumbnailUrl,
      'notes': recipe.notes,
      'portionSize': recipe.portionSize,
      'hardware': recipe.hardware,
      'originRegion': recipe.originRegion,
      'translations': recipe.translations,
    };
  }
}
