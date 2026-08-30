import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/pantry/open_food_facts_service.dart';

class MockDio extends Fake implements Dio {
  MockDio({required this.handler});
  final Future<Response<dynamic>> Function(String path, Map<String, dynamic>? queryParameters) handler;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final res = await handler(path, queryParameters);
    return res as Response<T>;
  }
}

void main() {
  group('OpenFoodFactsService Unit Tests', () {
    test('lookupBarcode returns parsed OpenFoodFactsProduct on HTTP 200 with status 1', () async {
      final mockDio = MockDio(
        handler: (path, _) async {
          expect(path, contains('3017620422003'));
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'status': 1,
              'product': {
                'product_name': 'Nutella',
                'brands': 'Ferrero',
                'categories': 'Spreads, Hazelnut spreads',
                'image_url': 'https://images.openfoodfacts.org/nutella.jpg',
                'quantity': '400g',
                'nutriscore_grade': 'e',
                'nova_group': 4,
                'nutriments': {
                  'energy-kcal_100g': 539.0,
                  'proteins_100g': 6.3,
                  'carbohydrates_100g': 57.5,
                  'fat_100g': 30.9,
                  'sugars_100g': 56.3,
                  'sodium_100g': 0.042,
                },
              },
            },
          );
        },
      );

      final service = OpenFoodFactsService(mockDio);
      final product = await service.lookupBarcode('3017620422003');

      expect(product, isNotNull);
      expect(product!.name, 'Nutella');
      expect(product.brand, 'Ferrero');
      expect(product.displayName, 'Ferrero Nutella');
      expect(product.nutriScore, 'e');
      expect(product.novaGroup, 4);
      expect(product.nutrition?.calories, 539.0);
      expect(product.nutrition?.protein, 6.3);
      expect(product.nutrition?.carbohydrates, 57.5);
      expect(product.nutrition?.fat, 30.9);

      // Verify in-memory cache returns cached result on subsequent call
      final cachedProduct = await service.lookupBarcode('3017620422003');
      expect(cachedProduct, same(product));
    });

    test('searchProducts queries OpenFoodFacts search API and parses results', () async {
      final mockDio = MockDio(
        handler: (path, queryParams) async {
          expect(queryParams?['search_terms'], 'pasta');
          return Response(
            requestOptions: RequestOptions(path: path),
            statusCode: 200,
            data: {
              'products': [
                {
                  'code': '8076809513753',
                  'product_name': 'Spaghetti N.5',
                  'brands': 'Barilla',
                  'nutriscore_grade': 'a',
                  'nutriments': {
                    'energy-kcal_100g': 359.0,
                    'proteins_100g': 12.0,
                    'carbohydrates_100g': 71.2,
                    'fat_100g': 2.0,
                  },
                }
              ],
            },
          );
        },
      );

      final service = OpenFoodFactsService(mockDio);
      final results = await service.searchProducts('pasta');

      expect(results.length, 1);
      expect(results.first.barcode, '8076809513753');
      expect(results.first.name, 'Spaghetti N.5');
      expect(results.first.brand, 'Barilla');
      expect(results.first.nutriScore, 'a');
    });

    test('lookupBarcode returns null if product status != 1 or HTTP fails', () async {
      final mockDio = MockDio(
        handler: (path, _) async => Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 404,
          data: {'status': 0},
        ),
      );

      final service = OpenFoodFactsService(mockDio);
      final product = await service.lookupBarcode('0000000000');
      expect(product, isNull);
    });
  });
}
