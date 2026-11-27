import 'dart:async';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/feature_flags/app_features.dart';

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  return RemoteConfigService(FirebaseRemoteConfig.instance);
});

class RemoteConfigService {
  RemoteConfigService(this._remoteConfig);
  final FirebaseRemoteConfig _remoteConfig;

  final Map<AppFeature, bool> _localDebugOverrides = {};
  final Map<String, String> _localStringOverrides = {};
  final StreamController<int> _revisionController =
      StreamController<int>.broadcast();
  StreamSubscription<RemoteConfigUpdate>? _configUpdateSubscription;
  int _revision = 0;

  /// Stream that emits whenever Remote Config values or debug overrides change.
  Stream<int> get onRevisionChanged => _revisionController.stream;

  /// Current configuration revision counter.
  int get revision => _revision;

  void _notifyRevisionChanged() {
    _revision++;
    if (!_revisionController.isClosed) {
      _revisionController.add(_revision);
    }
  }

  static const _recipeParserId = 'prompt_recipe_parser';
  static const _recipeTranslatorId = 'prompt_recipe_translator';
  static const _recipeAdapterId = 'prompt_recipe_adapter';
  static const _receiptParserId = 'prompt_receipt_parser';
  static const _recipePriceEstimatorId = 'prompt_recipe_price_estimator';

  static const aiModelFastKey = 'ai_model_fast';
  static const aiModelBalancedKey = 'ai_model_balanced';
  static const aiModelMultimodalKey = 'ai_model_multimodal';
  static const aiModelFallbackChainKey = 'ai_model_fallback_chain';

  /// Features deferred beyond the Phase 1 Customer-First kitchen loop.
  static const Set<AppFeature> deferredHorizonFeatures = {
    AppFeature.liveVideoCalling,
    AppFeature.liveAudioCalling,
    AppFeature.bitesVideoFeed,
    AppFeature.bitesUpload,
    AppFeature.marketRadarTrends,
    AppFeature.basketOptimization,
    AppFeature.storePriceComparison,
    AppFeature.ads,
    AppFeature.instacartIdp,
  };

  /// Default local Remote Config flag state before server activation.
  static bool defaultFeatureEnabled(AppFeature feature) {
    return !deferredHorizonFeatures.contains(feature);
  }

  Future<void> initialize() async {
    try {
      final defaults = <String, dynamic>{
        _recipeParserId: 'recipe-parser',
        _recipeTranslatorId: 'recipe-translator',
        _recipeAdapterId: 'recipe-adapter',
        _receiptParserId: 'receipt-parser',
        _recipePriceEstimatorId: 'recipe-price-estimator',
        aiModelFastKey: 'gemini-flash-lite-latest',
        aiModelBalancedKey: 'gemini-flash-latest',
        aiModelMultimodalKey: 'gemini-flash-latest',
        aiModelFallbackChainKey: 'gemini-3.5-flash-lite,gemini-3.8-flash',
      };

      // Register feature flag defaults aligned with Phase 1 Customer-First rollout.
      // Future-horizon features stay off by default until remotely enabled.
      for (final feature in AppFeature.values) {
        defaults[feature.remoteConfigKey] = defaultFeatureEnabled(feature);
      }

      await _remoteConfig.setDefaults(defaults);

      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 5)
              : const Duration(hours: 12),
        ),
      );

      // Do not block bootstrap / runApp with network fetch; activate in background
      unawaited(_fetchAndActivateAndNotify());
      _subscribeToRealtimeUpdates();
    } catch (e) {
      if (kDebugMode) {
        print('RemoteConfigService: Initialization failed: $e');
      }
    }
  }

  Future<void> _fetchAndActivateAndNotify() async {
    try {
      await _remoteConfig.fetchAndActivate();
      _notifyRevisionChanged();
    } catch (e) {
      if (kDebugMode) {
        print('RemoteConfigService: fetchAndActivate failed: $e');
      }
    }
  }

  void _subscribeToRealtimeUpdates() {
    if (kIsWeb) return;
    try {
      _configUpdateSubscription?.cancel();
      _configUpdateSubscription = _remoteConfig.onConfigUpdated.listen(
        (_) async {
          try {
            await _remoteConfig.activate();
            _notifyRevisionChanged();
          } catch (_) {}
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  /// Checks whether a feature is globally active via Firebase Remote Config.
  /// If set to false remotely, this serves as an immediate budget / operational kill-switch.
  bool isFeatureGloballyEnabled(AppFeature feature) {
    if (_localDebugOverrides.containsKey(feature)) {
      return _localDebugOverrides[feature]!;
    }
    try {
      return _remoteConfig.getBool(feature.remoteConfigKey);
    } catch (_) {
      return defaultFeatureEnabled(feature);
    }
  }

  /// Allows developers / testing to override a feature flag in memory.
  @visibleForTesting
  void setFeatureOverride(AppFeature feature, bool enabled) {
    _localDebugOverrides[feature] = enabled;
    _notifyRevisionChanged();
  }

  /// Allows developers / testing to override a string parameter in memory.
  @visibleForTesting
  void setStringOverride(String key, String value) {
    _localStringOverrides[key] = value;
    _notifyRevisionChanged();
  }

  /// Clears in-memory testing overrides.
  @visibleForTesting
  void clearFeatureOverrides() {
    _localDebugOverrides.clear();
    _localStringOverrides.clear();
    _notifyRevisionChanged();
  }

  String _readString(String key, String fallback) {
    if (_localStringOverrides.containsKey(key)) {
      final overridden = _localStringOverrides[key]!.trim();
      if (overridden.isNotEmpty) return overridden;
    }
    try {
      final v = _remoteConfig.getString(key).trim();
      return v.isNotEmpty ? v : fallback;
    } catch (_) {
      return fallback;
    }
  }

  String get aiModelFast =>
      _readString(aiModelFastKey, 'gemini-flash-lite-latest');

  String get aiModelBalanced =>
      _readString(aiModelBalancedKey, 'gemini-flash-latest');

  String get aiModelMultimodal =>
      _readString(aiModelMultimodalKey, 'gemini-flash-latest');

  String get aiModelFallbackChain => _readString(
    aiModelFallbackChainKey,
    'gemini-3.5-flash-lite,gemini-3.8-flash',
  );

  String get recipeParserTemplateId {
    final v = _remoteConfig.getString(_recipeParserId);
    return v.isNotEmpty ? v : 'recipe-parser';
  }

  String get recipeTranslatorTemplateId {
    final v = _remoteConfig.getString(_recipeTranslatorId);
    return v.isNotEmpty ? v : 'recipe-translator';
  }

  String get recipeAdapterTemplateId {
    final v = _remoteConfig.getString(_recipeAdapterId);
    return v.isNotEmpty ? v : 'recipe-adapter';
  }

  String get receiptParserTemplateId {
    final v = _remoteConfig.getString(_receiptParserId);
    return v.isNotEmpty ? v : 'receipt-parser';
  }

  String get recipePriceEstimatorTemplateId {
    final v = _remoteConfig.getString(_recipePriceEstimatorId);
    return v.isNotEmpty ? v : 'recipe-price-estimator';
  }
}
