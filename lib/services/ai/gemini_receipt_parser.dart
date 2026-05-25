import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
    this.category = 'Other',
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: json['name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: json['unit']?.toString() ?? 'pcs',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      category: json['category']?.toString() ?? 'Other',
    );
  }

  final String name;
  final double quantity;
  final String unit;
  final double price;
  final String category;
}

class ReceiptData {
  const ReceiptData({
    required this.items,
    required this.total,
    required this.currency,
    this.storeName,
  });

  final List<ReceiptItem> items;
  final double total;
  final String currency;
  final String? storeName;
}

class GeminiReceiptParser {
  GeminiReceiptParser(this._model, this._templateId);
  final TemplateGenerativeModel _model;
  final String _templateId;

  Future<ReceiptData?> parse(Uint8List imageBytes) async {
    try {
      final response = await _model.generateContent(
        _templateId,
        inputs: {
          'imageBytes': imageBytes,
        },
      );
      var text = response.text;
      if (text == null || text.trim().isEmpty) return null;

      // Defensive JSON cleaning
      text = text.trim();
      if (text.contains('```')) {
        final match =
            RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
        if (match != null) {
          text = match.group(1)!;
        }
      }

      final Map<String, dynamic> data = json.decode(text);
      final List itemsRaw = data['items'] ?? [];

      return ReceiptData(
        storeName: data['storeName'],
        total: (data['total'] as num?)?.toDouble() ?? 0.0,
        currency: data['currency'] ?? 'IDR',
        items: itemsRaw.map((e) => ReceiptItem.fromJson(e)).toList(),
      );
    } catch (e) {
      if (kDebugMode) print('GeminiReceiptParser Error: $e');
      return null;
    }
  }
}
