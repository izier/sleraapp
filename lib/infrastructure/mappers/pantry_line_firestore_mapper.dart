import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/pantry/domain/entities/unit_family.dart';

abstract final class PantryLineFirestoreMapper {
  static Map<String, dynamic> toFirestore(PantryLine line) {
    return {
      'householdId': line.householdId,
      'ingredientId': line.ingredientId,
      'displayName': line.displayName,
      'quantity': {
        'value': line.quantityValue,
        'unit': line.quantityUnit,
        'unitFamily': line.unitFamily.wireName,
      },
      'quantityConfidence': line.quantityConfidence,
      'identityConfidence': line.identityConfidence,
      'expiration': {
        'expectedDate': line.expirationExpected != null
            ? Timestamp.fromDate(line.expirationExpected!.toUtc())
            : null,
        'confidence': line.expirationConfidence,
        'source': line.expirationSource,
      },
      'location': {'type': line.locationType, 'label': line.locationLabel},
      'category': line.category,
      'storageType': line.storageType,
      'shelfLifeDays': line.shelfLifeDays,
      'lastEventAt': Timestamp.fromDate(line.lastEventAt.toUtc()),
      'lastUpdatedAt': Timestamp.fromDate(line.lastUpdatedAt.toUtc()),
      'status': line.status,
      'schemaVersion': line.schemaVersion,
      'lastPurchasePrice': line.lastPurchasePrice,
      'barcode': line.barcode,
      'currency': line.currency,
    };
  }

  static PantryLine fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final qty = Map<String, dynamic>.from(d['quantity'] as Map? ?? {});
    final exp = Map<String, dynamic>.from(d['expiration'] as Map? ?? {});
    final loc = Map<String, dynamic>.from(d['location'] as Map? ?? {});

    DateTime readTs(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v)?.toLocal() ?? DateTime.now();
      return DateTime.now();
    }

    DateTime? readTsNullable(dynamic v) {
      if (v == null) return null;
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v)?.toLocal();
      return null;
    }

    return PantryLine(
      id: doc.id,
      householdId: d['householdId'] as String? ?? '',
      ingredientId:
          d['ingredientId'] as String? ??
          d['canonicalIngredientId'] as String? ??
          doc.id,
      displayName: d['displayName'] as String? ?? '',
      quantityValue: (qty['value'] as num?)?.toDouble() ?? 0,
      quantityUnit: qty['unit'] as String? ?? '',
      unitFamily: UnitFamily.fromWire(qty['unitFamily'] as String?),
      quantityConfidence: (d['quantityConfidence'] as num?)?.toDouble() ?? 0,
      identityConfidence: (d['identityConfidence'] as num?)?.toDouble() ?? 0,
      expirationExpected: readTsNullable(exp['expectedDate']),
      expirationConfidence: (exp['confidence'] as num?)?.toDouble() ?? 0,
      expirationSource: exp['source'] as String? ?? '',
      locationType: loc['type'] as String? ?? 'unknown',
      locationLabel: loc['label'] as String?,
      category: d['category'] as String? ?? 'Other',
      storageType: d['storageType'] as String? ?? 'Pantry',
      shelfLifeDays: (d['shelfLifeDays'] as num?)?.toInt() ?? 30,
      lastEventAt: readTs(d['lastEventAt']),
      lastUpdatedAt: readTs(d['lastUpdatedAt']),
      status: d['status'] as String?,
      schemaVersion: (d['schemaVersion'] as num?)?.toInt() ?? 1,
      lastPurchasePrice: (d['lastPurchasePrice'] as num?)?.toDouble(),
      barcode: d['barcode'] as String?,
      currency: d['currency'] as String? ?? 'IDR',
    );
  }
}
