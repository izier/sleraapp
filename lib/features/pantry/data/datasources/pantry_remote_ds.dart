import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/firestore_constants.dart';
import '../../domain/entities/pantry_event_types.dart';
import '../../domain/entities/pantry_line.dart';
import '../../domain/entities/pantry_write_exception.dart';
import '../../domain/entities/unit_family.dart';
import '../../domain/services/pantry_ingredient.dart';
import '../../domain/services/pantry_projection_service.dart';
import '../../domain/services/pantry_quick_parser.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../mappers/pantry_line_firestore_mapper.dart';

/// Remote pantry: `households/{householdId}/pantry_lines` + `households/{householdId}/pantry_events`.
class PantryRemoteDataSource {
  PantryRemoteDataSource(this._firestore, this._projection);

  final FirebaseFirestore _firestore;
  final PantryProjectionService _projection;

  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> _lines(String householdId) =>
      _firestore
          .collection('households')
          .doc(householdId)
          .collection(FirestoreConstants.pantryLines);

  CollectionReference<Map<String, dynamic>> _events(String householdId) =>
      _firestore
          .collection('households')
          .doc(householdId)
          .collection(FirestoreConstants.pantryEvents);

  Stream<List<PantryLine>> watchLines(String householdId) {
    return _lines(householdId)
        .orderBy('lastUpdatedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(PantryLineFirestoreMapper.fromDoc).toList());
  }

  Future<PantryLine?> fetchLine(String householdId, String lineDocId) async {
    final doc = await _lines(householdId).doc(lineDocId).get();
    if (!doc.exists) return null;
    return PantryLineFirestoreMapper.fromDoc(doc);
  }

  Future<void> appendSmartParseAdd({
    required String userId,
    required String householdId,
    required String actorUserId,
    required PantryQuickDraft draft,
    double? status,
    String? category,
    String? storageType,
    int? shelfLifeDays,
    String? locationLabel,
    double? price,
    String? currency,
    String? city,
    String? district,
    String? subdistrict,
    String? barcode,
    String? storeName,
    String? storeType,
  }) async {
    final now = DateTime.now();
    final ingredientId = PantryIngredientIds.localFromDisplayName(draft.name);

    if (ingredientId.isEmpty || ingredientId == 'unknown_ingredient') {
      if (kDebugMode) {
        print(
          '[PantryRemoteDataSource] Invalid ingredientId: $ingredientId for ${draft.name}',
        );
      }
    }

    // Ensure householdId is valid (fallback for race conditions)
    var activeHouseholdId = householdId;
    if (activeHouseholdId.isEmpty) {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      activeHouseholdId =
          userDoc.data()?['currentHouseholdId']?.toString() ?? '';

      if (activeHouseholdId.isEmpty) {
        activeHouseholdId = 'private_$userId';
      }
    }

    if (price != null) {
      // Submit a private contribution; the backend validates it before any
      // aggregate regional price index is updated.
      unawaited(() async {
        try {
          final prefDoc = await _firestore
              .collection('preferences')
              .doc(userId)
              .get();
          String region = 'Indonesia';
          String currencyCode = currency ?? 'IDR';
          if (prefDoc.exists) {
            region = prefDoc.data()?['region']?.toString() ?? 'Indonesia';
            currencyCode =
                prefDoc.data()?['currency']?.toString() ?? currencyCode;
          }

          final ingredientId = PantryIngredientIds.localFromDisplayName(
            draft.name,
          );
          final rawUnit = draft.unit.isNotEmpty ? draft.unit : 'pcs';
          final qty = draft.amount > 0 ? draft.amount : 1.0;
          final unitPrice = price / qty;
          final normalized = UnitConverter.normalize(qty, rawUnit);
          final unitFam = UnitConverter.unitFamily(rawUnit) ?? 'count';
          final canonicalUnit = unitFam == 'mass'
              ? 'kg'
              : unitFam == 'volume'
                  ? 'l'
                  : 'pcs';
          final canonicalQuantity = normalized.unit == 'g' || normalized.unit == 'ml'
              ? normalized.quantity / 1000.0
              : normalized.quantity;
          final baseUnitPrice = canonicalQuantity > 0
              ? price / canonicalQuantity
              : unitPrice;

          await _firestore.collection('ingredient_price_contributions').add({
            'ingredientId': ingredientId,
            'ingredient': draft.name,
            'region': region,
            'city': city,
            'district': district,
            'subdistrict': subdistrict,
            'price': price,
            'quantity': qty,
            'unit': rawUnit,
            'unitPrice': unitPrice,
            'baseUnit': canonicalUnit,
            'baseQuantity': canonicalQuantity,
            'baseUnitPrice': baseUnitPrice,
            'unitFamily': unitFam,
            'currency': currencyCode,
            'storeType': storeType ?? 'unknown',
            'storeName': ?storeName,
            'barcode': ?barcode,
            'userId': userId,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          // Fail silently under background task so it doesn't block pantry saves
        }
      }());
    }

    final clientEventId = _uuid.v4();
    final eventRef = _events(activeHouseholdId).doc(clientEventId);
    final lineRef = _lines(activeHouseholdId).doc(ingredientId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(lineRef);
      final existing = snapshot.exists
          ? PantryLineFirestoreMapper.fromDoc(snapshot)
          : null;

      var line = _projection.mergeSmartParseAdd(
        householdId: activeHouseholdId,
        draft: draft,
        existing: existing,
        now: now,
      );

      if (price != null) {
        line = line.copyWith(
          lastPurchasePrice: price,
          currency: currency ?? 'IDR',
        );
      }

      if (barcode != null && barcode.isNotEmpty) {
        line = line.copyWith(barcode: barcode);
      }

      if (category != null && category.trim().isNotEmpty) {
        line = line.copyWith(category: category.trim());
      }
      if (storageType != null && storageType.trim().isNotEmpty) {
        line = line.copyWith(storageType: storageType.trim());
      }
      if (shelfLifeDays != null && shelfLifeDays > 0) {
        line = line.copyWith(shelfLifeDays: shelfLifeDays);
      }
      if (locationLabel != null && locationLabel.trim().isNotEmpty) {
        line = line.copyWith(locationLabel: locationLabel.trim());
      }
      if (status != null) {
        final normalizedStatus = status.clamp(0.0, 1.0).toDouble();
        line = line.copyWith(
          quantityConfidence: normalizedStatus,
          identityConfidence: normalizedStatus >= 0.9
              ? 0.95
              : (normalizedStatus >= 0.4 ? 0.6 : 0.2),
          status: normalizedStatus <= 0.0
              ? 'empty'
              : (normalizedStatus < 0.8 ? 'unsure' : 'in_stock'),
        );
      }

      transaction.set(eventRef, {
        'type': PantryEventTypes.itemAddedSmartParse,
        'schemaVersion': 1,
        'actorUserId': actorUserId,
        'clientEventId': clientEventId,
        'createdAt': FieldValue.serverTimestamp(),
        'processingState': 'processed',
        'payload': {
          'displayName': draft.name,
          'ingredientId': ingredientId,
          'amount': draft.amount,
          'unit': draft.unit,
          'parserConfidence': draft.confidence.name,
        },
      }, SetOptions(merge: false));

      transaction.set(
        lineRef,
        PantryLineFirestoreMapper.toFirestore(line),
        SetOptions(merge: false),
      );
    });
  }

  Future<void> appendConfirmInStock({
    required String householdId,
    required String actorUserId,
    required String lineId,
  }) async {
    final now = DateTime.now();
    final clientEventId = _uuid.v4();
    final eventRef = _events(householdId).doc(clientEventId);
    final lineRef = _lines(householdId).doc(lineId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(lineRef);
      if (!snapshot.exists) return;

      final existing = PantryLineFirestoreMapper.fromDoc(snapshot);
      final line = _projection.applyConfirmInStock(
        existing: existing,
        now: now,
      );

      transaction.set(eventRef, {
        'type': PantryEventTypes.lineConfirmed,
        'schemaVersion': 1,
        'actorUserId': actorUserId,
        'clientEventId': clientEventId,
        'createdAt': FieldValue.serverTimestamp(),
        'processingState': 'processed',
        'payload': {'lineId': lineId},
      }, SetOptions(merge: false));

      transaction.set(
        lineRef,
        PantryLineFirestoreMapper.toFirestore(line),
        SetOptions(merge: true),
      );
    });
  }

  Future<void> appendLeftoverDish({
    required String userId,
    required String householdId,
    required String actorUserId,
    required String recipeId,
    required String recipeTitle,
    required String historyId,
    required double servings,
  }) async {
    final now = DateTime.now();
    final safeRecipeSlug = _slug(recipeTitle, maxLength: 40).isNotEmpty
        ? _slug(recipeTitle, maxLength: 40)
        : _slug(recipeId);
    final safeHistorySlug = _slug(historyId, maxLength: 18);
    final lineId = [
      'leftover',
      if (safeRecipeSlug.isNotEmpty) safeRecipeSlug,
      if (safeHistorySlug.isNotEmpty) safeHistorySlug,
    ].join('_');
    final ingredientId = safeRecipeSlug.isEmpty
        ? 'leftover_dish'
        : 'leftover_$safeRecipeSlug';
    final displayName = recipeTitle.trim().isEmpty
        ? 'Leftover dish'
        : '${recipeTitle.trim()} leftovers';

    final eventRef = _events(householdId).doc(_uuid.v4());
    final lineRef = _lines(householdId).doc(lineId);
    final historyRef = _firestore.collection('cooking_history').doc(historyId);
    final line = PantryLine(
      id: lineId,
      householdId: householdId,
      ingredientId: ingredientId,
      displayName: displayName,
      quantityValue: servings.clamp(0.5, 100).toDouble(),
      quantityUnit: 'servings',
      unitFamily: UnitFamily.count,
      quantityConfidence: 0.95,
      identityConfidence: 0.95,
      expirationExpected: now.add(const Duration(days: 2)),
      expirationConfidence: 0.9,
      expirationSource: 'cooking_completion',
      locationType: 'fridge',
      category: 'Leftovers',
      storageType: 'Fridge',
      shelfLifeDays: 2,
      lastEventAt: now,
      lastUpdatedAt: now,
      status: 'in_stock',
      schemaVersion: 2,
    );

    await _firestore.runTransaction<void>((transaction) async {
      transaction.set(eventRef, {
        'type': PantryEventTypes.leftoverRecorded,
        'schemaVersion': 1,
        'actorUserId': actorUserId,
        'clientEventId': eventRef.id,
        'createdAt': FieldValue.serverTimestamp(),
        'processingState': 'processed',
        'payload': {
          'lineId': lineId,
          'recipeId': recipeId,
          'historyId': historyId,
          'displayName': displayName,
          'servings': servings,
        },
      }, SetOptions(merge: false));

      transaction.set(
        lineRef,
        PantryLineFirestoreMapper.toFirestore(line),
        SetOptions(merge: false),
      );

      transaction.set(historyRef, {
        'userId': userId,
        'householdId': householdId,
        'leftoversRecorded': true,
        'leftoverLineId': lineId,
        'leftoverServings': servings,
        'leftoversRecordedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> deleteLine(String householdId, String lineId) async {
    try {
      await _lines(householdId).doc(lineId).delete();
    } catch (e) {
      throw Exception('Failed to delete pantry item: ${e.toString()}');
    }
  }

  Future<void> deleteLines(String householdId, Iterable<String> lineIds) async {
    final ids = lineIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (ids.isEmpty) return;

    try {
      final lines = _lines(householdId);
      for (final chunk in _chunks(ids, 450)) {
        final batch = _firestore.batch();
        for (final id in chunk) {
          batch.delete(lines.doc(id));
        }
        await batch.commit();
      }
    } catch (e) {
      throw Exception('Failed to delete pantry items: ${e.toString()}');
    }
  }

  Future<void> updateLine(
    String householdId,
    PantryLine line, {
    DateTime? expectedLastUpdatedAt,
  }) async {
    try {
      final lineRef = _lines(householdId).doc(line.id);
      await _firestore.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(lineRef);
        if (!snapshot.exists) {
          throw const PantryWriteConflictException();
        }

        if (expectedLastUpdatedAt != null) {
          final current = PantryLineFirestoreMapper.fromDoc(snapshot);
          if (!_sameInstant(current.lastUpdatedAt, expectedLastUpdatedAt)) {
            throw const PantryWriteConflictException();
          }
        }

        transaction.set(
          lineRef,
          PantryLineFirestoreMapper.toFirestore(line),
          SetOptions(merge: true),
        );
      });
    } on PantryWriteConflictException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to update pantry item: ${e.toString()}');
    }
  }

  bool _sameInstant(DateTime a, DateTime b) {
    return a.toUtc().millisecondsSinceEpoch == b.toUtc().millisecondsSinceEpoch;
  }

  static final RegExp _slugNonAlnumRegex = RegExp(r'[^a-z0-9]+');
  static final RegExp _slugMultiUnderscoreRegex = RegExp(r'_+');
  static final RegExp _slugEdgeUnderscoreRegex = RegExp(r'^_|_$');
  static final RegExp _slugTrailingUnderscoreRegex = RegExp(r'_$');

  String _slug(String value, {int maxLength = 48}) {
    final normalized = value
        .toLowerCase()
        .replaceAll(_slugNonAlnumRegex, '_')
        .replaceAll(_slugMultiUnderscoreRegex, '_')
        .replaceAll(_slugEdgeUnderscoreRegex, '')
        .trim();
    if (normalized.length <= maxLength) return normalized;
    return normalized
        .substring(0, maxLength)
        .replaceAll(_slugTrailingUnderscoreRegex, '');
  }

  /// Legacy path used by older app versions (`pantry/{userId}/items`).
  Future<List<Map<String, dynamic>>> getLegacyPantryItems(String userId) async {
    final snapshot = await _firestore
        .collection(FirestoreConstants.pantry)
        .doc(userId)
        .collection('items')
        .get();
    return snapshot.docs.map((e) => e.data()).toList();
  }
}

Iterable<List<T>> _chunks<T>(List<T> values, int size) sync* {
  for (var i = 0; i < values.length; i += size) {
    final end = i + size > values.length ? values.length : i + size;
    yield values.sublist(i, end);
  }
}
