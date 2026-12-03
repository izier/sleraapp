import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'analytics_service.dart';

class KitchenMetricsTracker {
  KitchenMetricsTracker(this._analyticsService);

  final AnalyticsService _analyticsService;

  // --------------------
  // Metric 1: Import-to-Recipe Completion
  // --------------------
  Future<void> trackImportStarted({
    String? url,
    required String sourceType,
    String? attemptId,
    bool? isGuest,
  }) async {
    await _analyticsService.logEvent('recipe_import_started', params: {
      'sourceType': sourceType,
      if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
      'isGuest': ?isGuest,
    });
  }

  Future<void> trackImportCompleted({
    String? url,
    required String recipeId,
    required Duration duration,
    int ingredientCount = 0,
    int stepCount = 0,
    String? attemptId,
    String? sourceType,
    bool? isGuest,
  }) async {
    if (recipeId.trim().isEmpty || recipeId == 'scraped_recipe') return;
    await _analyticsService.logEvent('recipe_import_completed', params: {
      'recipeId': recipeId,
      'durationMs': duration.inMilliseconds.clamp(0, 86400000),
      'ingredientCount': ingredientCount,
      'stepCount': stepCount,
      if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
      if (sourceType != null && sourceType.isNotEmpty) 'sourceType': sourceType,
      'isGuest': ?isGuest,
    });
  }

  Future<void> trackImportFailed({
    String? url,
    String? reason,
    String? errorCode,
    String? attemptId,
    String? sourceType,
    bool? isGuest,
  }) async {
    await _analyticsService.logEvent('recipe_import_failed', params: {
      'errorCode': errorCode ?? 'unknown',
      if (attemptId != null && attemptId.isNotEmpty) 'attemptId': attemptId,
      if (sourceType != null && sourceType.isNotEmpty) 'sourceType': sourceType,
      'isGuest': ?isGuest,
    });
  }

  // --------------------
  // Metric 2: Recipe-to-Shopping Conversion
  // --------------------
  Future<void> trackRecipeAddedToShopping({
    required String recipeId,
    required double pantryMatchPercent,
    required int missingIngredientsCount,
  }) async {
    await _analyticsService.logEvent('recipe_added_to_shopping', params: {
      'recipeId': recipeId,
      'pantryMatchPercent': pantryMatchPercent,
      'missingIngredientsCount': missingIngredientsCount,
    });
  }

  // --------------------
  // Metric 3 & 4: Shopping-to-Cooked & Weekly Meals Completed
  // --------------------
  Future<void> trackMealCookedCompleted({
    required String recipeId,
    String? householdId,
    required int servings,
    required Duration duration,
    bool convertedFromShopping = false,
  }) async {
    await _analyticsService.logEvent('meal_cooked_completed', params: {
      'recipeId': recipeId,
      'householdId': householdId ?? 'private',
      'servings': servings,
      'durationMinutes': duration.inMinutes,
      'convertedFromShopping': convertedFromShopping,
    });
  }

  // --------------------
  // Metric 5: Pantry-Match Accuracy Feedback
  // --------------------
  Future<void> trackPantryMatchFeedback({
    required String recipeId,
    required double calculatedMatchPercent,
    required bool userAgreed,
    String? feedbackNote,
  }) async {
    await _analyticsService.logEvent('pantry_match_feedback_submitted', params: {
      'recipeId': recipeId,
      'calculatedMatchPercent': calculatedMatchPercent,
      'userAgreed': userAgreed,
      'feedbackNote': feedbackNote ?? '',
    });
  }

  // --------------------
  // Metric 6–10: Pre-Beta Monetization & Fallback Funnel
  // --------------------
  Future<void> trackPaywallViewed({
    required String source,
    required String currentTier,
    String? region,
  }) async {
    await _analyticsService.logEvent('paywall_viewed', params: {
      'source': source,
      'currentTier': currentTier,
      if (region != null && region.isNotEmpty) 'region': region,
    });
  }

  Future<void> trackPaywallCtaTapped({
    required String source,
    required String productId,
    required String billingCycle,
    required bool isCreditPack,
  }) async {
    await _analyticsService.logEvent('paywall_cta_tapped', params: {
      'source': source,
      'productId': productId,
      'billingCycle': billingCycle,
      'isCreditPack': isCreditPack,
    });
  }

  Future<void> trackPurchaseCompleted({
    required String productId,
    required bool isSubscription,
    int creditsGranted = 0,
  }) async {
    await _analyticsService.logEvent('purchase_completed', params: {
      'productId': productId,
      'isSubscription': isSubscription,
      'creditsGranted': creditsGranted,
    });
  }

  Future<void> trackImportFallbackShown({
    required String platform,
    required String reason,
  }) async {
    await _analyticsService.logEvent('import_fallback_shown', params: {
      'platform': platform,
      'reason': reason,
    });
  }

  Future<void> trackRewardedAdCompleted({
    required String placement,
    required int sparksGranted,
  }) async {
    await _analyticsService.logEvent('rewarded_ad_completed', params: {
      'placement': placement,
      'sparksGranted': sparksGranted,
    });
  }
}

final kitchenMetricsTrackerProvider = Provider<KitchenMetricsTracker>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return KitchenMetricsTracker(analytics);
});
