import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/recipe.dart';
import '../models/recipe_model.dart';

final publicVariationServiceProvider = Provider((ref) {
  return PublicVariationService(
    dio: DioClient.createDio(),
    auth: FirebaseAuth.instance,
    appCheck: FirebaseAppCheck.instance,
    firestore: FirebaseFirestore.instance,
  );
});

final publicRecipeVariationsProvider =
    StreamProvider.autoDispose.family<List<Recipe>, String>((
      ref,
      parentRecipeId,
    ) {
      if (parentRecipeId.trim().isEmpty) {
        return Stream.value(const <Recipe>[]);
      }

      return FirebaseFirestore.instance
          .collection('recipes')
          .where('parentRecipeId', isEqualTo: parentRecipeId)
          .where('sourceType', isEqualTo: 'variation')
          .where('visibility', isEqualTo: 'public')
          .snapshots()
          .map((snapshot) {
            final recipes = snapshot.docs
                .map((doc) => RecipeModel.fromMap(doc.id, doc.data()))
                .toList();
            recipes.sort((a, b) {
              final aTemplate = a.variationKind == 'template' ? 0 : 1;
              final bTemplate = b.variationKind == 'template' ? 0 : 1;
              if (aTemplate != bTemplate) return aTemplate - bTemplate;
              return a.title.toLowerCase().compareTo(b.title.toLowerCase());
            });
            return recipes;
          });
    });

class PublicVariationService {
  PublicVariationService({
    required Dio dio,
    required FirebaseAuth auth,
    required FirebaseAppCheck appCheck,
    required FirebaseFirestore firestore,
  }) : _dio = dio,
       _auth = auth,
       _appCheck = appCheck,
       _firestore = firestore;

  final Dio _dio;
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;
  final FirebaseFirestore _firestore;

  Future<Recipe> publishVariation({
    required Recipe parentRecipe,
    required Recipe variation,
    required String goal,
    required String goalKey,
    required String variationKind,
  }) async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('not-authenticated');
    }

    final response = await _dio.post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('publishpublicvariation'),
      data: {
        'parentRecipeId': parentRecipe.id,
        'goal': goal,
        'goalKey': goalKey,
        'variationKind': variationKind,
        'recipe': _jsonPayloadForRecipe(variation),
      },
      options: Options(headers: await _headers(idToken)),
    );

    final recipeId = response.data?['recipeId']?.toString();
    if (recipeId == null || recipeId.isEmpty) {
      throw StateError('variation-publish-failed');
    }

    final doc = await _firestore.collection('recipes').doc(recipeId).get();
    final data = doc.data();
    if (!doc.exists || data == null) {
      throw StateError('variation-not-found');
    }
    return RecipeModel.fromMap(doc.id, data);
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

  Map<String, dynamic> _jsonPayloadForRecipe(Recipe recipe) =>
      jsonPayloadForRecipe(recipe);

  @visibleForTesting
  static Map<String, dynamic> jsonPayloadForRecipe(Recipe recipe) {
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
      'relationshipGrade': recipe.relationshipGrade,
      'relationshipReason': recipe.relationshipReason,
      'generatedGoalSummary': recipe.generatedGoalSummary,
      'inspiredByVariationRequest': recipe.inspiredByVariationRequest,
      if (recipe.nutrition != null) 'nutrition': recipe.nutrition!.toMap(),
    };
  }
}
