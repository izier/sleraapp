import 'package:flutter/foundation.dart';
import 'package:slera/core/utils/logger.dart';
import 'package:slera/services/remote_config_service.dart';

/// Task tiers used to route Gemini requests to an appropriate model tier.
enum AiModelTask {
  /// Lightweight, low-latency tasks such as quick Q&A, taste rescue, or fallback translation.
  fast,

  /// Balanced reasoning and structured extraction such as text recipe parsing,
  /// receipt scanning, and pantry chef suggestions.
  balanced,

  /// Multimodal media understanding for video, audio, carousels, and YouTube URIs.
  multimodal,
}

/// Resolves ordered Gemini model candidates from Firebase Remote Config with
/// sticky session demotion when a model ID is deprecated or returns 404.
class AiModelRouter {
  AiModelRouter({
    RemoteConfigService? remoteConfig,
    Map<String, String> Function()? configOverridesProvider,
  })  : _remoteConfig = remoteConfig,
        _configOverridesProvider = configOverridesProvider,
        _lastObservedRevision = remoteConfig?.revision ?? -1;

  static const String defaultFastModel = 'gemini-flash-lite-latest';
  static const String defaultBalancedModel = 'gemini-flash-latest';
  static const String defaultMultimodalModel = 'gemini-flash-latest';
  static const String defaultFallbackChain =
      'gemini-3.5-flash-lite,gemini-3.8-flash';

  final RemoteConfigService? _remoteConfig;
  final Map<String, String> Function()? _configOverridesProvider;
  final Set<String> _demotedModels = <String>{};
  int _lastObservedRevision;

  /// Returns an ordered, deduplicated list of candidate model IDs for [task].
  List<String> resolveModels(AiModelTask task, {String? overrideModel}) {
    _syncRevision();

    final overrides = _configOverridesProvider?.call();
    final taskDefault = _defaultForTask(task);
    final configuredTaskModel = _readConfiguredTaskModel(task, overrides);
    final configuredChain = _readFallbackChain(overrides);

    final rawCandidates = <String>[
      if (overrideModel != null && overrideModel.trim().isNotEmpty)
        overrideModel.trim(),
      configuredTaskModel,
      taskDefault,
      ..._parseFallbackChain(configuredChain),
    ];

    final deduped = <String>[];
    final seen = <String>{};
    for (final candidate in rawCandidates) {
      final cleaned = candidate.trim();
      if (cleaned.isNotEmpty && seen.add(cleaned)) {
        deduped.add(cleaned);
      }
    }

    final healthy = <String>[];
    final demoted = <String>[];
    for (final candidate in deduped) {
      if (_demotedModels.contains(candidate)) {
        demoted.add(candidate);
      } else {
        healthy.add(candidate);
      }
    }
    return <String>[...healthy, ...demoted];
  }

  /// Marks [modelName] as unsupported for the current Remote Config revision so
  /// subsequent requests try healthy candidates first.
  void markModelUnsupported(String modelName) {
    final cleaned = modelName.trim();
    if (cleaned.isNotEmpty) {
      _demotedModels.add(cleaned);
    }
  }

  /// Clears sticky unsupported-model demotions.
  @visibleForTesting
  void resetSessionDemotions() {
    _demotedModels.clear();
  }

  @visibleForTesting
  Set<String> get demotedModelsForTesting => Set<String>.unmodifiable(_demotedModels);

  /// Executes [runner] across resolved candidates in priority order, automatically
  /// demoting models that fail with 404 / unsupported-model errors.
  Future<T> runWithFallback<T>(
    AiModelTask task,
    Future<T> Function(String modelName) runner, {
    String? overrideModel,
    bool fallbackOnAnyError = true,
  }) async {
    final candidates = resolveModels(task, overrideModel: overrideModel);
    Object? lastError;

    for (var i = 0; i < candidates.length; i++) {
      final modelName = candidates[i];
      try {
        return await runner(modelName);
      } catch (e) {
        lastError = e;
        if (isUnsupportedModelError(e)) {
          markModelUnsupported(modelName);
          Logger.warn(
            'AiModelRouter: Demoting unsupported model "$modelName" for ${task.name}: $e',
          );
          continue;
        }
        if (!fallbackOnAnyError) {
          rethrow;
        }
        Logger.warn(
          'AiModelRouter: Model "$modelName" failed (${i + 1}/${candidates.length}) for ${task.name}: $e',
        );
      }
    }

    if (lastError is Exception) throw lastError;
    if (lastError is Error) throw lastError;
    throw StateError('No Gemini candidate models succeeded for ${task.name}');
  }

  /// Returns whether [error] indicates the requested model name is missing,
  /// retired, or unsupported by the Vertex/Gemini API endpoint.
  static bool isUnsupportedModelError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('404') ||
        msg.contains('not found for api version') ||
        (msg.contains('models/') && msg.contains('not found')) ||
        msg.contains('no longer available') ||
        msg.contains('unsupported model') ||
        msg.contains('unknown model') ||
        msg.contains('model is not supported') ||
        (msg.contains('deprecated') && msg.contains('model'));
  }

  void _syncRevision() {
    final currentRevision = _remoteConfig?.revision ?? -1;
    if (currentRevision != _lastObservedRevision) {
      _lastObservedRevision = currentRevision;
      _demotedModels.clear();
    }
  }

  String _readConfiguredTaskModel(
    AiModelTask task,
    Map<String, String>? overrides,
  ) {
    final key = _remoteConfigKeyForTask(task);
    final overrideVal = overrides?[key]?.trim();
    if (overrideVal != null && overrideVal.isNotEmpty) {
      return overrideVal;
    }

    final rc = _remoteConfig;
    if (rc != null) {
      final value = switch (task) {
        AiModelTask.fast => rc.aiModelFast,
        AiModelTask.balanced => rc.aiModelBalanced,
        AiModelTask.multimodal => rc.aiModelMultimodal,
      };
      if (value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return _defaultForTask(task);
  }

  String _readFallbackChain(Map<String, String>? overrides) {
    final overrideVal = overrides?[RemoteConfigService.aiModelFallbackChainKey]
        ?.trim();
    if (overrideVal != null && overrideVal.isNotEmpty) {
      return overrideVal;
    }
    final rc = _remoteConfig;
    if (rc != null && rc.aiModelFallbackChain.trim().isNotEmpty) {
      return rc.aiModelFallbackChain.trim();
    }
    return defaultFallbackChain;
  }

  static String _defaultForTask(AiModelTask task) {
    return switch (task) {
      AiModelTask.fast => defaultFastModel,
      AiModelTask.balanced => defaultBalancedModel,
      AiModelTask.multimodal => defaultMultimodalModel,
    };
  }

  static String _remoteConfigKeyForTask(AiModelTask task) {
    return switch (task) {
      AiModelTask.fast => RemoteConfigService.aiModelFastKey,
      AiModelTask.balanced => RemoteConfigService.aiModelBalancedKey,
      AiModelTask.multimodal => RemoteConfigService.aiModelMultimodalKey,
    };
  }

  static List<String> _parseFallbackChain(String raw) {
    if (raw.trim().isEmpty) return const <String>[];
    return raw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
