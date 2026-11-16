import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/config/cloud_functions_config.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/recipe/domain/entities/recipe.dart';

class CreatorClaimService {
  CreatorClaimService({
    required Dio dio,
    required FirebaseAuth auth,
    required FirebaseAppCheck appCheck,
  })  : _dio = dio,
        _auth = auth,
        _appCheck = appCheck;

  final Dio _dio;
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;

  bool canUserClaimRecipe(Recipe recipe, AppUser? user) {
    if (user == null) return false;
    if (recipe.isVerifiedCreator == true) return false;
    if (recipe.authorId != 'external_source') return false;
    if (recipe.sourceType != 'imported' && recipe.sourceUrl == null) return false;

    final userHandles = <String>{
      if (user.username.trim().isNotEmpty)
        user.username.replaceAll('@', '').trim().toLowerCase(),
      if (user.displayName.trim().isNotEmpty)
        user.displayName.replaceAll('@', '').trim().toLowerCase(),
    }..removeWhere((h) => h.isEmpty);

    if (userHandles.isEmpty) return false;

    final sourceAuthor =
        (recipe.sourceAuthor ?? '').replaceAll('@', '').trim().toLowerCase();
    final authorName =
        (recipe.authorName ?? '').replaceAll('@', '').trim().toLowerCase();
    final targetAttribution = sourceAuthor.isNotEmpty ? sourceAuthor : authorName;

    if (targetAttribution.isEmpty) return false;
    return userHandles.contains(targetAttribution);
  }

  Future<bool> claimRecipe({
    required String recipeId,
    required String creatorHandle,
  }) async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('not-authenticated');
    }

    final appCheckToken = await _appCheck.getToken();

    final headers = <String, dynamic>{
      'Authorization': 'Bearer $idToken',
    };
    if (appCheckToken != null && appCheckToken.isNotEmpty) {
      headers['X-Firebase-AppCheck'] = appCheckToken;
    }

    final response = await _dio.post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('claimcreatorrecipe'),
      data: {
        'recipeId': recipeId,
        'creatorHandle': creatorHandle,
      },
      options: Options(headers: headers),
    );


    return response.data?['success'] == true;
  }
}
