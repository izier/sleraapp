import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/services/billing/in_app_billing_service.dart';

class _FakeRevenueCatGateway implements RevenueCatGateway {
  bool configured = false;
  String? configuredApiKey;
  String? loggedInUserId;
  int logInCalls = 0;
  int logOutCalls = 0;
  List<StoreOfferProduct> mockProducts = const [];
  BillingPurchaseUpdate? nextPurchaseResult;
  BillingPurchaseUpdate? nextRestoreResult;
  final List<void Function()> _listeners = [];

  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {
    configured = true;
    configuredApiKey = apiKey;
    loggedInUserId = appUserId;
  }

  @override
  Future<void> logIn(String appUserId) async {
    logInCalls++;
    loggedInUserId = appUserId;
  }

  @override
  Future<void> logOut() async {
    logOutCalls++;
    loggedInUserId = null;
  }

  @override
  Future<List<StoreOfferProduct>> fetchOfferingsAndProducts(
    Set<String> subscriptionSkus,
    Set<String> packSkus,
  ) async {
    return mockProducts;
  }

  @override
  Future<BillingPurchaseUpdate> purchaseProduct(
    StoreOfferProduct product,
  ) async {
    return nextPurchaseResult ??
        BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.purchased,
          productId: product.id,
          tier: product.tier,
          creditsGranted: product.creditGrant,
        );
  }

  @override
  Future<BillingPurchaseUpdate> restorePurchases() async {
    return nextRestoreResult ??
        const BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.restored,
          tier: SubscriptionTier.plus,
        );
  }

  @override
  void addCustomerInfoListener(void Function() onUpdated) {
    _listeners.add(onUpdated);
  }

  @override
  void dispose() {
    _listeners.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('InAppBillingService RevenueCat Tests', () {
    test('configures RevenueCat once and syncs auth login/logout cleanly', () async {
      final gateway = _FakeRevenueCatGateway()
        ..mockProducts = const [
          StoreOfferProduct(
            id: 'slera_plus_monthly',
            title: 'Slera Plus Monthly',
            description: 'Monthly',
            priceString: '\$4.99',
            priceAmount: 4.99,
            currencyCode: 'USD',
            tier: SubscriptionTier.plus,
          ),
          StoreOfferProduct(
            id: 'slera_credits_25',
            title: '25 AI Credits',
            description: 'Rollover credits',
            priceString: '\$1.99',
            priceAmount: 1.99,
            currencyCode: 'USD',
            isConsumable: true,
            creditGrant: 25,
          ),
        ];

      final container = ProviderContainer(
        overrides: [
          inAppBillingServiceProvider.overrideWith(
            (ref) => InAppBillingService(
              ref,
              gateway: gateway,
              androidApiKey: 'goog_test_key',
              platformOverride: TargetPlatform.android,
              isWebOverride: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final billing = container.read(inAppBillingServiceProvider);
      await billing.syncAuthUser('uid_1');
      expect(gateway.configured, isTrue);
      expect(gateway.configuredApiKey, 'goog_test_key');
      expect(gateway.loggedInUserId, 'uid_1');
      expect(billing.isAvailable, isTrue);
      expect(billing.products.length, 2);
      expect(billing.offeringsState.creditPackProducts.single.creditGrant, 25);

      // Re-syncing same UID is a no-op
      await billing.syncAuthUser('uid_1');
      expect(gateway.logInCalls, 0);

      // Switching user logs in new UID
      await billing.syncAuthUser('uid_2');
      expect(gateway.logInCalls, 1);
      expect(gateway.loggedInUserId, 'uid_2');

      // Signing out triggers logOut
      await billing.syncAuthUser(null);
      expect(gateway.logOutCalls, 1);
      expect(gateway.loggedInUserId, isNull);
    });

    test('emits purchase updates for subscriptions, credit packs, and restores', () async {
      final gateway = _FakeRevenueCatGateway()
        ..mockProducts = const [
          StoreOfferProduct(
            id: 'slera_pro_monthly',
            title: 'Slera Pro Monthly',
            description: 'Monthly',
            priceString: '\$7.99',
            priceAmount: 7.99,
            currencyCode: 'USD',
            tier: SubscriptionTier.pro,
          ),
          StoreOfferProduct(
            id: 'slera_credits_75',
            title: '75 AI Credits',
            description: 'Rollover credits',
            priceString: '\$4.99',
            priceAmount: 4.99,
            currencyCode: 'USD',
            isConsumable: true,
            creditGrant: 75,
          ),
        ];

      final container = ProviderContainer(
        overrides: [
          inAppBillingServiceProvider.overrideWith(
            (ref) => InAppBillingService(
              ref,
              gateway: gateway,
              iosApiKey: 'appl_test_key',
              platformOverride: TargetPlatform.iOS,
              isWebOverride: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final billing = container.read(inAppBillingServiceProvider);
      await billing.syncAuthUser('uid_pro');

      final events = <BillingPurchaseUpdate>[];
      final sub = billing.purchaseStatusStream.listen(events.add);
      addTearDown(sub.cancel);

      final subProduct = billing.getProductBySku('slera_pro_monthly')!;
      final okSub = await billing.buyProduct(subProduct);
      expect(okSub, isTrue);

      final packProduct = billing.getProductBySku('slera_credits_75')!;
      final okPack = await billing.buyProduct(packProduct);
      expect(okPack, isTrue);

      await billing.restorePurchases();
      await Future<void>.delayed(Duration.zero);

      expect(events.length, 3);
      expect(events[0].outcome, BillingPurchaseOutcome.purchased);
      expect(events[0].tier, SubscriptionTier.pro);
      expect(events[1].outcome, BillingPurchaseOutcome.purchased);
      expect(events[1].creditsGranted, 75);
      expect(events[2].outcome, BillingPurchaseOutcome.restored);
      expect(events[2].tier, SubscriptionTier.plus);
    });

    test('returns unavailable when API key is missing', () async {
      final gateway = _FakeRevenueCatGateway();
      final container = ProviderContainer(
        overrides: [
          inAppBillingServiceProvider.overrideWith(
            (ref) => InAppBillingService(
              ref,
              gateway: gateway,
              androidApiKey: '',
              platformOverride: TargetPlatform.android,
              isWebOverride: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final billing = container.read(inAppBillingServiceProvider);
      await billing.syncAuthUser('uid_1');
      expect(gateway.configured, isFalse);
      expect(billing.isAvailable, isFalse);
    });
  });
}
