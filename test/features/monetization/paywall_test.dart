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
import 'package:slera/services/monetization/regional_pricing_service.dart';
import 'package:slera/shared/widgets/modals/app_paywall_sheet.dart';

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
      expect(config.plusPlan.monthlyPriceFormatted, contains('Rp 29.000'));
      expect(config.proPlan.monthlyPriceFormatted, contains('Rp 59.000'));
    });

    test('resolves USA global pricing fallback', () {
      final config = service.getPricingForContext(
        _BuildContextStub(const Locale('en', 'US')),
        userRegion: 'USA',
      );

      expect(config.regionCode, equals('US'));
      expect(config.plusPlan.monthlyPriceFormatted, contains('\$4.99'));
      expect(config.proPlan.monthlyPriceFormatted, contains('\$9.99'));
    });
  });

  group('AppPaywallSheet Widget Tests', () {
    testWidgets('renders AppPaywallSheet and allows plan selection', (tester) async {
      const mockUser = AppUser(
        id: 'user_free',
        email: 'user@slera.app',
        subscriptionTier: SubscriptionTier.free,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => _MockAuthNotifier(mockUser)),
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

      // Verify paywall title & cards
      expect(find.text('Slera Plus'), findsOneWidget);
      expect(find.text('Slera Pro'), findsOneWidget);
      expect(find.text('Annual'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);

      // Tap Monthly toggle
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();

      // Verify CTA button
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
