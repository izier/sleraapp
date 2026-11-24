// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:convert';

import 'dart:typed_data';

import 'package:slera/core/utils/logger.dart';
import 'package:firebase_ai/firebase_ai.dart';

import 'ai_model_router.dart';

class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
    this.category = 'Other',
    this.rawLine = '',
    this.confidence = 0,
    this.needsReview = false,
    this.reviewReasons = const [],
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString().trim() ?? '';
    final rawLine =
        json['rawLine']?.toString().trim() ??
        json['observedLine']?.toString().trim() ??
        json['sourceLine']?.toString().trim() ??
        '';
    final quantity = GeminiReceiptParser._double(json['quantity'], fallback: 0);
    final unit = json['unit']?.toString().trim() ?? '';
    final price = GeminiReceiptParser._double(json['price'], fallback: 0);
    final category = GeminiReceiptParser._normalizeCategory(
      json['category']?.toString() ?? '',
    );
    final confidence = GeminiReceiptParser._double(
      json['confidence'],
      fallback: 0,
    );
    final reviewReasons = GeminiReceiptParser._stringList(
      json['reviewReasons'],
    );

    return ReceiptItem(
      name: name,
      quantity: quantity,
      unit: unit,
      price: price,
      category: category,
      rawLine: rawLine,
      confidence: confidence.clamp(0, 1).toDouble(),
      needsReview: json['needsReview'] == true,
      reviewReasons: reviewReasons,
    );
  }

  final String name;
  final double quantity;
  final String unit;
  final double price;
  final String category;
  final String rawLine;
  final double confidence;
  final bool needsReview;
  final List<String> reviewReasons;

  ReceiptItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    double? price,
    String? category,
    String? rawLine,
    double? confidence,
    bool? needsReview,
    List<String>? reviewReasons,
  }) {
    return ReceiptItem(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      category: category ?? this.category,
      rawLine: rawLine ?? this.rawLine,
      confidence: confidence ?? this.confidence,
      needsReview: needsReview ?? this.needsReview,
      reviewReasons: reviewReasons ?? this.reviewReasons,
    );
  }
}

class ReceiptData {
  const ReceiptData({
    required this.items,
    required this.total,
    required this.currency,
    this.storeName,
    this.date,
    this.subtotal = 0,
    this.tax = 0,
    this.validationWarnings = const [],
  });

  final List<ReceiptItem> items;
  final double total;
  final String currency;
  final String? storeName;
  final String? date;
  final double subtotal;
  final double tax;
  final List<String> validationWarnings;

  int get reviewItemCount => items.where((item) => item.needsReview).length;
}

class GeminiReceiptParser {
  GeminiReceiptParser(
    this._model,
    this._templateId,
    this._ai, {
    AiModelRouter? modelRouter,
  }) : _modelRouter = modelRouter ?? AiModelRouter();

  final TemplateGenerativeModel _model;
  final String _templateId;
  final FirebaseAI _ai;
  final AiModelRouter _modelRouter;

  static const parseTimeout = Duration(seconds: 45);
  static const modelAttemptTimeout = Duration(seconds: 24);

  Future<ReceiptData?> parse(
    Uint8List imageBytes, {
    String fallbackCurrency = 'USD',
  }) {
    final normalizedCurrency = fallbackCurrency.trim().isNotEmpty
        ? fallbackCurrency.trim().toUpperCase()
        : 'USD';
    return _parseInternal(
      imageBytes,
      fallbackCurrency: normalizedCurrency,
    ).timeout(parseTimeout);
  }

  /// Parses cleaned on-device OCR text into structured global receipt data.
  Future<ReceiptData?> parseFromOcrText(
    String ocrText, {
    String fallbackCurrency = 'USD',
  }) async {
    final cleanedText = ocrText.trim();
    if (cleanedText.isEmpty) return null;
    final normalizedCurrency = fallbackCurrency.trim().isNotEmpty
        ? fallbackCurrency.trim().toUpperCase()
        : 'USD';

    try {
      return await _modelRouter.runWithFallback<ReceiptData?>(
        AiModelTask.fast,
        (modelName) async {
          final textModel = _ai.generativeModel(
            model: modelName,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
            ),
          );
          final prompt =
              '''
You are a universal multilingual grocery receipt parser supporting receipts from any country (USA, UK, EU, Indonesia, Japan, Korea, Australia, India, Mexico, etc.).
Parse the following OCR text extracted from a grocery receipt. Fix obvious OCR typos in product names, normalize decimal separators accurately for the detected country/currency (e.g. "39.200" with IDR = 39200, "4.99" with USD/GBP/EUR = 4.99), and ignore subtotal, total summary, tax breakdown, payment, card, cash, change, and loyalty footer lines.
Return strictly valid JSON matching this schema:
{
  "storeName": "Store Name or null",
  "total": 45.20,
  "currency": "3-letter ISO-4217 currency code inferred from receipt symbols/tax/store (e.g. USD, IDR, GBP, EUR, JPY, KRW, AUD, CAD, INR, MXN), or $normalizedCurrency",
  "date": "YYYY-MM-DD or null",
  "subtotal": 42.00,
  "tax": 3.20,
  "items": [
    {
      "name": "Clean Ingredient or Product Name",
      "quantity": 1.0,
      "unit": "unit like pcs, kg, g, L, ml, oz, lb, pack",
      "price": 12.50,
      "category": "Produce, Protein, Pantry, Dairy, Frozen, Beverages, Household, or Other",
      "rawLine": "EXACT LINE FROM RECEIPT",
      "confidence": 0.90,
      "needsReview": false,
      "reviewReasons": []
    }
  ]
}

OCR TEXT:
$cleanedText
''';
          final response = await textModel
              .generateContent([Content.text(prompt)])
              .timeout(modelAttemptTimeout);
          final text = response.text;
          if (text == null || text.trim().isEmpty) {
            throw const FormatException('Empty response from OCR text parser');
          }
          final parsed = _parseJsonText(
            text,
            fallbackCurrency: normalizedCurrency,
          );
          if (parsed == null) {
            throw const FormatException('Invalid JSON from OCR text parser');
          }
          return parsed;
        },
      );
    } catch (e, st) {
      Logger.error('GeminiReceiptParser OCR text parse failed: $e', e, st);
      return null;
    }
  }

  Future<ReceiptData?> _parseInternal(
    Uint8List imageBytes, {
    required String fallbackCurrency,
  }) async {
    // 1. Try prompt template first
    try {
      final response = await _model
          .generateContent(_templateId, inputs: {'imageBytes': imageBytes})
          .timeout(modelAttemptTimeout);
      final text = response.text;
      if (text != null && text.trim().isNotEmpty) {
        final parsed = _parseJsonText(
          text,
          fallbackCurrency: fallbackCurrency,
        );
        if (parsed != null) return parsed;
      }
    } catch (e, st) {
      Logger.error(
        'GeminiReceiptParser template failed; using direct fallback',
        e,
        st,
      );
    }

    // 2. Fallback to direct Gemini model via Remote Config router if template fails/is missing
    try {
      final prompt = '''
You are SLERA's Grocery Receipt Intelligence. Extract structured data from the provided receipt image (any country or language) to facilitate pantry tracking and spending analysis.
Be conservative. Only extract grocery line items that are visibly present on the receipt image. Do not infer, complete, translate, or add items that are not directly supported by a visible receipt line.

EXTRACTION LOGIC:
1. ENTITY IDENTIFICATION:
   - storeName: Identify the grocery store/merchant.
   - total: Extract the final transaction amount.
   - currency: Extract the 3-letter ISO-4217 currency code inferred from symbols/tax/store (e.g., USD, IDR, GBP, EUR, JPY, KRW, AUD, CAD, INR, MXN), or $fallbackCurrency.
   - date: Extract as YYYY-MM-DD.

2. LINE ITEMS:
   - For each item: name, quantity (float), unit (e.g., kg, g, L, ml, oz, lb, pcs), and total price for that line.
   - Include rawLine with the exact visible receipt text supporting the item.
   - If quantity, unit, or price is missing/unclear, use 0 or an empty string and set needsReview=true.
   - Set confidence from 0.0 to 1.0 based only on visual certainty.
   - category: Map to (Produce, Protein, Pantry, Dairy, Frozen, Beverages, Household, Other).

3. CLEANING:
   - Normalize numeric values (handle region-specific decimal vs thousands separators cleanly).
   - Ignore subtotal, total, tax, discount, payment, card, cash, change, service, and loyalty rows.

FORMATTING: Return ONLY raw JSON matching this format:
{
  "storeName": "Store Name",
  "total": 45.20,
  "currency": "$fallbackCurrency",
  "date": "YYYY-MM-DD or null",
  "subtotal": 42.00,
  "tax": 3.20,
  "items": [
    {
      "name": "Chicken Breast",
      "quantity": 1.0,
      "unit": "kg",
      "price": 12.50,
      "category": "Protein",
      "rawLine": "CHICKEN BREAST 1.000 KG 12.50",
      "confidence": 0.92,
      "needsReview": false,
      "reviewReasons": []
    }
  ]
}
''';

      return await _modelRouter.runWithFallback<ReceiptData?>(
        AiModelTask.balanced,
        (modelName) async {
          final fallbackModel = _ai.generativeModel(
            model: modelName,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
            ),
          );

          final response = await fallbackModel
              .generateContent([
                Content.multi([
                  TextPart(prompt),
                  InlineDataPart('image/jpeg', imageBytes),
                ]),
              ])
              .timeout(modelAttemptTimeout);

          final text = response.text;
          if (text == null || text.trim().isEmpty) {
            throw const FormatException('Empty response from receipt parser');
          }
          final parsed = _parseJsonText(
            text,
            fallbackCurrency: fallbackCurrency,
          );
          if (parsed == null) {
            throw const FormatException('Invalid JSON from receipt parser');
          }
          return parsed;
        },
      );
    } catch (e, st) {
      Logger.error('GeminiReceiptParser fallback failed', e, st);
    }

    return null;
  }

  static ReceiptData? parseJsonForTesting(
    String text, {
    String fallbackCurrency = 'USD',
  }) =>
      _parseJsonText(text, fallbackCurrency: fallbackCurrency);

  static ReceiptData? _parseJsonText(
    String text, {
    String fallbackCurrency = 'USD',
  }) {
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
      final currency = data['currency']?.toString().trim().toUpperCase();
      final items = itemsRaw
          .whereType<Map>()
          .map((e) => ReceiptItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      return _validateReceiptData(
        ReceiptData(
          storeName: data['storeName']?.toString(),
          total: _double(data['total'], fallback: 0),
          subtotal: _double(data['subtotal'], fallback: 0),
          tax: _double(data['tax'], fallback: 0),
          currency: currency?.trim().isNotEmpty == true
              ? currency!.trim().toUpperCase()
              : (fallbackCurrency.trim().isNotEmpty
                    ? fallbackCurrency.trim().toUpperCase()
                    : 'USD'),
          date: data['date']?.toString(),
          items: items,
        ),
      );
    } catch (e, st) {
      Logger.error('GeminiReceiptParser JSON decode failed', e, st);
      return null;
    }
  }

  static ReceiptData _validateReceiptData(ReceiptData data) {
    final warnings = <String>[];
    final validatedItems = <ReceiptItem>[];

    for (final item in data.items) {
      final reasons = <String>[...item.reviewReasons];
      final normalizedName = item.name.trim();
      if (normalizedName.isEmpty) {
        reasons.add('missing_name');
      }
      if (_looksLikeNonItemRow(normalizedName) ||
          _looksLikeNonItemRow(item.rawLine)) {
        continue;
      }
      if (item.quantity <= 0) reasons.add('missing_quantity');
      if (item.unit.trim().isEmpty) reasons.add('missing_unit');
      if (item.price <= 0) reasons.add('missing_price');
      if (item.confidence > 0 && item.confidence < 0.55) {
        reasons.add('low_confidence');
      }
      if (!_nameIsSupportedByRawLine(normalizedName, item.rawLine)) {
        reasons.add('not_supported_by_raw_line');
      }

      if (normalizedName.isEmpty) continue;

      validatedItems.add(
        item.copyWith(
          name: normalizedName,
          quantity: item.quantity <= 0 ? 0 : item.quantity,
          unit: item.unit.trim().isEmpty ? 'pcs' : item.unit.trim(),
          price: item.price <= 0 ? 0 : item.price,
          category: _normalizeCategory(item.category),
          confidence: item.confidence <= 0 ? 0.5 : item.confidence,
          needsReview: item.needsReview || reasons.isNotEmpty,
          reviewReasons: reasons.toSet().toList(growable: false),
        ),
      );
    }

    final pricedItemsTotal = validatedItems.fold<double>(
      0,
      (sum, item) => sum + (item.price > 0 ? item.price : 0),
    );
    if (data.total > 0 && pricedItemsTotal > 0) {
      final delta = (pricedItemsTotal - data.total).abs();
      final allowedDelta = data.total * 0.08 < 500 ? 500 : data.total * 0.08;
      if (delta > allowedDelta) {
        warnings.add('line_total_mismatch');
      }
    }

    final hasSubtotalTax = data.subtotal > 0 && data.tax > 0 && data.total > 0;
    if (hasSubtotalTax) {
      final expected = data.subtotal + data.tax;
      final delta = (expected - data.total).abs();
      final allowedDelta = data.total * 0.03 < 200 ? 200 : data.total * 0.03;
      if (delta > allowedDelta) {
        warnings.add('subtotal_tax_total_mismatch');
      }
    }

    final reviewAll = warnings.contains('line_total_mismatch');
    return ReceiptData(
      storeName: data.storeName,
      total: data.total,
      subtotal: data.subtotal,
      tax: data.tax,
      currency: data.currency,
      date: data.date,
      validationWarnings: warnings,
      items: reviewAll
          ? validatedItems
                .map(
                  (item) => item.copyWith(
                    needsReview: true,
                    reviewReasons: {
                      ...item.reviewReasons,
                      'receipt_total_mismatch',
                    }.toList(growable: false),
                  ),
                )
                .toList(growable: false)
          : validatedItems,
    );
  }

  static bool _looksLikeNonItemRow(String value) {
    final lower = value.toLowerCase().trim();
    if (lower.isEmpty) return false;
    return RegExp(
      r'\b(sub\s*total|subtotal|total|tax|ppn|vat|discount|diskon|cash|card|debit|credit|change|kembali|payment|bayar|service|admin|loyalty|points?)\b',
      caseSensitive: false,
    ).hasMatch(lower);
  }

  static bool _nameIsSupportedByRawLine(String name, String rawLine) {
    final raw = _normalizeEvidenceText(rawLine);
    if (raw.isEmpty) return true;
    final tokens = _normalizeEvidenceText(
      name,
    ).split(' ').where((token) => token.length >= 3).toList();
    if (tokens.isEmpty) return true;
    final matched = tokens.where(raw.contains).length;
    return matched >= 1 || matched >= (tokens.length / 2).ceil();
  }

  static String _normalizeEvidenceText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _normalizeCategory(String value) {
    const allowed = {
      'Produce',
      'Protein',
      'Pantry',
      'Dairy',
      'Frozen',
      'Beverages',
      'Household',
      'Other',
    };
    final match = allowed.firstWhere(
      (category) => category.toLowerCase() == value.toLowerCase().trim(),
      orElse: () => 'Other',
    );
    return match;
  }

  static double _double(dynamic value, {required double fallback}) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final normalized = value
          .replaceAll(RegExp(r'[^0-9,\.\-]'), '')
          .replaceAll(',', '');
      return double.tryParse(normalized) ?? fallback;
    }
    return fallback;
  }

  static List<String> _stringList(dynamic value) {
    if (value is Iterable) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    return const [];
  }
}
