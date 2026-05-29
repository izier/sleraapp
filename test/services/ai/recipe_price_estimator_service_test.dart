import 'package:flutter_test/flutter_test.dart';
import 'package:bumbu/services/ai/recipe_price_estimator_service.dart';

void main() {
  group('IngredientPriceRequest', () {
    test('serializes quantity and unit for exact price estimates', () {
      const request = IngredientPriceRequest(
        name: 'chicken thigh',
        quantity: 500,
        unit: 'g',
      );

      expect(request.toPromptMap(), {
        'ingredient': 'chicken thigh',
        'quantity': 500.0,
        'unit': 'g',
      });
    });

    test('defaults empty unit to pieces for prompt stability', () {
      const request = IngredientPriceRequest(
        name: 'egg',
        quantity: 2,
        unit: '',
      );

      expect(request.toPromptMap()['unit'], 'pcs');
    });
  });

  group('IngredientPriceEstimate', () {
    test('reads exact requested quantity responses', () {
      final estimate = IngredientPriceEstimate.fromJson({
        'ingredient': 'egg',
        'requestedQuantity': 2,
        'price': 4000,
        'unit': 'pcs',
        'currency': 'IDR',
      });

      expect(estimate.name, 'egg');
      expect(estimate.quantity, 2);
      expect(estimate.kind, IngredientPriceKind.exactQuantity);
    });
  });
}
