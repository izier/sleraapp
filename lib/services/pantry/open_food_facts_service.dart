import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class OFFProduct {
  const OFFProduct({
    required this.name,
    this.brand,
    this.category,
    this.imageUrl,
    this.quantity,
  });

  final String name;
  final String? brand;
  final String? category;
  final String? imageUrl;
  final String? quantity;

  String get displayName => brand != null ? '$brand $name' : name;
}

class OpenFoodFactsService {
  OpenFoodFactsService(this._dio);
  final Dio _dio;

  static const _baseUrl = 'https://world.openfoodfacts.org/api/v2/product';

  Future<OFFProduct?> lookupBarcode(String barcode) async {
    try {
      final response = await _dio.get('$_baseUrl/$barcode.json');
      if (response.statusCode != 200) return null;

      final data = response.data;
      if (data['status'] != 1) return null;

      final product = data['product'];
      return OFFProduct(
        name: product['product_name'] ?? 'Unknown Product',
        brand: product['brands'],
        category: product['categories']?.split(',').first,
        imageUrl: product['image_url'],
        quantity: product['quantity'],
      );
    } catch (e) {
      if (kDebugMode) print('OFF Lookup Error: $e');
      return null;
    }
  }
}
