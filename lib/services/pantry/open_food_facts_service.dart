import 'dart:convert';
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
  static const _searchBaseUrl = 'https://search.openfoodfacts.org/search';
  static const _legacySearchBaseUrl = 'https://world.openfoodfacts.org/cgi/search.pl';
  static const _userAgent = 'Slera - CrossPlatform - Version 1.0.0 - https://slera.app';
  static const int _maxCacheSize = 150;

  final Map<String, OpenFoodFactsProduct> _barcodeCache = {};

  static String _normalizeLanguageCode(String languageCode) {
    final normalized = languageCode.trim().toLowerCase();
    if (normalized.isEmpty) return 'en';
    final base = normalized.split(RegExp(r'[-_]')).first;
    return base.isNotEmpty ? base : 'en';
  }

  Future<dynamic> _fetchJson(
    String directUrl, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final uri = Uri.parse(directUrl).replace(
      queryParameters: queryParameters?.map((k, v) => MapEntry(k, v.toString())),
    );
    final targetUrl = uri.toString();

    if (!kIsWeb) {
      final response = await _dio.get(
        directUrl,
        queryParameters: queryParameters,
        options: Options(
          headers: {'User-Agent': _userAgent},
          receiveTimeout: const Duration(seconds: 15),
          validateStatus: (status) => status != null && status < 400,
        ),
      );
      return response.data;
    }

    // On Flutter Web, OpenFoodFacts API v2 endpoints natively supply
    // Access-Control-Allow-Origin: *, so call targetUrl directly with a clean timeout.
    try {
      final response = await _dio.get(
        targetUrl,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      if (response.statusCode != 200 || response.data == null) return null;
      final raw = response.data;
      if (raw is Map<String, dynamic>) return raw;
      if (raw is String && raw.trim().isNotEmpty) {
        final parsed = jsonDecode(raw);
        if (parsed is Map<String, dynamic>) return parsed;
      }
    } catch (e) {
      if (kDebugMode) print('OpenFoodFacts Web request failed ($targetUrl): $e');
    }
    return null;
  }

  /// Looks up a product by barcode from OpenFoodFacts with in-memory caching.
  Future<OpenFoodFactsProduct?> lookupBarcode(
    String barcode, {
    String languageCode = 'en',
  }) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty) return null;

    final resolvedLang = _normalizeLanguageCode(languageCode);
    final cacheKey = '$resolvedLang:$cleanBarcode';
    if (_barcodeCache.containsKey(cacheKey)) {
      return _barcodeCache[cacheKey];
    }

    try {
      final data = await _fetchJson(
        '$_productBaseUrl/$cleanBarcode.json',
        queryParameters: {'lc': resolvedLang},
      );
      if (data is! Map<String, dynamic> || data['status'] != 1) return null;

      final productJson = data['product'];
      if (productJson is! Map<String, dynamic>) return null;

      final product = OpenFoodFactsProductModel.fromOffJson(
        cleanBarcode,
        productJson,
        preferredLanguageCode: resolvedLang,
      );
      if (_barcodeCache.length >= _maxCacheSize) {
        _barcodeCache.remove(_barcodeCache.keys.first);
      }
      _barcodeCache[cacheKey] = product;
      return product;
    } catch (e) {
      if (kDebugMode) print('OpenFoodFacts Lookup Error: $e');
      return null;
    }
  }

  /// Searches OpenFoodFacts database for products matching the given text query.
  Future<List<OpenFoodFactsProduct>> searchProducts(
    String query, {
    String languageCode = 'en',
    int limit = 15,
    int page = 1,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final resolvedLang = _normalizeLanguageCode(languageCode);
    final requestedFields =
        'code,product_name,product_name_en,product_name_id,product_name_$resolvedLang,generic_name,generic_name_en,generic_name_id,brands,categories,image_url,image_front_url,image_small_url,quantity,ingredients_text,ingredients_text_en,ingredients_text_id,allergens_tags,nutriscore_grade,nutrition_grades,nova_group,ecoscore_grade,nutriments,serving_size,stores,labels_tags';

    try {
      // Primary: OpenFoodFacts Search-a-licious API supports full-text `q` with
      // native CORS support on Web (unlike /api/v2/search which ignores `search_terms`).
      var data = await _fetchJson(
        _searchBaseUrl,
        queryParameters: {
          'q': cleanQuery,
          'lc': resolvedLang,
          'fields': requestedFields,
          'page_size': limit,
          'page': page,
        },
      );

      if (data is! Map<String, dynamic> ||
          (data['hits'] == null && data['products'] == null)) {
        data = await _fetchJson(
          _legacySearchBaseUrl,
          queryParameters: {
            'search_terms': cleanQuery,
            'search_simple': 1,
            'action': 'process',
            'json': 1,
            'lc': resolvedLang,
            'fields': requestedFields,
            'page_size': limit,
            'page': page,
          },
        );
      }

      if (data is! Map<String, dynamic>) return [];

      final productsJson =
          (data['hits'] as List<dynamic>?) ??
          (data['products'] as List<dynamic>?) ??
          const [];
      final parsed = <OpenFoodFactsProduct>[];

      for (final item in productsJson) {
        if (item is Map<String, dynamic>) {
          final normalizedItem = Map<String, dynamic>.from(item);
          final rawBrands = normalizedItem['brands'];
          if (rawBrands is List) {
            normalizedItem['brands'] = rawBrands
                .map((b) => b.toString().replaceFirst(RegExp(r'^[a-z]{2}:'), '').trim())
                .where((b) => b.isNotEmpty)
                .join(', ');
          }
          final code =
              normalizedItem['code']?.toString() ??
              normalizedItem['_id']?.toString() ??
              '';
          if (code.isNotEmpty) {
            final product = OpenFoodFactsProductModel.fromOffJson(
              code,
              normalizedItem,
              preferredLanguageCode: resolvedLang,
            );
            parsed.add(product);
          }
        }
      }

      final named = parsed
          .where((p) => p.name != 'Unknown Food Item')
          .toList(growable: false);
      final candidates = named.isNotEmpty ? named : parsed;

      final lowerQuery = cleanQuery.toLowerCase();
      final queryTokens = lowerQuery
          .split(RegExp(r'\s+'))
          .where((tok) => tok.isNotEmpty)
          .toList(growable: false);

      int scoreProduct(OpenFoodFactsProduct p) {
        final nameLower = p.name.toLowerCase();
        final brandLower = (p.brand ?? '').toLowerCase();
        if (nameLower == lowerQuery) return 400;
        if (nameLower.contains(lowerQuery)) return 300;
        if (brandLower.contains(lowerQuery)) return 200;
        var tokenHits = 0;
        for (final tok in queryTokens) {
          if (nameLower.contains(tok) || brandLower.contains(tok)) {
            tokenHits++;
          }
        }
        return tokenHits * 50;
      }

      final sorted = List<OpenFoodFactsProduct>.from(candidates)
        ..sort((a, b) => scoreProduct(b).compareTo(scoreProduct(a)));

      return sorted;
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
