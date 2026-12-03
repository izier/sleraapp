import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/analytics/analytics_service.dart';
import 'package:slera/services/analytics/kitchen_metrics_tracker.dart';

class MockAnalyticsService implements AnalyticsService {
  final List<Map<String, dynamic>> loggedEvents = [];

  @override
  Future<void> logEvent(String name, {Map<String, dynamic>? params}) async {
    loggedEvents.add({
      'name': name,
      'params': params ?? <String, dynamic>{},
    });
  }
}

void main() {
  group('KitchenMetricsTracker Unit Tests', () {
    late MockAnalyticsService mockAnalytics;
    late KitchenMetricsTracker tracker;

    setUp(() {
      mockAnalytics = MockAnalyticsService();
      tracker = KitchenMetricsTracker(mockAnalytics);
    });

    test('Metric 1: trackImportStarted logs recipe_import_started', () async {
      await tracker.trackImportStarted(
        url: 'https://youtube.com/watch?v=12345',
        sourceType: 'youtube',
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('recipe_import_started'));
      expect(mockAnalytics.loggedEvents.first['params']['sourceType'], equals('youtube'));
      expect(mockAnalytics.loggedEvents.first['params'].containsKey('url'), isFalse);
    });

    test('Metric 1: trackImportCompleted logs recipe_import_completed', () async {
      await tracker.trackImportCompleted(
        url: 'https://youtube.com/watch?v=12345',
        recipeId: 'rec_999',
        duration: const Duration(seconds: 4),
        ingredientCount: 8,
        stepCount: 5,
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('recipe_import_completed'));
      expect(mockAnalytics.loggedEvents.first['params']['durationMs'], equals(4000));
    });

    test('Metric 1: trackImportFailed logs recipe_import_failed', () async {
      await tracker.trackImportFailed(
        url: 'https://invalid.com/video',
        reason: 'insufficient-evidence',
        errorCode: 'NEEDS_MORE_CONTENT',
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('recipe_import_failed'));
      expect(mockAnalytics.loggedEvents.first['params']['errorCode'], equals('NEEDS_MORE_CONTENT'));
    });

    test('Metric 2: trackRecipeAddedToShopping logs recipe_added_to_shopping', () async {
      await tracker.trackRecipeAddedToShopping(
        recipeId: 'rec_100',
        pantryMatchPercent: 75.0,
        missingIngredientsCount: 2,
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('recipe_added_to_shopping'));
      expect(mockAnalytics.loggedEvents.first['params']['pantryMatchPercent'], equals(75.0));
    });

    test('Metric 3 & 4: trackMealCookedCompleted logs meal_cooked_completed', () async {
      await tracker.trackMealCookedCompleted(
        recipeId: 'rec_100',
        householdId: 'hh_456',
        servings: 4,
        duration: const Duration(minutes: 25),
        convertedFromShopping: true,
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('meal_cooked_completed'));
      expect(mockAnalytics.loggedEvents.first['params']['durationMinutes'], equals(25));
      expect(mockAnalytics.loggedEvents.first['params']['householdId'], equals('hh_456'));
    });

    test('Metric 5: trackPantryMatchFeedback logs pantry_match_feedback_submitted', () async {
      await tracker.trackPantryMatchFeedback(
        recipeId: 'rec_100',
        calculatedMatchPercent: 80.0,
        userAgreed: true,
      );

      expect(mockAnalytics.loggedEvents.length, equals(1));
      expect(mockAnalytics.loggedEvents.first['name'], equals('pantry_match_feedback_submitted'));
      expect(mockAnalytics.loggedEvents.first['params']['userAgreed'], equals(true));
    });

    test('Metrics 6-10: tracks pre-beta funnel & monetization events', () async {
      await tracker.trackPaywallViewed(
        source: 'paywall_sheet',
        currentTier: 'free',
        region: 'US',
      );
      await tracker.trackPaywallCtaTapped(
        source: 'paywall_sheet',
        productId: 'slera_plus',
        billingCycle: 'monthly',
        isCreditPack: false,
      );
      await tracker.trackPurchaseCompleted(
        productId: 'slera_credits_25',
        isSubscription: false,
        creditsGranted: 25,
      );
      await tracker.trackImportFallbackShown(
        platform: 'tiktok',
        reason: 'needs_more_content',
      );
      await tracker.trackRewardedAdCompleted(
        placement: 'full_card',
        sparksGranted: 1,
      );

      expect(mockAnalytics.loggedEvents.map((e) => e['name']), equals([
        'paywall_viewed',
        'paywall_cta_tapped',
        'purchase_completed',
        'import_fallback_shown',
        'rewarded_ad_completed',
      ]));
      expect(mockAnalytics.loggedEvents.last['params']['sparksGranted'], equals(1));
    });
  });
}
