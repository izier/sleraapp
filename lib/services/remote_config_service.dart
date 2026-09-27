import 'dart:async';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  return RemoteConfigService(FirebaseRemoteConfig.instance);
});

class RemoteConfigService {
  RemoteConfigService(this._remoteConfig);
  final FirebaseRemoteConfig _remoteConfig;

  static const _recipeParserId = 'recipe-parser';
  static const _recipeTranslatorId = 'recipe-translator';
  static const _recipeAdapterId = 'recipe-adapter';
  static const _receiptParserId = 'receipt-parser';
  static const _recipePriceEstimatorId = 'recipe-price-estimator';

  Future<void> initialize() async {
    try {
      await _remoteConfig.setDefaults({
        _recipeParserId: 'recipe-parser',
        _recipeTranslatorId: 'recipe-translator',
        _recipeAdapterId: 'recipe-adapter',
        _receiptParserId: 'receipt-parser',
        _recipePriceEstimatorId: 'recipe-price-estimator',
      });

      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 5)
              : const Duration(hours: 12),
        ),
      );

      // Do not block bootstrap / runApp with network fetch; activate in background
      unawaited(_remoteConfig.fetchAndActivate());
    } catch (e) {
      if (kDebugMode) {
        print('RemoteConfigService: Initialization failed: $e');
      }
    }
  }

  String get recipeParserTemplateId => _remoteConfig.getString(_recipeParserId);
  String get recipeTranslatorTemplateId =>
      _remoteConfig.getString(_recipeTranslatorId);
  String get recipeAdapterTemplateId =>
      _remoteConfig.getString(_recipeAdapterId);
  String get receiptParserTemplateId =>
      _remoteConfig.getString(_receiptParserId);
  String get recipePriceEstimatorTemplateId =>
      _remoteConfig.getString(_recipePriceEstimatorId);
}
