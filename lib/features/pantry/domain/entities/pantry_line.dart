import 'package:equatable/equatable.dart';

import 'unit_family.dart';

/// Read-model: projected pantry belief for one ingredient (Firestore `pantry_lines`).
class PantryLine extends Equatable {
  const PantryLine({
    required this.id,
    required this.householdId,
    required this.ingredientId,
    required this.displayName,
    required this.quantityValue,
    required this.quantityUnit,
    required this.unitFamily,
    required this.quantityConfidence,
    required this.identityConfidence,
    this.expirationExpected,
    this.expirationConfidence = 0,
    this.expirationSource = '',
    this.locationType = 'unknown',
    this.locationLabel,
    this.category = 'Other',
    this.storageType = 'Pantry',
    this.shelfLifeDays = 30,
    required this.lastEventAt,
    required this.lastUpdatedAt,
    this.status,
    this.schemaVersion = 1,
    this.lastPurchasePrice,
    this.barcode,
    this.currency = 'IDR',
    this.addedByUserId,
    this.addedByName,
    this.lastModifiedByUserId,
    this.lastModifiedByName,
  });

  factory PantryLine.fromJson(Map<String, dynamic> map) {
    final qty = map['quantity'] as Map<String, dynamic>? ?? {};
    final exp = map['expiration'] as Map<String, dynamic>? ?? {};
    final loc = map['location'] as Map<String, dynamic>? ?? {};
    final expRaw = exp['expectedDate'] as String?;
    return PantryLine(
      id: map['id'] as String? ?? '',
      householdId: map['householdId'] as String? ?? '',
      ingredientId:
          map['ingredientId'] as String? ??
          map['canonicalIngredientId'] as String? ??
          '',
      displayName: map['displayName'] as String? ?? '',
      quantityValue: (qty['value'] as num?)?.toDouble() ?? 0,
      quantityUnit: qty['unit'] as String? ?? '',
      unitFamily: UnitFamily.fromWire(qty['unitFamily'] as String?),
      quantityConfidence: (map['quantityConfidence'] as num?)?.toDouble() ??
          (qty['confidence'] as num?)?.toDouble() ??
          1.0,
      identityConfidence: (map['identityConfidence'] as num?)?.toDouble() ??
          ((map['identity'] as Map?)?['confidence'] as num?)?.toDouble() ??
          1.0,
      expirationExpected: expRaw != null
          ? DateTime.tryParse(expRaw)?.toLocal()
          : null,
      expirationConfidence: (exp['confidence'] as num?)?.toDouble() ?? 0,
      expirationSource: exp['source'] as String? ?? '',
      locationType: loc['type'] as String? ?? 'unknown',
      locationLabel: loc['label'] as String?,
      category: map['category'] as String? ?? 'Other',
      storageType: map['storageType'] as String? ?? 'Pantry',
      shelfLifeDays: (map['shelfLifeDays'] as num?)?.toInt() ?? 30,
      lastEventAt: map['lastEventAt'] != null
          ? DateTime.parse(map['lastEventAt'] as String).toLocal()
          : DateTime.now(),
      lastUpdatedAt: map['lastUpdatedAt'] != null
          ? DateTime.parse(map['lastUpdatedAt'] as String).toLocal()
          : DateTime.now(),
      status: map['status'] as String?,
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ?? 1,
      lastPurchasePrice: (map['lastPurchasePrice'] as num?)?.toDouble(),
      barcode: map['barcode'] as String?,
      currency: map['currency'] as String? ?? 'IDR',
      addedByUserId: map['addedByUserId'] as String?,
      addedByName: map['addedByName'] as String?,
      lastModifiedByUserId: map['lastModifiedByUserId'] as String?,
      lastModifiedByName: map['lastModifiedByName'] as String?,
    );
  }

  final String id;
  final String householdId;
  final String ingredientId;
  final String displayName;
  final double quantityValue;
  final String quantityUnit;
  final UnitFamily unitFamily;
  final double quantityConfidence;
  final double identityConfidence;
  final DateTime? expirationExpected;
  final double expirationConfidence;
  final String expirationSource;
  final String locationType;
  final String? locationLabel;
  final String category;
  final String storageType;
  final int shelfLifeDays;
  final DateTime lastEventAt;
  final DateTime lastUpdatedAt;
  final String? status;
  final int schemaVersion;
  final double? lastPurchasePrice;
  final String? barcode;
  final String currency;
  final String? addedByUserId;
  final String? addedByName;
  final String? lastModifiedByUserId;
  final String? lastModifiedByName;

  double get effectiveConfidence {
    if (quantityValue <= 0) return 0.0;
    if (quantityConfidence < 0.2) return quantityConfidence;

    final now = DateTime.now();
    final ageDays = now.difference(lastUpdatedAt).inHours / 24.0;

    // Non-linear decay: C = C0 * (1 - age/shelfLife)^2
    // If age >= shelfLife, confidence drops to 0.2 (Needs Confirmation)
    if (ageDays >= shelfLifeDays) return 0.2;

    final decayFactor = 1.0 - (ageDays / shelfLifeDays);
    final effective = quantityConfidence * (decayFactor * decayFactor);

    return effective.clamp(0.2, 1.0);
  }

  PantryLine copyWith({
    String? householdId,
    String? displayName,
    double? quantityValue,
    String? quantityUnit,
    UnitFamily? unitFamily,
    double? quantityConfidence,
    double? identityConfidence,
    DateTime? expirationExpected,
    double? expirationConfidence,
    String? expirationSource,
    String? locationType,
    String? locationLabel,
    String? category,
    String? storageType,
    int? shelfLifeDays,
    DateTime? lastEventAt,
    DateTime? lastUpdatedAt,
    String? status,
    double? lastPurchasePrice,
    String? barcode,
    String? currency,
    String? addedByUserId,
    String? addedByName,
    String? lastModifiedByUserId,
    String? lastModifiedByName,
  }) {
    return PantryLine(
      id: id,
      householdId: householdId ?? this.householdId,
      ingredientId: ingredientId,
      displayName: displayName ?? this.displayName,
      quantityValue: quantityValue ?? this.quantityValue,
      quantityUnit: quantityUnit ?? this.quantityUnit,
      unitFamily: unitFamily ?? this.unitFamily,
      quantityConfidence: quantityConfidence ?? this.quantityConfidence,
      identityConfidence: identityConfidence ?? this.identityConfidence,
      expirationExpected: expirationExpected ?? this.expirationExpected,
      expirationConfidence: expirationConfidence ?? this.expirationConfidence,
      expirationSource: expirationSource ?? this.expirationSource,
      locationType: locationType ?? this.locationType,
      locationLabel: locationLabel ?? this.locationLabel,
      category: category ?? this.category,
      storageType: storageType ?? this.storageType,
      shelfLifeDays: shelfLifeDays ?? this.shelfLifeDays,
      lastEventAt: lastEventAt ?? this.lastEventAt,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      status: status ?? this.status,
      schemaVersion: schemaVersion,
      lastPurchasePrice: lastPurchasePrice ?? this.lastPurchasePrice,
      barcode: barcode ?? this.barcode,
      currency: currency ?? this.currency,
      addedByUserId: addedByUserId ?? this.addedByUserId,
      addedByName: addedByName ?? this.addedByName,
      lastModifiedByUserId: lastModifiedByUserId ?? this.lastModifiedByUserId,
      lastModifiedByName: lastModifiedByName ?? this.lastModifiedByName,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'householdId': householdId,
    'ingredientId': ingredientId,
    'displayName': displayName,
    'quantity': {
      'value': quantityValue,
      'unit': quantityUnit,
      'unitFamily': unitFamily.wireName,
    },
    'quantityConfidence': quantityConfidence,
    'identityConfidence': identityConfidence,
    'expiration': {
      'expectedDate': expirationExpected?.toUtc().toIso8601String(),
      'confidence': expirationConfidence,
      'source': expirationSource,
    },
    'location': {'type': locationType, 'label': locationLabel},
    'category': category,
    'storageType': storageType,
    'shelfLifeDays': shelfLifeDays,
    'lastEventAt': lastEventAt.toUtc().toIso8601String(),
    'lastUpdatedAt': lastUpdatedAt.toUtc().toIso8601String(),
    'status': status,
    'schemaVersion': schemaVersion,
    'lastPurchasePrice': lastPurchasePrice,
    'barcode': barcode,
    'currency': currency,
    if (addedByUserId != null) 'addedByUserId': addedByUserId,
    if (addedByName != null) 'addedByName': addedByName,
    if (lastModifiedByUserId != null) 'lastModifiedByUserId': lastModifiedByUserId,
    if (lastModifiedByName != null) 'lastModifiedByName': lastModifiedByName,
  };

  @override
  List<Object?> get props => [id, lastUpdatedAt];
}
