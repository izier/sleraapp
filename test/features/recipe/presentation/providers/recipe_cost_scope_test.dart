import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/recipe/presentation/providers/recipe_cost_provider.dart';

void main() {
  group('hasVerifiedRegionalPriceBaseline & resolveRecipeCostScope', () {
    test('returns true only for regions with curated retail price baselines', () {
      expect(hasVerifiedRegionalPriceBaseline('Indonesia'), isTrue);
      expect(hasVerifiedRegionalPriceBaseline('ID'), isTrue);
      expect(hasVerifiedRegionalPriceBaseline('USA'), isTrue);
      expect(hasVerifiedRegionalPriceBaseline('United States'), isTrue);
      expect(hasVerifiedRegionalPriceBaseline('UK'), isTrue);
      expect(hasVerifiedRegionalPriceBaseline('United Kingdom'), isTrue);

      expect(hasVerifiedRegionalPriceBaseline('Europe'), isFalse);
      expect(hasVerifiedRegionalPriceBaseline('Australia'), isFalse);
      expect(hasVerifiedRegionalPriceBaseline('Japan'), isFalse);
      expect(hasVerifiedRegionalPriceBaseline('Other'), isFalse);
    });

    test('resolveRecipeCostScope infers non-IDR currencies for global regions', () {
      expect(resolveRecipeCostScope(region: 'Europe').currency, 'EUR');
      expect(resolveRecipeCostScope(region: 'Australia').currency, 'AUD');
      expect(resolveRecipeCostScope(region: 'Japan').currency, 'JPY');
      expect(resolveRecipeCostScope(region: 'UK').currency, 'GBP');
      expect(resolveRecipeCostScope(region: 'USA').currency, 'USD');
      expect(resolveRecipeCostScope(region: 'Indonesia').currency, 'IDR');
    });

    test('RecipeCostState preserves hasRegionalBaseline via copyWith', () {
      const state = RecipeCostState(currency: 'EUR', hasRegionalBaseline: false);
      expect(state.hasRegionalBaseline, isFalse);
      expect(state.copyWith(priceCount: 2).hasRegionalBaseline, isFalse);
      expect(state.copyWith(hasRegionalBaseline: true).hasRegionalBaseline, isTrue);
    });
  });
}
