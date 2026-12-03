// ignore_for_file: experimental_member_use

import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

enum IngredientPriceKind { exactQuantity, unitPrice }

class IngredientPriceRequest {
  const IngredientPriceRequest({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final String name;
  final double quantity;
  final String unit;

  static String sanitizeIngredientName(String raw) {
    return raw
        .trim()
        .replaceFirst(
          RegExp(
            r'^/\s*\d+(?:[.,/]\d+)?\s*(?:lb|lbs|pounds?|oz|ounces?|cups?|g|gram|kg|ml|l|liter|tbsp|tsp)\b\s*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\(\s*,?\s*'), '(')
        .trim();
  }

  Map<String, dynamic> toPromptMap() {
    final cleanedName = sanitizeIngredientName(name);
    return {
      'ingredient': cleanedName.isEmpty ? name : cleanedName,
      'quantity': quantity,
      'unit': unit.isEmpty ? 'pcs' : unit,
    };
  }
}

class IngredientPriceEstimate {
  const IngredientPriceEstimate({
    required this.name,
    required this.price,
    required this.quantity,
    required this.unit,
    required this.currency,
    this.minPrice,
    this.maxPrice,
    this.confidence = 0.45,
    this.kind = IngredientPriceKind.exactQuantity,
  });

  factory IngredientPriceEstimate.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['estimatedPrice'] ?? json['price'];
    final rawQuantity = json['requestedQuantity'] ?? json['quantity'];
    final price = _safeDouble(rawPrice);
    return IngredientPriceEstimate(
      name: json['ingredient']?.toString() ?? '',
      price: price,
      quantity: _safeDouble(rawQuantity, fallback: 1),
      unit: json['unit']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'IDR',
      minPrice: _safeDouble(
        json['minPrice'] ?? json['minimumPrice'],
        fallback: price,
      ),
      maxPrice: _safeDouble(
        json['maxPrice'] ?? json['maximumPrice'],
        fallback: price,
      ),
      confidence: _safeConfidence(json['confidence']),
      kind: IngredientPriceKind.exactQuantity,
    );
  }

  factory IngredientPriceEstimate.unitPrice({
    required String name,
    required double price,
    required double quantity,
    required String unit,
    required String currency,
  }) {
    return IngredientPriceEstimate(
      name: name,
      price: price,
      quantity: quantity,
      unit: unit,
      currency: currency,
      minPrice: price,
      maxPrice: price,
      confidence: 0.65,
      kind: IngredientPriceKind.unitPrice,
    );
  }

  final String name;
  final double price;
  final double quantity;
  final String unit;
  final String currency;
  final double? minPrice;
  final double? maxPrice;
  final double confidence;
  final IngredientPriceKind kind;
}

class RecipePriceEstimatorService {
  RecipePriceEstimatorService(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  String get templateVersion => _templateId;

  Future<List<IngredientPriceEstimate>> estimatePrices({
    required List<IngredientPriceRequest> ingredients,
    required String location,
    required String currency,
    int? servings,
    String shoppingFrequency = 'Weekly Standard',
  }) async {
    try {
      final response = await _model.generateContent(
        _templateId,
        inputs: {
          'ingredients': json.encode(
            ingredients.map((ingredient) => ingredient.toPromptMap()).toList(),
          ),
          'location': location,
          'currency': currency,
          'servings': (servings ?? '').toString(),
          'shoppingFrequency': shoppingFrequency,
        },
      );

      var text = response.text;
      if (text == null || text.trim().isEmpty) return [];

      text = text.trim();
      if (text.contains('```')) {
        final match = RegExp(
          r'```(?:json)?\s*([\s\S]*?)\s*```',
        ).firstMatch(text);
        if (match != null) {
          text = match.group(1)!;
        }
      }

      final Map<String, dynamic> data = json.decode(text);
      final List pricesRaw = data['prices'] ?? [];

      return pricesRaw
          .map(
            (e) => IngredientPriceEstimate.fromJson(e as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      if (kDebugMode) print('RecipePriceEstimatorService Error: $e');
      return [];
    }
  }
}

double _safeDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double _safeConfidence(dynamic value) {
  if (value is num) return value.toDouble().clamp(0, 1);
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed.clamp(0, 1);
    final normalized = value.toLowerCase().trim();
    if (normalized == 'high') return 0.8;
    if (normalized == 'medium') return 0.55;
    if (normalized == 'low') return 0.3;
  }
  return 0.45;
}
