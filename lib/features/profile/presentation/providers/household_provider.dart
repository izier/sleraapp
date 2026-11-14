import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/household.dart';

/// Live stream of all households that the current signed-in user is a member of.
final userHouseholdsProvider = StreamProvider<List<Household>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream.value(const <Household>[]);
  }

  return FirebaseFirestore.instance
      .collection('households')
      .where('memberIds', arrayContains: user.id)
      .snapshots()
      .map((snapshot) {
        final list = snapshot.docs.map(Household.fromDoc).toList();
        list.sort((a, b) {
          if (a.id == user.currentHouseholdId) return -1;
          if (b.id == user.currentHouseholdId) return 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        return list;
      });
});

class HouseholdService {
  const HouseholdService();

  Future<Map<String, dynamic>> createHousehold(String name) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    final response = await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('createhousehold'),
      data: {'name': name},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );

    return response.data ?? <String, dynamic>{};
  }

  Future<void> switchHousehold(String householdId) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('switchhousehold'),
      data: {'householdId': householdId},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
  }

  Future<void> deleteHousehold(String householdId) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('unauthenticated');
    }

    await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('deletehousehold'),
      data: {'householdId': householdId},
      options: Options(
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
  }
}

final householdServiceProvider = Provider<HouseholdService>((ref) {
  return const HouseholdService();
});
