import 'package:bumbu/features/shopping/domain/services/ingredient_lookup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ingredient lookup helpers', () {
    test('normalizes query text for alias lookup', () {
      expect(normalizeIngredientLookupQuery('  Red   Onion  '), 'red onion');
      expect(normalizeIngredientLookupQuery('Beras'), 'beras');
    });

    test('builds bounded prefix variants for Firestore name search', () {
      expect(ingredientLookupPrefixes('red onion'), ['red onion', 'Red Onion']);
      expect(ingredientLookupPrefixes('  Beras  '), ['Beras', 'beras']);
      expect(ingredientLookupPrefixes(''), isEmpty);
    });
  });
}
