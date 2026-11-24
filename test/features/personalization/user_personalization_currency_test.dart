import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';

void main() {
  group('UserPersonalization international currency inference & formatting', () {
    test('inferCurrencyForRegion maps major international regions accurately', () {
      expect(UserPersonalization.inferCurrencyForRegion(''), '');
      expect(UserPersonalization.inferCurrencyForRegion('Indonesia'), 'IDR');
      expect(UserPersonalization.inferCurrencyForRegion('USA'), 'USD');
      expect(UserPersonalization.inferCurrencyForRegion('Canada'), 'CAD');
      expect(UserPersonalization.inferCurrencyForRegion('UK'), 'GBP');
      expect(UserPersonalization.inferCurrencyForRegion('Europe'), 'EUR');
      expect(UserPersonalization.inferCurrencyForRegion('Australia'), 'AUD');
      expect(UserPersonalization.inferCurrencyForRegion('Japan'), 'JPY');
      expect(UserPersonalization.inferCurrencyForRegion('Korea'), 'KRW');
      expect(UserPersonalization.inferCurrencyForRegion('Mexico'), 'MXN');
      expect(UserPersonalization.inferCurrencyForRegion('India'), 'INR');
      expect(UserPersonalization.inferCurrencyForRegion('Other'), 'USD');
    });

    test('currencyFormat formats decimal vs zero-decimal currencies properly', () {
      final usdProfile = UserPersonalization.empty().copyWith(
        region: 'USA',
        currency: 'USD',
      );
      expect(usdProfile.currencyFormat.format(4.99), equals('\$4.99'));

      final gbpProfile = UserPersonalization.empty().copyWith(
        region: 'UK',
        currency: 'GBP',
      );
      expect(gbpProfile.currencyFormat.format(12.5), equals('£12.50'));

      final eurProfile = UserPersonalization.empty().copyWith(
        region: 'Europe',
        currency: 'EUR',
      );
      expect(eurProfile.currencyFormat.format(8.75), equals('€8.75'));

      final jpyProfile = UserPersonalization.empty().copyWith(
        region: 'Japan',
        currency: 'JPY',
      );
      expect(jpyProfile.currencyFormat.format(1200), equals('¥1,200'));

      final idrProfile = UserPersonalization.empty().copyWith(
        region: 'Indonesia',
        currency: 'IDR',
      );
      expect(idrProfile.currencyFormat.format(25000), equals('Rp25.000'));
    });
  });
}
