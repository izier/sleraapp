import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'analytics_service.dart';

class KitchenMetricsTracker {
  KitchenMetricsTracker(this._analyticsService);

  final AnalyticsService _analyticsService;

  // --------------------
  // Metric 1: Import-to-Recipe Completion
  // --------------------
  Future<void> trackImportStarted({
    required String url,
    required String sourceType,
  }) async {
    await _analyticsService.logEvent('recipe_import_started', params: {
      'url': url,
      'sourceType': sourceType,
    });
  }

  Future<void> trackImportCompleted({
    required String url,
    required String recipeId,
    required Duration duration,
    int ingredientCount = 0,
    int stepCount = 0,
  }) async {
    await _analyticsService.logEvent('recipe_import_completed', params: {
      'url': url,
      'recipeId': recipeId,
      'durationMs': duration.inMilliseconds,
      'ingredientCount': ingredientCount,
      'stepCount': stepCount,
    });
  }

  Future<void> trackImportFailed({
    required String url,
    required String reason,
    String? errorCode,
  }) async {
    await _analyticsService.logEvent('recipe_import_failed', params: {
      'url': url,
      'reason': reason,
      'errorCode': errorCode ?? 'unknown',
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
}

final kitchenMetricsTrackerProvider = Provider<KitchenMetricsTracker>((ref) {
  final analytics = ref.watch(analyticsServiceProvider);
  return KitchenMetricsTracker(analytics);
});
