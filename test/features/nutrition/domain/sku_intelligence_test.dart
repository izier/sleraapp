import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/domain/entities/product_sku.dart';
import 'package:slera/features/nutrition/domain/entities/sku_match_result.dart';

void main() {
  group('ProductSku Entity Tests', () {
    test('parses storePosAliases and pricingMatrix accurately from JSON', () {
      final json = {
        'id': 'bimoli_special_pouch_2l',
        'productId': 'bimoli_special_pouch_2l',
        'barcode': '8992745100018',
        'displayName': 'Bimoli Special Minyak Goreng Pouch 2L',
        'name': 'bimoli special minyak goreng pouch 2l',
        'brand': 'Bimoli',
        'brandTier': 'premium',
        'ingredientId': 'cooking_oil',
        'packageSize': '2L',
        'packageGrams': 1820,
        'storePosAliases': {
          'indomaret': ['BIMOLI MINYAK GOR 2L', 'BML MYK GOR PCH 2L'],
          'alfamart': ['BIMOLI SPCL PCH 2L'],
        },
        'pricingMatrix': {
          'id_dki_jakarta': {
            'indomaret': {
              'lastPrice': 38500.0,
              'minPrice': 37500.0,
              'maxPrice': 39500.0,
              'sampleCount': 12,
            },
            'alfamart': {'lastPrice': 39200.0, 'sampleCount': 8},
          },
          'id_papua': {
            'indomaret': {'lastPrice': 46500.0, 'sampleCount': 3},
          },
        },
        'nationalAveragePrice': 38800.0,
      };

      final sku = ProductSku.fromJson(json);

      expect(sku.id, 'bimoli_special_pouch_2l');
      expect(sku.barcode, '8992745100018');
      expect(sku.displayName, 'Bimoli Special Minyak Goreng Pouch 2L');
      expect(sku.packageGrams, 1820);
      expect(
        sku.storePosAliases['indomaret'],
        contains('BIMOLI MINYAK GOR 2L'),
      );
      expect(sku.storePosAliases['alfamart'], contains('BIMOLI SPCL PCH 2L'));

      // Regional and chain price verification
      final jktIndomaretPrice = sku.priceFor('id_dki_jakarta', 'indomaret');
      expect(jktIndomaretPrice, isNotNull);
      expect(jktIndomaretPrice!.lastPrice, 38500.0);
      expect(jktIndomaretPrice.minPrice, 37500.0);

      final papuaIndomaretPrice = sku.priceFor('id_papua', 'indomaret');
      expect(papuaIndomaretPrice, isNotNull);
      expect(papuaIndomaretPrice!.lastPrice, 46500.0);

      // Super Indo in Jakarta not yet recorded
      expect(sku.priceFor('id_dki_jakarta', 'super_indo'), isNull);
    });

    test('matchesPosLine correctly resolves known corporate chain aliases', () {
      final sku = ProductSku(
        id: 'bimoli_special_pouch_2l',
        productId: 'bimoli_special_pouch_2l',
        displayName: 'Bimoli Special Minyak Goreng Pouch 2L',
        name: 'bimoli special minyak goreng pouch 2l',
        brand: 'Bimoli',
        ingredientId: 'cooking_oil',
        storePosAliases: const {
          'indomaret': ['BIMOLI MINYAK GOR 2L', 'BML MYK GOR PCH 2L'],
          'alfamart': ['BIMOLI SPCL PCH 2L'],
        },
      );

      // Exact matching with case insensitivity and extra spaces
      expect(
        sku.matchesPosLine('Indomaret Tebet', 'bimoli minyak gor 2l'),
        isTrue,
      );
      expect(sku.matchesPosLine('INDOMARET', '  BML MYK GOR PCH 2L  '), isTrue);
      expect(
        sku.matchesPosLine('Alfamart Mampang', 'BIMOLI SPCL PCH 2L'),
        isTrue,
      );

      // Wrong store chain or non-matching alias
      expect(sku.matchesPosLine('super_indo', 'BIMOLI MINYAK GOR 2L'), isFalse);
      expect(sku.matchesPosLine('indomaret', 'FILMA MINYAK 2L'), isFalse);
    });

    test('normalizes store chain names and POS text cleanly', () {
      expect(
        ProductSku.normalizeStoreChain('Indomaret Point Kemang'),
        'indomaret',
      );
      expect(
        ProductSku.normalizeStoreChain('PT INDOMARCO PRISMATAMA'),
        'indomaret',
      );
      expect(
        ProductSku.normalizeStoreChain('Alfamart Fatmawati Raya'),
        'alfamart',
      );
      expect(
        ProductSku.normalizeStoreChain('LION SUPER INDO TB SIMATUPANG'),
        'super_indo',
      );
      expect(
        ProductSku.normalizeStoreChain('Hypermart Puri Indah'),
        'hypermart',
      );

      expect(
        ProductSku.normalizePosText('  BML.. MYK   GOR   2L!! '),
        'BML. MYK GOR 2L',
      );
    });
  });

  group('SkuMatchResult Logic Tests', () {
    test('exact hit indicates zero user verification required', () {
      final sku = ProductSku(
        id: 'indomie_goreng_85g',
        productId: 'indomie_goreng_85g',
        displayName: 'Indomie Mi Goreng Spesial 85g',
        name: 'indomie mi goreng spesial 85g',
        brand: 'Indomie',
        ingredientId: 'instant_noodles',
      );

      final result = SkuMatchResult.exactHit(
        rawLine: 'INDOMIE GRG SPCL 85G',
        storeChain: 'indomaret',
        sku: sku,
        observedPrice: 3100,
      );

      expect(result.confidenceType, SkuMatchConfidence.exactAlias);
      expect(result.confidenceScore, 1.0);
      expect(result.needsUserVerification, isFalse);
      expect(result.isNewStoreAlias, isFalse);
      expect(result.observedPrice, 3100);
    });

    test('proposal indicates Option B assisted verification required', () {
      final sku = ProductSku(
        id: 'bimoli_special_pouch_2l',
        productId: 'bimoli_special_pouch_2l',
        displayName: 'Bimoli Special Minyak Goreng Pouch 2L',
        name: 'bimoli special minyak goreng pouch 2l',
        brand: 'Bimoli',
        ingredientId: 'cooking_oil',
      );

      final result = SkuMatchResult.proposal(
        rawLine: 'BML SPECIALE 2000ML',
        storeChain: 'alfamart',
        candidateSku: sku,
        confidenceScore: 0.85,
        observedPrice: 38500,
      );

      expect(result.confidenceType, SkuMatchConfidence.highFuzzy);
      expect(result.needsUserVerification, isTrue);
      expect(result.isNewStoreAlias, isTrue);
      expect(result.suggestedIngredientId, 'cooking_oil');
    });
  });
}
