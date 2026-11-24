import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/services/pantry/open_food_facts_service.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.onFetch);

  final ResponseBody Function(RequestOptions options) onFetch;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> payload) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('OpenFoodFactsService searchProducts', () {
    test(
      'queries /cgi/search.pl with search_terms and lc=en, prefers English names, and ranks relevant matches first',
      () async {
        final adapter = _StubHttpClientAdapter(
          (_) => _jsonResponse({
            'products': [
              {
                'code': '111111',
                'product_name': 'Fromage Blanc Nature',
                'brands': 'Milky Food',
                'nutriscore_grade': 'c',
              },
              {
                'code': '222222',
                'product_name': 'Nouilles Instantanees',
                'product_name_en': 'Indomie Mi Goreng',
                'brands': 'Indomie',
                'nutriscore_grade': 'd',
              },
              {
                'code': '333333',
                'product_name': 'sidi ali',
                'brands': 'Sidi Ali',
                'nutriscore_grade': 'a',
              },
            ],
          }),
        );

        final dio = Dio()..httpClientAdapter = adapter;
        final service = OpenFoodFactsService(dio);

        final results = await service.searchProducts(
          'Indomie Goreng',
          languageCode: 'en',
        );

        expect(adapter.requests, hasLength(1));
        final req = adapter.requests.first;
        expect(req.path, 'https://world.openfoodfacts.org/cgi/search.pl');
        expect(req.queryParameters['search_terms'], 'Indomie Goreng');
        expect(req.queryParameters['search_simple'], 1);
        expect(req.queryParameters['lc'], 'en');

        expect(results, hasLength(3));
        expect(results.first.barcode, '222222');
        expect(results.first.name, 'Indomie Mi Goreng');
      },
    );

    test('prefers Indonesian name when languageCode is id', () async {
      final adapter = _StubHttpClientAdapter(
        (_) => _jsonResponse({
          'products': [
            {
              'code': '444444',
              'product_name': 'Mie Goreng Original',
              'product_name_en': 'Fried Noodles',
              'product_name_id': 'Mi Goreng Asli',
              'brands': 'Indomie',
            },
          ],
        }),
      );

      final dio = Dio()..httpClientAdapter = adapter;
      final service = OpenFoodFactsService(dio);

      final results = await service.searchProducts(
        'Mi Goreng',
        languageCode: 'id_ID',
      );

      expect(adapter.requests.first.queryParameters['lc'], 'id');
      expect(results.single.name, 'Mi Goreng Asli');
    });
  });
}
