import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/social/creator_claim_service.dart';

final creatorClaimServiceProvider = Provider((ref) {
  return CreatorClaimService(
    dio: Dio(),
    auth: FirebaseAuth.instance,
    appCheck: FirebaseAppCheck.instance,
  );
});
