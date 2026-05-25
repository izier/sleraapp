import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  return RemoteConfigService(FirebaseRemoteConfig.instance);
});

class RemoteConfigService {
  RemoteConfigService(this._remoteConfig);
  final FirebaseRemoteConfig _remoteConfig;

  static const _recipeParserId = 'prompt_id_recipe_parser';
  static const _recipeTranslatorId = 'prompt_id_recipe_translator';
  static const _recipeAdapterId = 'prompt_id_recipe_adapter';
  static const _receiptParserId = 'prompt_id_receipt_parser';

  Future<void> initialize() async {
    try {
      await _remoteConfig.setDefaults({
        _recipeParserId: 'recipe_parser',
        _recipeTranslatorId: 'recipe_translator',
        _recipeAdapterId: 'recipe_adapter',
        _receiptParserId: 'receipt_parser',
      });

      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 5)
              : const Duration(hours: 12),
        ),
      );

      await _remoteConfig.fetchAndActivate();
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
}
