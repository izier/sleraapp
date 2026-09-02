import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../features/nutrition/data/models/open_food_facts_product_model.dart';
import '../../features/nutrition/domain/entities/open_food_facts_product.dart';

/// Type alias to maintain backwards compatibility with existing references.
typedef OFFProduct = OpenFoodFactsProduct;

class OpenFoodFactsService {
  OpenFoodFactsService(this._dio);
  final Dio _dio;

  static const _productBaseUrl = 'https://world.openfoodfacts.org/api/v2/product';
  static const _searchBaseUrl = 'https://world.openfoodfacts.org/cgi/search.pl';
  static const int _maxCacheSize = 150;

  final Map<String, OpenFoodFactsProduct> _barcodeCache = {};

  /// Looks up a product by barcode from OpenFoodFacts with in-memory caching.
  Future<OpenFoodFactsProduct?> lookupBarcode(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    if (_barcodeCache.containsKey(cleanBarcode)) {
      return _barcodeCache[cleanBarcode];
    }

    try {
      final response = await _dio.get('$_productBaseUrl/$cleanBarcode.json');
      if (response.statusCode != 200) return null;

      final data = response.data;
      if (data is! Map<String, dynamic> || data['status'] != 1) return null;

      final productJson = data['product'];
      if (productJson is! Map<String, dynamic>) return null;

      final product = OpenFoodFactsProductModel.fromOffJson(cleanBarcode, productJson);
      if (_barcodeCache.length >= _maxCacheSize) {
        _barcodeCache.remove(_barcodeCache.keys.first);
      }
      _barcodeCache[cleanBarcode] = product;
      return product;
    } catch (e) {
      if (kDebugMode) print('OpenFoodFacts Lookup Error: $e');
      return null;
    }
  }

  /// Searches OpenFoodFacts database for products matching the given text query.
  Future<List<OpenFoodFactsProduct>> searchProducts(
    String query, {
    int limit = 15,
    int page = 1,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    try {
      final response = await _dio.get(
        _searchBaseUrl,
        queryParameters: {
          'search_terms': cleanQuery,
          'search_simple': 1,
          'action': 'process',
          'json': 1,
          'page_size': limit,
          'page': page,
        },
      );

      if (response.statusCode != 200) return [];

      final data = response.data;
      if (data is! Map<String, dynamic>) return [];

      final productsJson = data['products'] as List<dynamic>? ?? [];
      final results = <OpenFoodFactsProduct>[];

      for (final item in productsJson) {
        if (item is Map<String, dynamic>) {
          final code = item['code']?.toString() ?? item['_id']?.toString() ?? '';
          if (code.isNotEmpty) {
            final product = OpenFoodFactsProductModel.fromOffJson(code, item);
            results.add(product);
          }
        }
      }

      return results;
    } catch (e) {
      if (kDebugMode) print('OpenFoodFacts Search Error: $e');
      return [];
    }
  }

  /// Clears in-memory cache.
  void clearCache() {
    _barcodeCache.clear();
  }
}
