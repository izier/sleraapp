import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

class IngredientPriceEstimate {
  const IngredientPriceEstimate({
    required this.name,
    required this.price,
    required this.unit,
    required this.currency,
  });

  factory IngredientPriceEstimate.fromJson(Map<String, dynamic> json) {
    return IngredientPriceEstimate(
      name: json['ingredient']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      unit: json['unit']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'IDR',
    );
  }

  final String name;
  final double price;
  final String unit;
  final String currency;
}

class RecipePriceEstimatorService {
  RecipePriceEstimatorService(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  Future<List<IngredientPriceEstimate>> estimatePrices({
    required List<String> ingredients,
    required String location,
    required String currency,
  }) async {
    try {
      final response = await _model.generateContent(
        _templateId,
        inputs: {
          'ingredients': ingredients.join(', '),
          'location': location,
          'currency': currency,
        },
      );

      var text = response.text;
      if (text == null || text.trim().isEmpty) return [];

      text = text.trim();
      if (text.contains('```')) {
        final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
        if (match != null) {
          text = match.group(1)!;
        }
      }

      final Map<String, dynamic> data = json.decode(text);
      final List pricesRaw = data['prices'] ?? [];

      return pricesRaw
          .map((e) => IngredientPriceEstimate.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (kDebugMode) print('RecipePriceEstimatorService Error: $e');
      return [];
    }
  }
}
