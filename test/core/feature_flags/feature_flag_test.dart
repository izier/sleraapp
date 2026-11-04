import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/feature_entitlement_policy.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/services/remote_config_service.dart';

// Lightweight fake for FirebaseRemoteConfig without external mockito dependency
class FakeFirebaseRemoteConfig implements FirebaseRemoteConfig {
  final Map<String, bool> _bools = {};

  void setBool(String key, bool value) {
    _bools[key] = value;
  }

  @override
  bool getBool(String key) {
    return _bools[key] ?? true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('FeatureEntitlementPolicy Tests', () {
    test('Pro-only tier capabilities are correctly locked and unlocked', () {
      const proFeatures = [
        AppFeature.liveVideoCalling,
        AppFeature.aiRecipeParserVideo,
        AppFeature.basketOptimization,
        AppFeature.multiKitchenHousehold,
        AppFeature.bitesUpload,
      ];

      for (final feature in proFeatures) {
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.free),
          isFalse,
          reason: '${feature.name} must be locked for Free tier',
        );
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.plus),
          isFalse,
          reason: '${feature.name} must be locked for Plus tier',
        );
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.pro),
          isTrue,
          reason: '${feature.name} must be unlocked for Pro tier',
        );
        expect(
          FeatureEntitlementPolicy.minimumTierFor(feature),
          SubscriptionTier.pro,
        );
      }
    });

    test('Plus-tier capabilities are unlocked for Plus and Pro, locked for Free', () {
      const plusFeatures = [
        AppFeature.aiRecipeParserWeb,
        AppFeature.aiReceiptOcr,
        AppFeature.aiRecipeAdaptation,
        AppFeature.aiMealSuggestions,
        AppFeature.storePriceComparison,
        AppFeature.marketRadarTrends,
        AppFeature.offlineRecipeCache,
        AppFeature.liveAudioCalling,
        AppFeature.autoReplenish,
      ];

      for (final feature in plusFeatures) {
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.free),
          isFalse,
          reason: '${feature.name} must be locked for Free tier',
        );
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.plus),
          isTrue,
          reason: '${feature.name} must be unlocked for Plus tier',
        );
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.pro),
          isTrue,
          reason: '${feature.name} must be unlocked for Pro tier',
        );
        expect(
          FeatureEntitlementPolicy.minimumTierFor(feature),
          SubscriptionTier.plus,
        );
      }
    });

    test('Common & low-cost features are accessible to Free tier', () {
      const freeFeatures = [
        AppFeature.aiRecipeTranslation,
        AppFeature.voiceNotes,
        AppFeature.barcodeScanner,
        AppFeature.bitesVideoFeed,
      ];

      for (final feature in freeFeatures) {
        expect(
          FeatureEntitlementPolicy.isTierEntitled(feature, SubscriptionTier.free),
          isTrue,
        );
        expect(
          FeatureEntitlementPolicy.minimumTierFor(feature),
          isNull,
          reason: 'Free features have no minimum paid tier requirement',
        );
      }
    });

    test('Ads are enabled for Free tier and disabled for Plus and Pro', () {
      expect(
        FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, SubscriptionTier.free),
        isTrue,
      );
      expect(
        FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, SubscriptionTier.plus),
        isFalse,
      );
      expect(
        FeatureEntitlementPolicy.isTierEntitled(AppFeature.ads, SubscriptionTier.pro),
        isFalse,
      );
    });

    test('getPerksForTier returns non-empty descriptions for all tiers', () {
      for (final tier in SubscriptionTier.values) {
        final perks = FeatureEntitlementPolicy.getPerksForTier(tier);
        expect(perks, isNotEmpty);
      }
    });
  });

  group('FeatureFlagService & Budget Kill-Switch Tests', () {
    late FakeFirebaseRemoteConfig mockRemoteConfig;
    late RemoteConfigService remoteConfigService;
    late ProviderContainer container;

    setUp(() {
      mockRemoteConfig = FakeFirebaseRemoteConfig();
      remoteConfigService = RemoteConfigService(mockRemoteConfig);

      container = ProviderContainer(
        overrides: [
          remoteConfigServiceProvider.overrideWithValue(remoteConfigService),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Global kill-switch in Remote Config overrides Pro subscription tier', () {
      final service = container.read(featureFlagServiceProvider);

      // Normally Pro user has access to liveVideoCalling
      expect(
        service.checkAccess(AppFeature.liveVideoCalling, userTier: SubscriptionTier.pro),
        FeatureAccessStatus.available,
      );

      // Kill-switch flipped remotely to save operational bandwidth/budget
      remoteConfigService.setFeatureOverride(AppFeature.liveVideoCalling, false);

      expect(
        service.checkAccess(AppFeature.liveVideoCalling, userTier: SubscriptionTier.pro),
        FeatureAccessStatus.globallyDisabled,
        reason: 'Remote Config kill-switch must override user tier when disabled',
      );
    });

    test('Differentiates between tierLocked and globallyDisabled', () {
      final service = container.read(featureFlagServiceProvider);

      // Web parser is enabled globally
      remoteConfigService.setFeatureOverride(AppFeature.aiRecipeParserWeb, true);

      // Free user -> tierLocked (shows paywall)
      expect(
        service.checkAccess(AppFeature.aiRecipeParserWeb, userTier: SubscriptionTier.free),
        FeatureAccessStatus.tierLocked,
      );

      // Plus user -> available
      expect(
        service.checkAccess(AppFeature.aiRecipeParserWeb, userTier: SubscriptionTier.plus),
        FeatureAccessStatus.available,
      );

      // If budget kill-switch turns it off globally -> globallyDisabled for all
      remoteConfigService.setFeatureOverride(AppFeature.aiRecipeParserWeb, false);

      expect(
        service.checkAccess(AppFeature.aiRecipeParserWeb, userTier: SubscriptionTier.free),
        FeatureAccessStatus.globallyDisabled,
      );
      expect(
        service.checkAccess(AppFeature.aiRecipeParserWeb, userTier: SubscriptionTier.plus),
        FeatureAccessStatus.globallyDisabled,
      );
      expect(
        service.checkAccess(AppFeature.aiRecipeParserWeb, userTier: SubscriptionTier.pro),
        FeatureAccessStatus.globallyDisabled,
      );
    });

    test('featureAccessStatusProvider reactively rebuilds when RemoteConfig updates', () async {
      // Free-tier default user can access bitesVideoFeed when enabled
      expect(
        container.read(isFeatureEnabledProvider(AppFeature.bitesVideoFeed)),
        isTrue,
      );

      // Flip remote config kill-switch
      remoteConfigService.setFeatureOverride(AppFeature.bitesVideoFeed, false);
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(featureAccessStatusProvider(AppFeature.bitesVideoFeed)),
        FeatureAccessStatus.globallyDisabled,
      );
      expect(
        container.read(isFeatureEnabledProvider(AppFeature.bitesVideoFeed)),
        isFalse,
      );
    });
  });
}
