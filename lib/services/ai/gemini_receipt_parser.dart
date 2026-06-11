// ignore_for_file: experimental_member_use

import 'dart:convert';

import 'dart:typed_data';

import 'package:bumbu/core/utils/logger.dart';
import 'package:firebase_ai/firebase_ai.dart';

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
  GeminiReceiptParser(this._model, this._templateId, this._ai);
  final TemplateGenerativeModel _model;
  final String _templateId;
  final FirebaseAI _ai;

  Future<ReceiptData?> parse(Uint8List imageBytes) async {
    // 1. Try prompt template first
    try {
      final response = await _model.generateContent(
        _templateId,
        inputs: {'imageBytes': imageBytes},
      );
      var text = response.text;
      if (text != null && text.trim().isNotEmpty) {
        final parsed = _parseJsonText(text);
        if (parsed != null) return parsed;
      }
    } catch (e, st) {
      Logger.error(
        'GeminiReceiptParser template failed; using direct fallback',
        e,
        st,
      );
    }

    // 2. Fallback to direct Gemini model if template fails/is missing
    try {
      final fallbackModel = _ai.generativeModel(
        model: 'gemini-2.5-flash-lite',
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

      const prompt = '''
You are BUMBU's Grocery Receipt Intelligence. Extract structured data from the provided receipt image to facilitate pantry tracking and spending analysis.

EXTRACTION LOGIC:
1. ENTITY IDENTIFICATION:
   - storeName: Identify the grocery store/merchant.
   - total: Extract the final transaction amount.
   - currency: Extract the 3-letter currency code (e.g., IDR, USD).
   - date: Extract as YYYY-MM-DD.

2. LINE ITEMS:
   - For each item: name, quantity (float), unit (e.g., kg, pcs), and total price for that line.
   - category: Map to (Produce, Protein, Pantry, Dairy, Frozen, Beverages, Household, Other).

3. CLEANING:
   - Normalize numeric values (remove currency symbols and thousands separators).
   - Ignore non-grocery noise if possible.

FORMATTING: Return ONLY raw JSON matching this format:
{
  "storeName": "Store Name",
  "total": 125000.0,
  "currency": "IDR",
  "items": [
    {
      "name": "Chicken Breast",
      "quantity": 1.0,
      "unit": "kg",
      "price": 85000.0,
      "category": "Protein"
    }
  ]
}
''';

      final response = await fallbackModel.generateContent([
        Content.multi([
          const TextPart(prompt),
          InlineDataPart('image/jpeg', imageBytes),
        ]),
      ]);

      final text = response.text;
      if (text != null && text.trim().isNotEmpty) {
        return _parseJsonText(text);
      }
    } catch (e, st) {
      Logger.error('GeminiReceiptParser fallback failed', e, st);
    }

    return null;
  }

  ReceiptData? _parseJsonText(String text) {
    try {
      var cleanedText = text.trim();
      if (cleanedText.contains('```')) {
        final match = RegExp(
          r'```(?:json)?\s*([\s\S]*?)\s*```',
        ).firstMatch(cleanedText);
        if (match != null) {
          cleanedText = match.group(1)!;
        }
      }

      final Map<String, dynamic> data = json.decode(cleanedText);
      final List itemsRaw = data['items'] ?? [];

      return ReceiptData(
        storeName: data['storeName'],
        total: (data['total'] as num?)?.toDouble() ?? 0.0,
        currency: data['currency'] ?? 'IDR',
        items: itemsRaw.map((e) => ReceiptItem.fromJson(e)).toList(),
      );
    } catch (e, st) {
      Logger.error('GeminiReceiptParser JSON decode failed', e, st);
      return null;
    }
  }
}
