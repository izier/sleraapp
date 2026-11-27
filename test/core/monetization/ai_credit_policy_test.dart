import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_snapshot_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';

void main() {
  group('AiCreditPolicy', () {
    test('matches the Free Plus Pro monthly credit model', () {
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.free).monthlyCredits,
        15,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.free).dailyGuardrail,
        5,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.plus).monthlyCredits,
        120,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.plus).dailyGuardrail,
        25,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.pro).monthlyCredits,
        300,
      );
      expect(
        AiCreditPolicy.entitlementFor(SubscriptionTier.pro).dailyGuardrail,
        50,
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
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeVideoImport), 2);
      expect(AiCreditPolicy.costFor(AiCreditAction.receiptOcr), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.pantryMealSuggestion), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.cookingVoiceHelp), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.tasteRescueAi), 1);
      expect(AiCreditPolicy.costFor(AiCreditAction.recipeTranslation), 0);
    });

    test('resolves credit pack grants', () {
      expect(AiCreditPolicy.creditsForPackId('slera_credits_25'), 25);
      expect(AiCreditPolicy.creditsForPackId('slera_credits_75'), 75);
      expect(AiCreditPolicy.creditsForPackId('unknown'), 0);
    });

    test('enforces subscription expiration, revocation, and grace period', () {
      final now = DateTime.utc(2026, 11, 23, 12, 0);
      final activePlus = AppUser(
        id: 'u1',
        email: 'a@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionExpiresAtMillis:
            now.add(const Duration(days: 10)).millisecondsSinceEpoch,
      );
      expect(activePlus.effectiveSubscriptionTier(now: now), SubscriptionTier.plus);

      final expiredPro = AppUser(
        id: 'u2',
        email: 'b@slera.app',
        subscriptionTier: SubscriptionTier.pro,
        subscriptionStatus: SubscriptionStatus.active,
        subscriptionExpiresAtMillis:
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch,
      );
      expect(expiredPro.effectiveSubscriptionTier(now: now), SubscriptionTier.free);

      final gracePlus = AppUser(
        id: 'u3',
        email: 'c@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.gracePeriod,
        subscriptionExpiresAtMillis:
            now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
      );
      expect(gracePlus.effectiveSubscriptionTier(now: now), SubscriptionTier.plus);

      final expiredGrace = gracePlus.copyWith(
        subscriptionExpiresAtMillis:
            now.subtract(const Duration(days: 4)).millisecondsSinceEpoch,
      );
      expect(expiredGrace.effectiveSubscriptionTier(now: now), SubscriptionTier.free);

      final revoked = activePlus.copyWith(
        subscriptionStatus: SubscriptionStatus.revoked,
      );
      expect(revoked.effectiveSubscriptionTier(now: now), SubscriptionTier.free);

      final activeTrial = AppUser(
        id: 'u4',
        email: 'trial@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.trialing,
        subscriptionProvider: 'reverse_trial',
        subscriptionExpiresAtMillis:
            now.add(const Duration(days: 14)).millisecondsSinceEpoch,
      );
      expect(
        activeTrial.effectiveSubscriptionTier(now: now),
        SubscriptionTier.plus,
      );
      expect(activeTrial.trialDaysRemaining(now: now), 14);

      final exactlyExpiredTrial = activeTrial.copyWith(
        subscriptionExpiresAtMillis: now.millisecondsSinceEpoch,
      );
      expect(
        exactlyExpiredTrial.effectiveSubscriptionTier(now: now),
        SubscriptionTier.free,
      );
      expect(exactlyExpiredTrial.trialDaysRemaining(now: now), 0);

      final oneMinutePastTrial = activeTrial.copyWith(
        subscriptionExpiresAtMillis:
            now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch,
      );
      expect(
        oneMinutePastTrial.effectiveSubscriptionTier(now: now),
        SubscriptionTier.free,
      );
      expect(SubscriptionStatus.trialing.isInGrace, isFalse);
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

    test('resolves solo Plus/Pro user with synthetic private_ householdId to user_<uid> instead of household_private_<uid>', () {
      const soloPlus = AppUser(
        id: 'uid_solo',
        email: 'solo@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.trialing,
        currentHouseholdId: 'private_uid_solo',
      );
      const sharedPlus = AppUser(
        id: 'uid_shared',
        email: 'shared@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.active,
        currentHouseholdId: 'hh_real_123',
      );

      expect(AiCreditSnapshot.accountIdForUser(soloPlus), 'user_uid_solo');
      expect(
        AiCreditSnapshot.accountIdForUser(sharedPlus),
        'household_hh_real_123',
      );
    });
  });
}
