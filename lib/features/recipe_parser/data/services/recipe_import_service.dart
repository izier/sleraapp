import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../../recipe/data/services/recipe_cost_sidecar_service.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/data/models/recipe_model.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';

final recipeImportServiceProvider = Provider((ref) {
  return RecipeImportService(
    dio: Dio(),
    auth: FirebaseAuth.instance,
    appCheck: FirebaseAppCheck.instance,
    costSidecarService: ref.watch(recipeCostSidecarServiceProvider),
  );
});

class RecipeImportService {
  RecipeImportService({
    required Dio dio,
    required FirebaseAuth auth,
    required FirebaseAppCheck appCheck,
    required RecipeCostSidecarService costSidecarService,
  }) : _dio = dio,
       _auth = auth,
       _appCheck = appCheck,
       _costSidecarService = costSidecarService;

  static const _baseUrl =
      'https://asia-southeast2-bumbu-351fc.cloudfunctions.net';

  final _db = FirebaseFirestore.instance;
  final Dio _dio;
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;
  final RecipeCostSidecarService _costSidecarService;

  Stream<RecipeImportJob?> watchLatestJob(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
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
    bool? reusedExistingRecipe,
    List<GeneratedIngredientPriceEstimate>? nationalPriceEstimates,
    Map<String, dynamic>? priceEstimateSummary,
  }) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc(jobId)
        .update({
          'status': status.name,
          'error': error,
          ...(parsedRecipe == null
              ? const {}
              : {
                  'parsedRecipe': parsedRecipe.toMap(includeSearchIndex: false),
                }),
          'reusedExistingRecipe': reusedExistingRecipe,
          ...(nationalPriceEstimates == null
              ? const {}
              : {
                  'nationalPriceEstimates': nationalPriceEstimates
                      .map((estimate) => estimate.toMap())
                      .toList(),
                }),
          ...(priceEstimateSummary == null
              ? const {}
              : {'priceEstimateSummary': priceEstimateSummary}),
          'updatedAt': FieldValue.serverTimestamp(),
        });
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
      '$_baseUrl/importparsedrecipe',
      data: {'recipe': _jsonPayloadForRecipe(recipe)},
      options: Options(headers: await _headers(idToken)),
    );

    final recipeId = response.data?['recipeId']?.toString();
    if (recipeId == null || recipeId.isEmpty) {
      throw StateError('recipe-import-failed');
    }
    if (nationalPriceEstimates.isNotEmpty &&
        region != null &&
        region.trim().isNotEmpty &&
        currency != null &&
        currency.trim().isNotEmpty) {
      final sidecar = RecipeCostSidecarService.buildFromGeneratedEstimates(
        userId: userId,
        recipe: recipe,
        recipeId: recipeId,
        region: region,
        currency: currency,
        estimates: nationalPriceEstimates,
        sourceJobId: sourceJobId,
        sourceUrl: recipe.sourceUrl,
      );
      if (sidecar != null) {
        await _costSidecarService.setSidecar(sidecar);
      }
    }
    return recipeId;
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
              '',
              data['parsedRecipe'] as Map<String, dynamic>,
            )
          : null,
      error: data['error'],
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
              'videoUrl': step.videoUrl,
              'videoTimestamp': step.videoTimestamp,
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
