import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/receipt_intake_item.dart';

void main() {
  group('ReceiptIntakeItem Entity Tests', () {
    test('ReceiptIntakeLine serializes and deserializes cleanly', () {
      final json = {
        'name': 'Bayam Hijau',
        'quantity': 2.0,
        'unit': 'ikat',
        'price': 4500.0,
        'category': 'Produce',
      };

      final line = ReceiptIntakeLine.fromJson(json);
      expect(line.name, 'Bayam Hijau');
      expect(line.quantity, 2.0);
      expect(line.unit, 'ikat');
      expect(line.price, 4500.0);
      expect(line.category, 'Produce');

      final serialized = line.toJson();
      expect(serialized['name'], 'Bayam Hijau');
      expect(serialized['price'], 4500.0);
    });

    test('ReceiptIntakeBatch serializes and deserializes cleanly', () {
      final now = DateTime(2026, 9, 17, 12, 30);
      final json = {
        'id': 'intake_1001',
        'householdId': 'h_main',
        'senderId': '+628123456789',
        'channel': 'whatsapp',
        'status': 'pending_review',
        'storeName': 'Super Indo',
        'total': 135000.0,
        'currency': 'IDR',
        'itemCount': 3,
        'items': [
          {
            'name': 'Beras Pandan',
            'quantity': 5.0,
            'unit': 'kg',
            'price': 75000.0,
            'category': 'Grains',
          },
          {
            'name': 'Telur Ayam',
            'quantity': 10.0,
            'unit': 'butir',
            'price': 28000.0,
            'category': 'Dairy',
          },
          {
            'name': 'Minyak Goreng',
            'quantity': 2.0,
            'unit': 'liter',
            'price': 32000.0,
            'category': 'Pantry',
          },
        ],
        'sourceMediaUrl': 'whatsapp_media://wamid_999',
        'createdAt': now.toIso8601String(),
      };

      final batch = ReceiptIntakeBatch.fromJson(json);
      expect(batch.id, 'intake_1001');
      expect(batch.channel, 'whatsapp');
      expect(batch.storeName, 'Super Indo');
      expect(batch.total, 135000.0);
      expect(batch.itemCount, 3);
      expect(batch.items.length, 3);
      expect(batch.items.first.name, 'Beras Pandan');

      final serialized = batch.toJson();
      expect(serialized['id'], 'intake_1001');
      expect(serialized['items'], isA<List>());
      expect((serialized['items'] as List).length, 3);
    });
  });
}
