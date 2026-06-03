import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/firestore_constants.dart';
import '../../../../features/pantry/domain/entities/pantry_event_types.dart';
import '../../../../features/pantry/domain/entities/pantry_line.dart';
import '../../../../features/pantry/domain/entities/pantry_write_exception.dart';
import '../../../../features/pantry/domain/entities/unit_family.dart';
import '../../../../features/pantry/domain/services/pantry_ingredient.dart';
import '../../../../features/pantry/domain/services/pantry_projection_service.dart';
import '../../../../features/pantry/domain/services/pantry_quick_parser.dart';
import '../../../../shared/utils/ingredient_analyzer.dart';
import '../../../mappers/pantry_line_firestore_mapper.dart';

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
    double? price,
    String? currency,
    String? city,
    String? district,
    String? subdistrict,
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

    // 1. Seed generic ingredients dynamically to global /ingredients if unrecognized without redundancy
    try {
      final docRef = _firestore.collection('ingredients').doc(ingredientId);
      final doc = await docRef.get();
      if (!doc.exists) {
        final snapshot = await _firestore
            .collection('ingredients')
            .where('aliases', arrayContains: draft.name.toLowerCase().trim())
            .limit(1)
            .get();
        if (snapshot.docs.isEmpty) {
          // Seed the brand new generic ingredient entry dynamically
          final analysis = IngredientAnalyzer.analyze(draft.name);
          await docRef.set({
            'name': draft.name,
            'localizedNames': {'en': draft.name},
            'aliases': [draft.name.toLowerCase().trim()],
            'category': analysis.category,
            'storageType': analysis.storageType,
            'shelfLifeDays': analysis.shelfLifeDays,
            'defaultUnit': draft.unit.isNotEmpty ? draft.unit : 'pcs',
            'allergenTags': [],
            'dietaryTags': [],
          });
        }
      }
    } catch (e) {
      // Fail silently to guarantee pantry transaction doesn't block on network/rules
      if (kDebugMode) {
        print('[PantryRemoteDataSource] Silent error seeding ingredient: $e');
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

          await _firestore.collection('ingredient_price_contributions').add({
            'ingredientId': ingredientId,
            'ingredient': draft.name,
            'region': region,
            'city': city,
            'district': district,
            'subdistrict': subdistrict,
            'price': price,
            'unit': draft.unit.isNotEmpty ? draft.unit : 'pcs',
            'currency': currencyCode,
            'storeType': 'unknown',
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

  String _slug(String value, {int maxLength = 48}) {
    final normalized = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '')
        .trim();
    if (normalized.length <= maxLength) return normalized;
    return normalized.substring(0, maxLength).replaceAll(RegExp(r'_$'), '');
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
