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
        'salt',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('  Basil #1!  '),
        'basil_1',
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

    test('Should map bilingual staples seamlessly (Indonesian <-> English)', () {
      // Chicken & Poultry
      expect(PantryIngredientIds.localFromDisplayName('ayam'), 'chicken');
      expect(PantryIngredientIds.localFromDisplayName('chicken'), 'chicken');
      expect(PantryIngredientIds.localFromDisplayName('dada ayam'), 'chicken_breast');
      expect(PantryIngredientIds.localFromDisplayName('chicken breast'), 'chicken_breast');

      // Beef & Meats
      expect(PantryIngredientIds.localFromDisplayName('daging sapi'), 'beef');
      expect(PantryIngredientIds.localFromDisplayName('beef'), 'beef');
      expect(PantryIngredientIds.localFromDisplayName('daging cincang'), 'ground_beef');
      expect(PantryIngredientIds.localFromDisplayName('ground beef'), 'ground_beef');

      // Seafood
      expect(PantryIngredientIds.localFromDisplayName('udang'), 'shrimp');
      expect(PantryIngredientIds.localFromDisplayName('prawn'), 'shrimp');
      expect(PantryIngredientIds.localFromDisplayName('ikan salmon'), 'salmon');
      expect(PantryIngredientIds.localFromDisplayName('cumi'), 'squid');

      // Plant proteins
      expect(PantryIngredientIds.localFromDisplayName('tahu'), 'tofu');
      expect(PantryIngredientIds.localFromDisplayName('tofu'), 'tofu');
      expect(PantryIngredientIds.localFromDisplayName('tempe'), 'tempeh');
      expect(PantryIngredientIds.localFromDisplayName('tempeh'), 'tempeh');

      // Alliums & Aromatics
      expect(PantryIngredientIds.localFromDisplayName('bawang bombay'), 'onion');
      expect(PantryIngredientIds.localFromDisplayName('yellow onion'), 'onion');
      expect(PantryIngredientIds.localFromDisplayName('daun bawang'), 'scallion');
      expect(PantryIngredientIds.localFromDisplayName('spring onion'), 'scallion');
      expect(PantryIngredientIds.localFromDisplayName('cabe rawit'), 'bird_eye_chili');
      expect(PantryIngredientIds.localFromDisplayName('jahe'), 'ginger');
      expect(PantryIngredientIds.localFromDisplayName('lengkuas'), 'galangal');
      expect(PantryIngredientIds.localFromDisplayName('serai'), 'lemongrass');
      expect(PantryIngredientIds.localFromDisplayName('kunyit'), 'turmeric');

      // Staples & Sauces
      expect(PantryIngredientIds.localFromDisplayName('beras'), 'rice');
      expect(PantryIngredientIds.localFromDisplayName('white rice'), 'rice');
      expect(PantryIngredientIds.localFromDisplayName('minyak goreng'), 'cooking_oil');
      expect(PantryIngredientIds.localFromDisplayName('vegetable oil'), 'cooking_oil');
      expect(PantryIngredientIds.localFromDisplayName('kecap manis'), 'sweet_soy_sauce');
      expect(PantryIngredientIds.localFromDisplayName('sweet soy sauce'), 'sweet_soy_sauce');
      expect(PantryIngredientIds.localFromDisplayName('santan kelapa'), 'coconut_milk');
      expect(PantryIngredientIds.localFromDisplayName('coconut milk'), 'coconut_milk');
      expect(PantryIngredientIds.localFromDisplayName('gula pasir'), 'sugar');
      expect(PantryIngredientIds.localFromDisplayName('garam'), 'salt');

      // Vegetables
      expect(PantryIngredientIds.localFromDisplayName('wortel'), 'carrot');
      expect(PantryIngredientIds.localFromDisplayName('carrots'), 'carrot');
      expect(PantryIngredientIds.localFromDisplayName('tomat'), 'tomato');
      expect(PantryIngredientIds.localFromDisplayName('kentang'), 'potato');
      expect(PantryIngredientIds.localFromDisplayName('potatoes'), 'potato');
      expect(PantryIngredientIds.localFromDisplayName('kangkung'), 'water_spinach');
      expect(PantryIngredientIds.localFromDisplayName('tauge'), 'bean_sprouts');
    });

    test('Should strip common noise descriptors cleanly', () {
      expect(
        PantryIngredientIds.localFromDisplayName('dada ayam segar'),
        'chicken_breast',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('fresh salmon'),
        'salmon',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('bawang merah kupas'),
        'shallot',
      );
      expect(
        PantryIngredientIds.localFromDisplayName('telur ayam negri'),
        'chicken_egg',
      );
    });

    test('Should map regional dialects and English culinary preparation aliases', () {
      // Javanese
      expect(PantryIngredientIds.localFromDisplayName('brambang'), 'shallot');
      expect(PantryIngredientIds.localFromDisplayName('laos'), 'galangal');
      expect(PantryIngredientIds.localFromDisplayName('manisa'), 'chayote');
      expect(PantryIngredientIds.localFromDisplayName('tewel'), 'young_jackfruit');

      // Sundanese
      expect(PantryIngredientIds.localFromDisplayName('bawang beureum'), 'shallot');
      expect(PantryIngredientIds.localFromDisplayName('cengek'), 'bird_eye_chili');
      expect(PantryIngredientIds.localFromDisplayName('laja'), 'galangal');
      expect(PantryIngredientIds.localFromDisplayName('peuteuy'), 'petai');

      // Minang
      expect(PantryIngredientIds.localFromDisplayName('lado merah'), 'red_chili');
      expect(PantryIngredientIds.localFromDisplayName('jariang'), 'jengkol');

      // English Culinary & Western Terms
      expect(PantryIngredientIds.localFromDisplayName('minced garlic'), 'garlic');
      expect(PantryIngredientIds.localFromDisplayName('french shallot'), 'shallot');
      expect(PantryIngredientIds.localFromDisplayName('morning glory'), 'water_spinach');
      expect(PantryIngredientIds.localFromDisplayName('makrut lime leaves'), 'kaffir_lime_leaf');
      expect(PantryIngredientIds.localFromDisplayName('yardlong beans'), 'long_bean');
      expect(PantryIngredientIds.localFromDisplayName('fried shallots'), 'fried_shallots');
    });

    test('Should resolve comprehensive English synonyms from canonical catalog', () {
      // Seafood & Proteins
      expect(PantryIngredientIds.localFromDisplayName('walking catfish'), 'catfish');
      expect(PantryIngredientIds.localFromDisplayName('asian catfish'), 'catfish');
      expect(PantryIngredientIds.localFromDisplayName('skipjack tuna'), 'skipjack_tuna');
      expect(PantryIngredientIds.localFromDisplayName('oceanic bonito'), 'skipjack_tuna');
      expect(PantryIngredientIds.localFromDisplayName('chicken cutlet'), 'chicken_thigh');

      // Tofu, Tempeh & Soy
      expect(PantryIngredientIds.localFromDisplayName('white tofu'), 'white_tofu');
      expect(PantryIngredientIds.localFromDisplayName('firm tofu'), 'white_tofu');
      expect(PantryIngredientIds.localFromDisplayName('fermented soybean cake'), 'tempeh');
      expect(PantryIngredientIds.localFromDisplayName('bean curd sheet'), 'tofu_skin');

      // Vegetables & Produce
      expect(PantryIngredientIds.localFromDisplayName('chayote squash'), 'chayote');
      expect(PantryIngredientIds.localFromDisplayName('bitter squash'), 'bitter_melon');
      expect(PantryIngredientIds.localFromDisplayName('fresh broccoli crown'), 'broccoli');
      expect(PantryIngredientIds.localFromDisplayName('fresh oyster mushrooms'), 'oyster_mushroom');

      // Spices, Sauces & Condiments
      expect(PantryIngredientIds.localFromDisplayName('chinese star anise'), 'star_anise');
      expect(PantryIngredientIds.localFromDisplayName('sweet dark soy sauce'), 'sweet_soy_sauce');
      expect(PantryIngredientIds.localFromDisplayName('indonesian szechuan pepper'), 'andaliman');
      expect(PantryIngredientIds.localFromDisplayName('dumpling wrappers'), 'wonton_skin');
      expect(PantryIngredientIds.localFromDisplayName('cellophane noodles'), 'glass_noodles');
    });

    test('Should normalize snake_case inputs with underscores cleanly', () {
      expect(PantryIngredientIds.localFromDisplayName('green_beans'), 'green_beans');
      expect(PantryIngredientIds.localFromDisplayName('filet_mignon'), 'beef_tenderloin');
      expect(PantryIngredientIds.localFromDisplayName('white_onion'), 'onion');
      expect(PantryIngredientIds.localFromDisplayName('sweet_peppers'), 'bell_pepper');
      expect(PantryIngredientIds.localFromDisplayName('sweet_corn'), 'sweet_corn');
    });

    test('Should resolve all 11 recipe items from the sample steak dish', () {
      expect(PantryIngredientIds.localFromDisplayName('filet mignon'), 'beef_tenderloin');
      expect(PantryIngredientIds.localFromDisplayName('Yukon gold potatoes'), 'potato');
      expect(PantryIngredientIds.localFromDisplayName('White onion'), 'onion');
      expect(PantryIngredientIds.localFromDisplayName('Sweet corn'), 'sweet_corn');
      expect(PantryIngredientIds.localFromDisplayName('Vine tomato'), 'tomato');
      expect(PantryIngredientIds.localFromDisplayName('Small sweet peppers'), 'bell_pepper');
      expect(PantryIngredientIds.localFromDisplayName('Bbq sauce'), 'bbq_sauce');
      expect(PantryIngredientIds.localFromDisplayName('Butter'), 'butter');
      expect(PantryIngredientIds.localFromDisplayName('Red wine'), 'red_wine');
      expect(PantryIngredientIds.localFromDisplayName('Olive oil'), 'olive_oil');
      expect(PantryIngredientIds.localFromDisplayName('Salt and pepper to taste'), 'salt');
    });
  });
}
