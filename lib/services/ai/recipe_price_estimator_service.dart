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

  Map<String, dynamic> toPromptMap() {
    return {
      'ingredient': name,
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
    this.kind = IngredientPriceKind.exactQuantity,
  });

  factory IngredientPriceEstimate.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['estimatedPrice'] ?? json['price'];
    final rawQuantity = json['requestedQuantity'] ?? json['quantity'];
    return IngredientPriceEstimate(
      name: json['ingredient']?.toString() ?? '',
      price: rawPrice is num ? rawPrice.toDouble() : 0.0,
      quantity: rawQuantity is num ? rawQuantity.toDouble() : 1.0,
      unit: json['unit']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'IDR',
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
      kind: IngredientPriceKind.unitPrice,
    );
  }

  final String name;
  final double price;
  final double quantity;
  final String unit;
  final String currency;
  final IngredientPriceKind kind;
}

class RecipePriceEstimatorService {
  RecipePriceEstimatorService(this._model, this._templateId);

  final TemplateGenerativeModel _model;
  final String _templateId;

  Future<List<IngredientPriceEstimate>> estimatePrices({
    required List<IngredientPriceRequest> ingredients,
    required String location,
    required String currency,
    int? servings,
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
