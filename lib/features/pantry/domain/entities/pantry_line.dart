import 'package:equatable/equatable.dart';

import 'unit_family.dart';

/// Read-model: projected pantry belief for one canonical ingredient (Firestore `pantry_lines`).
class PantryLine extends Equatable {
  const PantryLine({
    required this.id,
    required this.householdId,
    required this.canonicalIngredientId,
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
    required this.lastEventAt,
    required this.lastUpdatedAt,
    this.schemaVersion = 1,
  });

  factory PantryLine.fromJson(Map<String, dynamic> map) {
    final qty = map['quantity'] as Map<String, dynamic>? ?? {};
    final exp = map['expiration'] as Map<String, dynamic>? ?? {};
    final loc = map['location'] as Map<String, dynamic>? ?? {};
    final expRaw = exp['expectedDate'] as String?;
    return PantryLine(
      id: map['id'] as String? ?? '',
      householdId: map['householdId'] as String? ?? '',
      canonicalIngredientId: map['canonicalIngredientId'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      quantityValue: (qty['value'] as num?)?.toDouble() ?? 0,
      quantityUnit: qty['unit'] as String? ?? '',
      unitFamily: UnitFamily.fromWire(qty['unitFamily'] as String?),
      quantityConfidence: (map['quantityConfidence'] as num?)?.toDouble() ?? 0,
      identityConfidence: (map['identityConfidence'] as num?)?.toDouble() ?? 0,
      expirationExpected:
          expRaw != null ? DateTime.tryParse(expRaw)?.toLocal() : null,
      expirationConfidence: (exp['confidence'] as num?)?.toDouble() ?? 0,
      expirationSource: exp['source'] as String? ?? '',
      locationType: loc['type'] as String? ?? 'unknown',
      locationLabel: loc['label'] as String?,
      lastEventAt: DateTime.parse(map['lastEventAt'] as String).toLocal(),
      lastUpdatedAt: DateTime.parse(map['lastUpdatedAt'] as String).toLocal(),
      schemaVersion: (map['schemaVersion'] as num?)?.toInt() ?? 1,
    );
  }

  final String id;
  final String householdId;
  final String canonicalIngredientId;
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
  final DateTime lastEventAt;
  final DateTime lastUpdatedAt;
  final int schemaVersion;

  PantryLine copyWith({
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
    DateTime? lastEventAt,
    DateTime? lastUpdatedAt,
  }) {
    return PantryLine(
      id: id,
      householdId: householdId,
      canonicalIngredientId: canonicalIngredientId,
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
      lastEventAt: lastEventAt ?? this.lastEventAt,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      schemaVersion: schemaVersion,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'householdId': householdId,
        'canonicalIngredientId': canonicalIngredientId,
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
        'location': {
          'type': locationType,
          'label': locationLabel,
        },
        'lastEventAt': lastEventAt.toUtc().toIso8601String(),
        'lastUpdatedAt': lastUpdatedAt.toUtc().toIso8601String(),
        'schemaVersion': schemaVersion,
      };

  @override
  List<Object?> get props => [id, lastUpdatedAt];
}
