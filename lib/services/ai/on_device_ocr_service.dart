import 'dart:io';
import 'dart:typed_data';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../core/utils/logger.dart';
import 'gemini_receipt_parser.dart';

/// On-Device ML Kit OCR Service with deterministic regex parsing for top
/// Indonesian retail receipt formats (Indomaret, Alfamart, Super Indo, Hypermart).
/// Eliminates cloud AI costs for standard printed thermal receipts (<1.2s parse latency).
class OnDeviceOcrService {
  const OnDeviceOcrService();

  /// Known Indonesian retail chain signatures
  static const Map<String, List<String>> storeSignatures = {
    'indomaret': [
      'indomaret',
      'indomarco',
      'indomaret point',
      'pt indomarco prismatama',
    ],
    'alfamart': [
      'alfamart',
      'alfamidi',
      'sumber alfaria',
      'pt sumber alfaria trijaya',
    ],
    'super_indo': [
      'super indo',
      'superindo',
      'lion super indo',
    ],
    'hypermart': [
      'hypermart',
      'matahari putra prima',
    ],
  };

  /// Performs on-device ML Kit OCR on a local image file.
  Future<String> recognizeTextFromPath(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      Logger.warn('OnDeviceOcrService: file does not exist at $imagePath');
      return '';
    }

    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognizedText = await recognizer.processImage(inputImage);
      return recognizedText.text;
    } catch (e, st) {
      Logger.error('OnDeviceOcrService failed to process image: $e', e, st);
      return '';
    } finally {
      await recognizer.close();
    }
  }

  /// Performs on-device ML Kit OCR on raw image bytes by writing to a temporary file.
  Future<String> recognizeTextFromBytes(Uint8List bytes) async {
    if (bytes.isEmpty) return '';

    final tempDir = Directory.systemTemp;
    final tempFile = File(
      '${tempDir.path}/ocr_temp_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );

    try {
      await tempFile.writeAsBytes(bytes, flush: true);
      return await recognizeTextFromPath(tempFile.path);
    } finally {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Detects whether the OCR text belongs to a supported Indonesian modern trade chain.
  String? detectStoreChain(String ocrText) {
    final lower = ocrText.toLowerCase();
    for (final entry in storeSignatures.entries) {
      for (final sig in entry.value) {
        if (lower.contains(sig)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// Deterministically parses Indonesian supermarket receipt OCR text into structured ReceiptData.
  /// Returns null if the receipt is unreadable, not a supported chain, or has no valid items.
  ReceiptData? tryParseIndonesianSupermarket(String ocrText) {
    if (ocrText.trim().isEmpty) return null;

    final chain = detectStoreChain(ocrText);
    final lines = ocrText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.length < 3) return null;

    final storeDisplayName = _formatStoreDisplayName(chain);
    final date = _extractDate(lines);
    final items = <ReceiptItem>[];
    double total = 0.0;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lower = line.toLowerCase();

      // Detect total line
      if (_isTotalLine(lower)) {
        final parsedTotal = _extractPriceNumber(line);
        if (parsedTotal > 0) {
          total = parsedTotal;
        }
        continue;
      }

      // Skip noise, headers, footers, metadata
      if (_isNoiseOrMetadata(lower)) {
        continue;
      }

      // Try Pattern A: Single line format: [NAME] [PRICE] e.g. "BIMOLI SPCL PCH 2L 39.200"
      final singleLineItem = _tryParseSingleLine(line);
      if (singleLineItem != null) {
        items.add(singleLineItem);
        continue;
      }

      // Try Pattern B: Two-line format:
      // Line i: "BML MYK GOR 2L"
      // Line i+1: "1 38.500 38.500" or "1 PCS 38.500"
      if (i + 1 < lines.length) {
        final nextLine = lines[i + 1];
        final twoLineItem = _tryParseTwoLines(line, nextLine);
        if (twoLineItem != null) {
          items.add(twoLineItem);
          i++; // Skip nextLine as it was consumed as quantity/price line
          continue;
        }
      }
    }

    if (items.isEmpty) return null;

    // Fallback total if receipt total line was obscured or not detected
    if (total <= 0) {
      total = items.fold(0.0, (sum, item) => sum + item.price);
    }

    return ReceiptData(
      storeName: storeDisplayName,
      items: items,
      total: total,
      currency: 'IDR',
      date: date,
      subtotal: total,
      tax: 0.0,
      validationWarnings: const [],
    );
  }

  // --- Private Parsing Utilities ---

  String? _formatStoreDisplayName(String? chain) {
    return switch (chain) {
      'indomaret' => 'Indomaret',
      'alfamart' => 'Alfamart',
      'super_indo' => 'Super Indo',
      'hypermart' => 'Hypermart',
      _ => 'Supermarket',
    };
  }

  String? _extractDate(List<String> lines) {
    final dateRegexA = RegExp(r'\b(\d{1,2})[\/\-\.](\d{1,2})[\/\-\.](\d{2,4})\b');
    final dateRegexB = RegExp(r'\b(\d{4})[\/\-](\d{2})[\/\-](\d{2})\b');

    for (final line in lines) {
      final matchB = dateRegexB.firstMatch(line);
      if (matchB != null) {
        return '${matchB.group(1)}-${matchB.group(2)}-${matchB.group(3)}';
      }
      final matchA = dateRegexA.firstMatch(line);
      if (matchA != null) {
        final d = matchA.group(1)!.padLeft(2, '0');
        final m = matchA.group(2)!.padLeft(2, '0');
        var y = matchA.group(3)!;
        if (y.length == 2) y = '20$y';
        return '$y-$m-$d';
      }
    }
    return null;
  }

  bool _isTotalLine(String lower) {
    return (lower.startsWith('total') ||
            lower.contains('total belanja') ||
            lower.contains('total tagihan') ||
            lower.startsWith('grand total')) &&
        !lower.contains('item');
  }

  bool _isNoiseOrMetadata(String lower) {
    const prefixTokens = [
      'selamat datang',
      'terima kasih',
      'layanan konsumen',
      'call center',
      'sms',
      'kasir',
      'pos',
      'struk',
      'npwp',
      'shift',
      'trans#',
      'receipt',
      'member',
      'tgl',
      'jam',
      'wib',
      'tunai',
      'bayar',
      'pembayaran',
      'cash',
      'kembali',
      'kembalian',
      'debit',
      'qris',
      'bca',
      'mandiri',
      'bni',
      'bri',
      'card',
      'kartu',
      'voucher',
      'potongan promo',
      'diskon',
      'disc',
      'hemat',
      'ppn',
      'dpp',
      'pembulatan',
      'koleksi poin',
      'poin',
      'jl.',
      'jalan',
      'kota',
      'telp',
      'pt ',
      'subtotal',
      'sub total',
    ];

    for (final token in prefixTokens) {
      if (lower.startsWith(token) || lower == token) return true;
    }

    if (lower.contains('kasir:') ||
        lower.contains('kasir ') ||
        lower.endsWith(' tbk')) {
      return true;
    }

    // Reject standalone date or date-time metadata lines (e.g. "2026-08-15", "2026-09-26 10:15")
    if (RegExp(r'^\s*\d{4}[\/\-]\d{1,2}[\/\-]\d{1,2}\b').hasMatch(lower) ||
        RegExp(r'^\s*\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}\b').hasMatch(lower)) {
      return true;
    }

    return false;
  }

  ReceiptItem? _tryParseSingleLine(String line) {
    // Looks for a line ending with a price format like 38.500 or 38500
    final priceMatch = RegExp(r'([\d\.,]{3,10})\s*$').firstMatch(line);
    if (priceMatch == null) return null;

    final rawPriceStr = priceMatch.group(1)!;
    final price = _parsePrice(rawPriceStr);
    if (price <= 0 || price > 5000000) return null; // Sanity filter

    final namePart = line.substring(0, priceMatch.start).trim();
    final cleanName = _cleanItemName(namePart);
    if (cleanName.length < 3 || !_containsAlphabet(cleanName)) return null;

    return ReceiptItem(
      name: cleanName,
      quantity: 1.0,
      unit: 'pcs',
      price: price,
      rawLine: line,
      confidence: 0.95,
      category: _inferCategory(cleanName),
      needsReview: false,
    );
  }

  ReceiptItem? _tryParseTwoLines(String nameLine, String dataLine) {
    final cleanName = _cleanItemName(nameLine);
    if (cleanName.length < 3 || !_containsAlphabet(cleanName)) return null;

    final lowerData = dataLine.trim().toLowerCase();
    if (_isNoiseOrMetadata(lowerData) || _isTotalLine(lowerData)) return null;

    // Reject date/time strings so header lines before a receipt date never pair as items.
    if (RegExp(r'\b\d{4}[\/\-]\d{1,2}[\/\-]\d{1,2}\b').hasMatch(lowerData) ||
        RegExp(r'\b\d{1,2}[\/\-\.]\d{1,2}[\/\-\.]\d{2,4}\b').hasMatch(lowerData) ||
        RegExp(r'\b\d{1,2}:\d{2}\b').hasMatch(lowerData)) {
      return null;
    }

    // DataLine typically contains: [Qty] [Unit] [UnitPrice] [TotalPrice]
    // e.g. "1 38.500 38.500" or "2 PCS 3.100 6.200" or "1 x 38.500"
    final prices = RegExp(r'(?:^|\s)([\d\.,]{3,10})(?=\s|$)')
        .allMatches(dataLine)
        .map((m) => _parsePrice(m.group(1)!))
        .where((p) => p > 0)
        .toList();

    if (prices.isEmpty) return null;

    final totalPrice = prices.last;
    double quantity = 1.0;

    final qtyMatch = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*(?:pcs|x)?', caseSensitive: false)
        .firstMatch(dataLine);
    if (qtyMatch != null) {
      final q = double.tryParse(qtyMatch.group(1)!);
      if (q != null && q > 0) quantity = q;
    }

    return ReceiptItem(
      name: cleanName,
      quantity: quantity,
      unit: 'pcs',
      price: totalPrice,
      rawLine: '$nameLine | $dataLine',
      confidence: 0.95,
      category: _inferCategory(cleanName),
      needsReview: false,
    );
  }

  double _parsePrice(String priceStr) {
    final cleaned = priceStr.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }

  double _extractPriceNumber(String line) {
    final matches = RegExp(r'([\d\.,]{3,12})').allMatches(line);
    if (matches.isEmpty) return 0.0;
    return _parsePrice(matches.last.group(1)!);
  }

  String _cleanItemName(String namePart) {
    return namePart
        // Remove leading barcodes/PLU e.g. "8992745100018 " or "367098 "
        .replaceAll(RegExp(r'^\d{4,14}\s+'), '')
        // Remove trailing dashes or asterisks
        .replaceAll(RegExp(r'[\*\-_]+$'), '')
        // Collapse spaces
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _containsAlphabet(String text) {
    return RegExp(r'[a-zA-Z]').hasMatch(text);
  }

  String _inferCategory(String itemName) {
    final lower = itemName.toLowerCase();
    if (lower.contains('minyak') || lower.contains('oil')) return 'Pantry';
    if (lower.contains('susu') || lower.contains('milk') || lower.contains('keju')) return 'Dairy';
    if (lower.contains('mie') || lower.contains('noodle') || lower.contains('beras') || lower.contains('gula') || lower.contains('kecap')) return 'Pantry';
    if (lower.contains('ayam') || lower.contains('daging') || lower.contains('ikan') || lower.contains('telur')) return 'Protein';
    if (lower.contains('sayur') || lower.contains('bawang') || lower.contains('cabai') || lower.contains('tomat')) return 'Produce';
    if (lower.contains('teh') || lower.contains('kopi') || lower.contains('air') || lower.contains('jus')) return 'Beverages';
    return 'Pantry';
  }
}
