import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';

void main() {
  group('AiCreditPolicy', () {
    test('matches the Free Plus Pro monthly credit model', () {
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.free).monthlyCredits,
        10,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.plus).monthlyCredits,
        180,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.pro).monthlyCredits,
        600,
      );
    });

    test('uses pooled accounts only for paid consumer tiers', () {
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.free).isPooled,
        isFalse,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.plus).isPooled,
        isTrue,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.pro).isPooled,
        isTrue,
      );
    });

    test('keeps AI action costs in one policy table', () {
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeTextImport), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeWebImport), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeVideoImport), 3);
      expect(AiCreditPolicy.costFor(AiCreditAction.receiptOcr), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeTranslation), 0);
    });

    test('uses UTC period and day ids to match backend ledgers', () {
      final localLateNight = DateTime.parse('2026-05-31T23:30:00-05:00');

      expect(AiCreditPolicy.periodId(localLateNight), '2026-06');
      expect(AiCreditPolicy.dayId(localLateNight), '2026-06-01');
    });

    test('resolves subscription tiers across field casings', () {
      expect(
        SubscriptionTier.fromUserMap({'subscriptionTier': 'pro'}),
        SubscriptionTier.pro,
      );
      expect(
        SubscriptionTier.fromUserMap({'subscriptiontier': 'pro'}),
        SubscriptionTier.pro,
      );
      expect(
        SubscriptionTier.fromUserMap({'tier': 'PLUS'}),
        SubscriptionTier.plus,
      );
      expect(
        SubscriptionTier.fromUserMap({'other': 'pro'}),
        SubscriptionTier.free,
      );
      expect(SubscriptionTier.fromUserMap(null), SubscriptionTier.free);
    });
  });
}
