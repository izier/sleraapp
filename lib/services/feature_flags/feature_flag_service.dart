import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/feature_flags/app_features.dart';
import '../../core/monetization/ai_credit_policy.dart';
import '../../core/monetization/feature_entitlement_policy.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../remote_config_service.dart';

/// The access status of a given feature for the current user and runtime environment.
enum FeatureAccessStatus {
  /// The feature is active and the user's tier is authorized to use it.
  available,

  /// The feature is globally active, but requires a higher subscription tier.
  tierLocked,

  /// The feature has been turned off remotely via Firebase Remote Config kill-switch
  /// (e.g., for budget preservation, API maintenance, or platform issues).
  globallyDisabled;

  bool get isAvailable => this == FeatureAccessStatus.available;
  bool get isTierLocked => this == FeatureAccessStatus.tierLocked;
  bool get isGloballyDisabled => this == FeatureAccessStatus.globallyDisabled;
}

/// Provider for the [FeatureFlagService] instance.
final featureFlagServiceProvider = Provider<FeatureFlagService>((ref) {
  return FeatureFlagService(ref);
});

/// Direct boolean check whether an [AppFeature] is fully available for the current user.
///
/// Usage:
/// ```dart
/// final canVideoCall = ref.watch(isFeatureEnabledProvider(AppFeature.liveVideoCalling));
/// if (canVideoCall) { ... }
/// ```
final isFeatureEnabledProvider =
    Provider.family<bool, AppFeature>((ref, feature) {
  final status = ref.watch(featureAccessStatusProvider(feature));
  return status.isAvailable;
});

/// Whether an [AppFeature] is enabled remotely (not killed via Remote Config).
///
/// Use this to hide UI entry points when a feature is globally disabled while
/// keeping `tierLocked` entry points visible so users can still see upgrade prompts.
final isFeatureGloballyEnabledProvider =
    Provider.family<bool, AppFeature>((ref, feature) {
  final status = ref.watch(featureAccessStatusProvider(feature));
  return !status.isGloballyDisabled;
});

/// Returns detailed access status for an [AppFeature] (available, tierLocked, globallyDisabled).
final featureAccessStatusProvider =
    Provider.family<FeatureAccessStatus, AppFeature>((ref, feature) {
  final service = ref.watch(featureFlagServiceProvider);
  try {
    final remoteConfig = ref.watch(remoteConfigServiceProvider);
    final sub = remoteConfig.onRevisionChanged.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(sub.cancel);
  } catch (_) {
    // Allow isolated widget tests without initialized Firebase to fall back safely.
  }

  SubscriptionTier tier = SubscriptionTier.free;
  try {
    final user = ref.watch(authStateProvider).value;
    if (user != null) {
      tier = user.subscriptionTier;
    }
  } catch (_) {
    tier = SubscriptionTier.free;
  }

  return service.checkAccess(feature, userTier: tier);
});

/// Evaluates runtime availability and subscription entitlement for features.
class FeatureFlagService {
  FeatureFlagService(this._ref);

  final Ref _ref;

  /// Checks whether [feature] is globally enabled via Remote Config.
  bool isGloballyEnabled(AppFeature feature) {
    try {
      final remoteConfig = _ref.read(remoteConfigServiceProvider);
      return remoteConfig.isFeatureGloballyEnabled(feature);
    } catch (_) {
      return !RemoteConfigService.deferredHorizonFeatures.contains(feature);
    }
  }

  /// Checks whether [userTier] is entitled to [feature].
  bool isEntitled(AppFeature feature, SubscriptionTier userTier) {
    return FeatureEntitlementPolicy.isTierEntitled(feature, userTier);
  }

  /// Evaluates full access status considering both remote kill-switches and user tier.
  FeatureAccessStatus checkAccess(
    AppFeature feature, {
    required SubscriptionTier userTier,
  }) {
    // 1. Check Remote Config kill-switch first (budget & operational priority)
    if (!isGloballyEnabled(feature)) {
      return FeatureAccessStatus.globallyDisabled;
    }

    // 2. Check Subscription Tier entitlement
    if (!isEntitled(feature, userTier)) {
      return FeatureAccessStatus.tierLocked;
    }

    return FeatureAccessStatus.available;
  }
}
