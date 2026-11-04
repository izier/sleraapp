import '../feature_flags/app_features.dart';
import 'ai_credit_policy.dart';

/// Centralized configuration matrix that defines which features are accessible
/// by which [SubscriptionTier].
///
/// Modifying feature accessibility across Free, Plus, and Pro tiers is done here
/// in one single place.
abstract final class FeatureEntitlementPolicy {
  /// Defines the allowed subscription tiers for each [AppFeature].
  ///
  /// - If a tier is in the set, users on that tier can access the feature.
  /// - If empty, the feature is accessible to all tiers (including Free).
  static const Map<AppFeature, Set<SubscriptionTier>> _matrix = {
    // --- AI & Intelligent Automation ---
    // Web URL import: Plus and Pro
    AppFeature.aiRecipeParserWeb: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Video recipe import (high compute): Pro only
    AppFeature.aiRecipeParserVideo: {
      SubscriptionTier.pro,
    },

    // Receipt OCR scanner: Plus and Pro
    AppFeature.aiReceiptOcr: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Recipe dietary adaptation: Plus and Pro
    AppFeature.aiRecipeAdaptation: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Recipe translation: Available to all tiers
    AppFeature.aiRecipeTranslation: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Smart Pantry meal suggestions: Plus and Pro
    AppFeature.aiMealSuggestions: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // --- Live Communication & Media ---
    // Group & 1-on-1 video calls: Pro only (due to signaling & bandwidth costs)
    AppFeature.liveVideoCalling: {
      SubscriptionTier.pro,
    },

    // Hands-free audio calls: Plus and Pro
    AppFeature.liveAudioCalling: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Voice notes in chat: Free, Plus, and Pro
    AppFeature.voiceNotes: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Voice item capture in pantry/shopping: Plus and Pro
    AppFeature.voiceItemCapture: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // --- Social & Media Streaming ---
    // Watching video bites: Free, Plus, and Pro
    AppFeature.bitesVideoFeed: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Uploading video bites: Pro only (moderation & storage costs)
    AppFeature.bitesUpload: {
      SubscriptionTier.pro,
    },

    // --- Market Price Intelligence ---
    // Commodity radar & 9 Bahan Pokok trends: Plus and Pro
    AppFeature.marketRadarTrends: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Multi-store basket optimization: Pro only
    AppFeature.basketOptimization: {
      SubscriptionTier.pro,
    },

    // Traditional vs Supermarket price spread: Plus and Pro
    AppFeature.storePriceComparison: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // --- Household & Offline Storage ---
    // Multi-account household sharing: Pro only (up to 6 family members)
    AppFeature.multiKitchenHousehold: {
      SubscriptionTier.pro,
    },

    // Unlimited offline recipe caching: Plus and Pro (Free has local 5-recipe limit)
    AppFeature.offlineRecipeCache: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Barcode scanner with Open Food Facts: All tiers
    AppFeature.barcodeScanner: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Auto-replenish pantry evaluator: Plus and Pro
    AppFeature.autoReplenish: {
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // In-app ads: Free tier only (Plus and Pro are 100% ad-free)
    AppFeature.ads: {
      SubscriptionTier.free,
    },
  };

  /// Returns true if [tier] is entitled to use [feature].
  static bool isTierEntitled(AppFeature feature, SubscriptionTier tier) {
    final allowedTiers = _matrix[feature];
    if (allowedTiers == null || allowedTiers.isEmpty) {
      // If unmapped, default to all tiers
      return true;
    }
    return allowedTiers.contains(tier);
  }

  /// Returns the lowest tier that unlocks [feature].
  /// Returns null if available to Free tier.
  static SubscriptionTier? minimumTierFor(AppFeature feature) {
    final allowedTiers = _matrix[feature];
    if (allowedTiers == null || allowedTiers.contains(SubscriptionTier.free)) {
      return null;
    }
    if (allowedTiers.contains(SubscriptionTier.plus)) {
      return SubscriptionTier.plus;
    }
    if (allowedTiers.contains(SubscriptionTier.pro)) {
      return SubscriptionTier.pro;
    }
    return null;
  }

  /// Returns all features entitled for a given [tier].
  static Set<AppFeature> featuresForTier(SubscriptionTier tier) {
    final result = <AppFeature>{};
    for (final feature in AppFeature.values) {
      if (isTierEntitled(feature, tier)) {
        result.add(feature);
      }
    }
    return result;
  }

  /// Returns user-facing perk bullets for paywall display.
  static List<String> getPerksForTier(SubscriptionTier tier) {
    return switch (tier) {
      SubscriptionTier.free => [
          'Basic pantry and shopping list management',
          'Standard public recipe discovery',
          'Step-by-step guided cooking mode with timers',
          '10 monthly AI credits (basic text import)',
          'Ad-supported experience',
        ],
      SubscriptionTier.plus => [
          '100% Ad-Free uninterrupted experience',
          '180 monthly AI credits (web recipe scraper & receipt OCR)',
          'Unlimited offline recipe caching',
          'Store price spread comparison (Pasar vs Supermarket)',
          'Automated pantry restock evaluator',
          'Up to 2 connected devices',
        ],
      SubscriptionTier.pro => [
          'Everything in Slera Plus',
          '600 monthly AI credits (video import from TikTok/Reels)',
          'Multi-user Household Kitchen sharing (up to 6 family members)',
          'Live group video cooking calls',
          'Multi-store Smart Basket route optimization',
          'Full Market Radar & 9 Bahan Pokok commodity trends',
          'Creator status: Upload and publish video Bites',
        ],
    };
  }
}
