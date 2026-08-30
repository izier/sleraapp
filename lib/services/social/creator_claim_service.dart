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
    if (recipe.sourceType != 'imported' && recipe.sourceUrl == null) return false;

    final userHandle = (user.username.isNotEmpty ? user.username : user.displayName)
        .replaceAll('@', '')
        .trim()
        .toLowerCase();

    if (userHandle.isEmpty) return false;

    final authorName = (recipe.authorName ?? '').replaceAll('@', '').trim().toLowerCase();
    final sourceAuthor = (recipe.sourceAuthor ?? '').replaceAll('@', '').trim().toLowerCase();

    return userHandle == authorName || userHandle == sourceAuthor || authorName.contains(userHandle);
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
