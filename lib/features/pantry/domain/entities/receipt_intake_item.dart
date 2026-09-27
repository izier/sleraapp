import 'package:equatable/equatable.dart';

class ReceiptIntakeLine extends Equatable {
  const ReceiptIntakeLine({
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
    this.category = 'Other',
  });

  factory ReceiptIntakeLine.fromJson(Map<String, dynamic> json) {
    return ReceiptIntakeLine(
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      unit: json['unit'] as String? ?? 'pcs',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] as String? ?? 'Other',
    );
  }

  final String name;
  final double quantity;
  final String unit;
  final double price;
  final String category;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'price': price,
      'category': category,
    };
  }

  @override
  List<Object?> get props => [name, quantity, unit, price, category];
}

class ReceiptIntakeBatch extends Equatable {
  const ReceiptIntakeBatch({
    required this.id,
    required this.householdId,
    required this.senderId,
    required this.channel,
    required this.status,
    required this.storeName,
    required this.total,
    required this.currency,
    required this.itemCount,
    required this.items,
    this.sourceMediaUrl,
    required this.createdAt,
  });

  factory ReceiptIntakeBatch.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final items = rawItems
        .map((e) => ReceiptIntakeLine.fromJson(e as Map<String, dynamic>))
        .toList();

    final createdAtRaw = json['createdAt'];
    DateTime parsedCreatedAt;
    if (createdAtRaw is String) {
      parsedCreatedAt = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    } else if (createdAtRaw != null && createdAtRaw.toString().contains('Timestamp')) {
      // Handles Firestore Timestamp toDate if dynamic
      try {
        parsedCreatedAt = (createdAtRaw as dynamic).toDate() as DateTime;
      } catch (_) {
        parsedCreatedAt = DateTime.now();
      }
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return ReceiptIntakeBatch(
      id: json['id'] as String? ?? '',
      householdId: json['householdId'] as String? ?? '',
      senderId: json['senderId'] as String? ?? '',
      channel: json['channel'] as String? ?? 'generic',
      status: json['status'] as String? ?? 'pending_review',
      storeName: json['storeName'] as String? ?? 'Unknown Store',
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'IDR',
      itemCount: (json['itemCount'] as num?)?.toInt() ?? items.length,
      items: items,
      sourceMediaUrl: json['sourceMediaUrl'] as String?,
      createdAt: parsedCreatedAt,
    );
  }

  final String id;
  final String householdId;
  final String senderId;
  final String channel; // 'whatsapp', 'telegram', 'api'
  final String status; // 'pending_review', 'processed', 'dismissed'
  final String storeName;
  final double total;
  final String currency;
  final int itemCount;
  final List<ReceiptIntakeLine> items;
  final String? sourceMediaUrl;
  final DateTime createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'householdId': householdId,
      'senderId': senderId,
      'channel': channel,
      'status': status,
      'storeName': storeName,
      'total': total,
      'currency': currency,
      'itemCount': itemCount,
      'items': items.map((e) => e.toJson()).toList(),
      'sourceMediaUrl': sourceMediaUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        householdId,
        senderId,
        channel,
        status,
        storeName,
        total,
        currency,
        itemCount,
        items,
        sourceMediaUrl,
        createdAt,
      ];
}
