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
    // Core acquisition wedge: Free users can spend their 10 monthly credits across Web, Video, OCR & Pantry Chef.
    AppFeature.aiRecipeParserWeb: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Video recipe import (3 credits per import; gated cleanly by daily/monthly credit ledger)
    AppFeature.aiRecipeParserVideo: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
    },

    // Receipt OCR scanner (1 credit per cloud scan; deterministic Indonesian receipt OCR runs on-device)
    AppFeature.aiReceiptOcr: {
      SubscriptionTier.free,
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

    // Smart Pantry meal suggestions (1 credit per suggestion)
    AppFeature.aiMealSuggestions: {
      SubscriptionTier.free,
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

    // Voice item capture in pantry/shopping: Free, Plus, and Pro (on-device)
    AppFeature.voiceItemCapture: {
      SubscriptionTier.free,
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

    // Uploading video bites: Available to all signed-in creators when enabled
    // remotely (deferred behind feature_bites_upload kill-switch in Phase 1).
    AppFeature.bitesUpload: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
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
    // Multi-account household sharing: Plus (2 accounts, 1 kitchen) and Pro (6 accounts, 2 kitchens)
    AppFeature.multiKitchenHousehold: {
      SubscriptionTier.plus,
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

    // Multi-item Instacart IDP cart handoff (US/CA): Available to all tiers
    AppFeature.instacartIdp: {
      SubscriptionTier.free,
      SubscriptionTier.plus,
      SubscriptionTier.pro,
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
          'Basic pantry, voice item capture & shopping list management',
          'Free deterministic Schema.org recipe & Paprika backup imports (0 Sparks)',
          'Step-by-step guided cooking mode with timers & 1-tap JSON/MD export',
          '15 monthly Slera Sparks (5 / day guardrail for AI text, web & OCR)',
          'Ad-supported experience',
        ],
      SubscriptionTier.plus => [
          '100% Ad-Free uninterrupted experience',
          'Generous / Unlimited Everyday AI (120 shared Sparks / mo, 25 / day)',
          'Couple Kitchen sharing (2 accounts, 1 shared kitchen)',
          'Unlimited offline recipe caching & smart pantry restock',
          'Free Schema.org web imports & 1-tap backup export',
        ],
      SubscriptionTier.pro => [
          'Everything in Slera Plus',
          'Generous / Unlimited Everyday AI (300 shared Sparks / mo, 50 / day)',
          'Multi-user Household Kitchen sharing (up to 6 accounts, 2 kitchens)',
          'Priority support & full cooking history',
          'Early access to upcoming kitchen planning capabilities',
        ],
    };
  }
}
