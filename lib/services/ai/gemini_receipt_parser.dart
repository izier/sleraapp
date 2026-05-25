import 'dart:convert';
import 'dart:io';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
  });

  final String name;
  final double quantity;
  final String unit;
  final double price;

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: json['name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: json['unit']?.toString() ?? 'pcs',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }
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
  GeminiReceiptParser(this._model);
  final GenerativeModel _model;

  static const systemPrompt = '''
You are a precision grocery receipt parser. 
Extract items, quantities, units, and individual prices from the provided image.

RULES:
1. JSON ONLY: Output raw JSON in the specified format.
2. ACCURACY: Do not hallucinate items. If an item name is truncated, try to infer the full logical ingredient name.
3. PRICES: Extract the individual unit price if available, otherwise the total for that line item.
4. CURRENCY: Identify the currency (e.g., IDR, USD, EUR).
5. UNITS: If unit is not visible, use "pcs" as default for counted items, "g" or "ml" if inferred from item type.

SCHEMA:
{
  "storeName": "",
  "items": [
    {"name": "", "quantity": 1.0, "unit": "pcs", "price": 0.0}
  ],
  "total": 0.0,
  "currency": "IDR"
}
''';

  Future<ReceiptData?> parse(File imageFile) async {
    try {
      final imageBytes = await imageFile.readAsBytes();
      final content = [
        Content.multi([
          TextPart(systemPrompt),
          DataPart('image/jpeg', imageBytes),
        ]),
      ];

      final response = await _model.generateContent(content);
      var text = response.text;
      if (text == null || text.trim().isEmpty) return null;

      // Defensive JSON cleaning
      text = text.trim();
      if (text.contains('```')) {
        final match = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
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
