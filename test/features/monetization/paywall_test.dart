import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/l10n/app_localizations_en.dart';
import 'package:slera/l10n/app_localizations_id.dart';
import 'package:slera/services/billing/in_app_billing_service.dart';
import 'package:slera/services/monetization/regional_pricing_service.dart';
import 'package:slera/shared/widgets/modals/app_paywall_sheet.dart';

class _PaywallFakeGateway implements RevenueCatGateway {
  _PaywallFakeGateway(this.items);
  final List<StoreOfferProduct> items;

  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {}

  @override
  Future<void> logIn(String appUserId) async {}

  @override
  Future<void> logOut() async {}

  @override
  Future<List<StoreOfferProduct>> fetchOfferingsAndProducts(
    Set<String> subscriptionSkus,
    Set<String> packSkus,
  ) async => items;

  @override
  Future<BillingPurchaseUpdate> purchaseProduct(
    StoreOfferProduct product,
  ) async => BillingPurchaseUpdate(
    outcome: BillingPurchaseOutcome.purchased,
    productId: product.id,
    tier: product.tier,
    creditsGranted: product.creditGrant,
  );

  @override
  Future<BillingPurchaseUpdate> restorePurchases() async =>
      const BillingPurchaseUpdate(
        outcome: BillingPurchaseOutcome.restored,
        tier: SubscriptionTier.plus,
      );

  @override
  void addCustomerInfoListener(void Function() onUpdated) {}

  @override
  void dispose() {}
}

void main() {
  group('RegionalPricingService Tests', () {
    final service = RegionalPricingService();

    test('resolves Indonesian regional pricing and PPP discount', () {
      final config = service.getPricingForContext(
        _BuildContextStub(const Locale('id', 'ID')),
        userRegion: 'Indonesia',
      );

      expect(config.regionCode, equals('ID'));
      expect(config.pppDiscountPercentage, equals(60));
      expect(config.emphasizeOneTimePacks, isTrue);
      expect(config.showRewardedAdsOnPaywall, isTrue);
      expect(config.plusPlan.monthlyPriceFormatted, contains('Rp 29.000'));
      expect(config.proPlan.monthlyPriceFormatted, contains('Rp 59.000'));
    });

    test('resolves USA global pricing fallback', () {
      final config = service.getPricingForContext(
        _BuildContextStub(const Locale('en', 'US')),
        userRegion: 'USA',
      );

      expect(config.regionCode, equals('US'));
      expect(config.emphasizeOneTimePacks, isFalse);
      expect(config.showRewardedAdsOnPaywall, isFalse);
      expect(config.plusPlan.monthlyPriceFormatted, contains('\$4.99'));
      expect(config.proPlan.monthlyPriceFormatted, contains('\$9.99'));
    });
  });

  group('AppPaywallSheet Widget Tests', () {
    testWidgets('renders live store prices, dynamic Subscribe CTA when no trial, credit packs, and legal links', (tester) async {
      const mockUser = AppUser(
        id: 'user_free',
        email: 'user@slera.app',
        subscriptionTier: SubscriptionTier.free,
      );

      final gateway = _PaywallFakeGateway(const [
        StoreOfferProduct(
          id: 'slera_plus_monthly',
          title: 'Slera Plus Monthly',
          description: 'Monthly',
          priceString: '\$4.99',
          priceAmount: 4.99,
          currencyCode: 'USD',
          tier: SubscriptionTier.plus,
          hasFreeTrial: false,
        ),
        StoreOfferProduct(
          id: 'slera_plus_annual',
          title: 'Slera Plus Annual',
          description: 'Annual',
          priceString: '\$34.99',
          priceAmount: 34.99,
          currencyCode: 'USD',
          isAnnual: true,
          tier: SubscriptionTier.plus,
          hasFreeTrial: false,
        ),
        StoreOfferProduct(
          id: 'slera_pro_monthly',
          title: 'Slera Pro Monthly',
          description: 'Monthly',
          priceString: '\$7.99',
          priceAmount: 7.99,
          currencyCode: 'USD',
          tier: SubscriptionTier.pro,
          hasFreeTrial: false,
        ),
        StoreOfferProduct(
          id: 'slera_pro_annual',
          title: 'Slera Pro Annual',
          description: 'Annual',
          priceString: '\$59.99',
          priceAmount: 59.99,
          currencyCode: 'USD',
          isAnnual: true,
          tier: SubscriptionTier.pro,
          hasFreeTrial: false,
        ),
        StoreOfferProduct(
          id: 'slera_credits_25',
          title: '25 AI Credits',
          description: 'Pack',
          priceString: '\$1.99',
          priceAmount: 1.99,
          currencyCode: 'USD',
          isConsumable: true,
          creditGrant: 25,
        ),
        StoreOfferProduct(
          id: 'slera_credits_75',
          title: '75 AI Credits',
          description: 'Pack',
          priceString: '\$4.99',
          priceAmount: 4.99,
          currencyCode: 'USD',
          isConsumable: true,
          creditGrant: 75,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(mockUser)),
            inAppBillingServiceProvider.overrideWith((ref) {
              final service = InAppBillingService(
                ref,
                gateway: gateway,
                androidApiKey: 'goog_test_key',
                platformOverride: TargetPlatform.android,
                isWebOverride: false,
              );
              service.syncAuthUser('user_free');
              return service;
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('en')],
            home: Scaffold(
              body: AppPaywallSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Slera Plus'), findsOneWidget);
      expect(find.text('Slera Pro'), findsOneWidget);
      expect(find.text('Annual'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      // Dynamic annual savings badge computed from $34.99 vs ($4.99 * 12) = 42%
      expect(find.text('Save 42%'), findsOneWidget);
      // No fake free trial when introductoryPrice is absent
      expect(find.text('Subscribe Now'), findsOneWidget);
      expect(find.text('+25 Slera Sparks'), findsOneWidget);
      expect(find.text('+75 Slera Sparks'), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);

      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(find.text('\$4.99/mo'), findsOneWidget);
      expect(find.text('\$7.99/mo'), findsOneWidget);
    });

    testWidgets('shows Start 7-Day Free Trial CTA only when store product carries free trial', (tester) async {
      const mockUser = AppUser(
        id: 'user_free',
        email: 'user@slera.app',
        subscriptionTier: SubscriptionTier.free,
      );

      final gateway = _PaywallFakeGateway(const [
        StoreOfferProduct(
          id: 'slera_plus_annual',
          title: 'Slera Plus Annual',
          description: 'Annual',
          priceString: '\$34.99',
          priceAmount: 34.99,
          currencyCode: 'USD',
          isAnnual: true,
          tier: SubscriptionTier.plus,
          hasFreeTrial: true,
          freeTrialLabel: '7-Day',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(mockUser)),
            inAppBillingServiceProvider.overrideWith((ref) {
              final service = InAppBillingService(
                ref,
                gateway: gateway,
                androidApiKey: 'goog_test_key',
                platformOverride: TargetPlatform.android,
                isWebOverride: false,
              );
              service.syncAuthUser('user_free');
              return service;
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('en')],
            home: Scaffold(
              body: AppPaywallSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start 7-Day Free Trial'), findsOneWidget);
    });

    test('localizes billing failures, import credit hint, and household account limits', () {
      final en = AppLocalizationsEn();
      final id = AppLocalizationsId();

      expect(en.billingUnavailableError, isNotEmpty);
      expect(id.billingUnavailableError, isNotEmpty);
      expect(en.subscriptionVerifyFailed, isNotEmpty);
      expect(id.subscriptionVerifyFailed, isNotEmpty);
      expect(en.recipeImportCreditHint(1), contains('1'));
      expect(id.recipeImportCreditHint(3), contains('3'));

      final plusMax = AiCreditPolicy.entitlementFor(SubscriptionTier.plus).maxAccounts;
      final proMax = AiCreditPolicy.entitlementFor(SubscriptionTier.pro).maxAccounts;
      expect(plusMax, 2);
      expect(proMax, 6);
      expect(en.householdMemberLimitReached(proMax), contains('6'));
      expect(id.householdMemberLimitReached(plusMax), contains('2'));
    });

    testWidgets('renders Reverse Trial banner, Keep Plus CTA, and Generous Everyday AI copy when trialing', (
      tester,
    ) async {
      final trialUser = AppUser(
        id: 'user_trial',
        email: 'trial@slera.app',
        subscriptionTier: SubscriptionTier.plus,
        subscriptionStatus: SubscriptionStatus.trialing,
        subscriptionProvider: 'reverse_trial',
        subscriptionExpiresAtMillis: DateTime.now()
            .add(const Duration(days: 10))
            .millisecondsSinceEpoch,
      );

      final gateway = _PaywallFakeGateway([
        const StoreOfferProduct(
          id: 'slera_plus_monthly',
          title: 'Slera Plus Monthly',
          description: 'Monthly plan',
          priceString: '\$4.99',
          priceAmount: 4.99,
          currencyCode: 'USD',
          isAnnual: false,
          tier: SubscriptionTier.plus,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(trialUser)),
            inAppBillingServiceProvider.overrideWith((ref) {
              final service = InAppBillingService(
                ref,
                gateway: gateway,
                androidApiKey: 'goog_test_key',
                platformOverride: TargetPlatform.android,
                isWebOverride: false,
              );
              service.syncAuthUser('user_trial');
              return service;
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('en')],
            home: Scaffold(body: AppPaywallSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("You're on your 14-day Plus Reverse Trial"),
        findsOneWidget,
      );
      expect(find.text('Generous / Unlimited Everyday AI'), findsOneWidget);
      expect(find.text('Keep Plus after trial'), findsOneWidget);
    });
  });
}

class _BuildContextStub implements BuildContext {
  _BuildContextStub(this.locale);
  final Locale locale;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #dependOnInheritedWidgetOfExactType) {
      return null;
    }
    return super.noSuchMethod(invocation);
  }
}

class _MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
