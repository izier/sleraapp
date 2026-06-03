import 'package:cloud_firestore/cloud_firestore.dart';

class GeneratedIngredientPriceEstimate {
  const GeneratedIngredientPriceEstimate({
    required this.id,
    required this.userId,
    required this.ingredientId,
    required this.ingredient,
    required this.region,
    required this.currency,
    required this.quantity,
    required this.unit,
    required this.estimatedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.confidence,
    required this.source,
    required this.generatedAt,
    required this.expiresAt,
    required this.model,
    required this.templateVersion,
  });

  factory GeneratedIngredientPriceEstimate.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    final price = _double(data['estimatedPrice']);
    return GeneratedIngredientPriceEstimate(
      id: data['id']?.toString().isNotEmpty == true
          ? data['id'].toString()
          : id,
      userId: data['userId']?.toString() ?? '',
      ingredientId: data['ingredientId']?.toString() ?? '',
      ingredient: data['ingredient']?.toString() ?? '',
      region: data['region']?.toString() ?? '',
      currency: data['currency']?.toString() ?? 'IDR',
      quantity: _double(data['quantity'], fallback: 1),
      unit: data['unit']?.toString() ?? 'pcs',
      estimatedPrice: price,
      minPrice: _double(data['minPrice'], fallback: price),
      maxPrice: _double(data['maxPrice'], fallback: price),
      confidence: _double(data['confidence'], fallback: 0.45).clamp(0, 1),
      source: data['source']?.toString() ?? 'generated_national',
      generatedAt: _dateTime(data['generatedAt']) ?? DateTime.now(),
      expiresAt:
          _dateTime(data['expiresAt']) ??
          DateTime.now().add(const Duration(days: 14)),
      model: data['model']?.toString() ?? '',
      templateVersion: data['templateVersion']?.toString() ?? '',
    );
  }

  final String id;
  final String userId;
  final String ingredientId;
  final String ingredient;
  final String region;
  final String currency;
  final double quantity;
  final String unit;
  final double estimatedPrice;
  final double minPrice;
  final double maxPrice;
  final double confidence;
  final String source;
  final DateTime generatedAt;
  final DateTime expiresAt;
  final String model;
  final String templateVersion;

  bool isFresh([DateTime? now]) {
    final clock = now ?? DateTime.now();
    return source == 'generated_national' &&
        estimatedPrice > 0 &&
        expiresAt.isAfter(clock);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'ingredientId': ingredientId,
      'ingredient': ingredient,
      'region': region,
      'currency': currency,
      'quantity': quantity,
      'unit': unit,
      'estimatedPrice': estimatedPrice,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'confidence': confidence,
      'source': source,
      'generatedAt': Timestamp.fromDate(generatedAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'model': model,
      'templateVersion': templateVersion,
    };
  }

  static double _double(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static DateTime? _dateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
