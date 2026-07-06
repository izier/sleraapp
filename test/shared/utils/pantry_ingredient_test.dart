import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/services/pantry_ingredient.dart';

void main() {
  group('PantryIngredientIds localFromDisplayName alias matching tests', () {
    test('Should map exact synonyms to clean global slugs', () {
      expect(PantryIngredientIds.localFromDisplayName('egg'), 'chicken_egg');
      expect(PantryIngredientIds.localFromDisplayName('eggs'), 'chicken_egg');
      expect(PantryIngredientIds.localFromDisplayName('telur'), 'chicken_egg');
      expect(
        PantryIngredientIds.localFromDisplayName('telur ayam'),
        'chicken_egg',
      );

      expect(
        PantryIngredientIds.localFromDisplayName('mie'),
        'instant_noodles',
      );
      expect(PantryIngredientIds.localFromDisplayName('mi'), 'instant_noodles');
      expect(
        PantryIngredientIds.localFromDisplayName('noodles'),
        'instant_noodles',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('mie instan'),
        'instant_noodles',
      );

      expect(
        PantryIngredientIds.localFromDisplayName('bawang putih'),
        'garlic',
      );
      expect(PantryIngredientIds.localFromDisplayName('garlic'), 'garlic');

      expect(
        PantryIngredientIds.localFromDisplayName('bawang merah'),
        'shallot',
      );
      expect(PantryIngredientIds.localFromDisplayName('shallots'), 'shallot');
    });

    test('Should slugify generic names cleanly', () {
      expect(
        PantryIngredientIds.localFromDisplayName('Chicken Breast'),
        'chicken_breast',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('extra virgin olive oil'),
        'extra_virgin_olive_oil',
      );
    });

    test('Should handle leading/trailing spaces and special characters', () {
      expect(
        PantryIngredientIds.localFromDisplayName('  shallots  '),
        'shallot',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('Salt & Pepper!'),
        'salt_pepper',
      );
    });

    test('Should return unknown_ingredient for empty input', () {
      expect(
        PantryIngredientIds.localFromDisplayName(''),
        'unknown_ingredient',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('  '),
        'unknown_ingredient',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('!!!'),
        'unknown_ingredient',
      );
    });
  });
}
