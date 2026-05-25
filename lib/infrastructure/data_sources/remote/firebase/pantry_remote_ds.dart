import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/firestore_constants.dart';
import '../../../../features/pantry/domain/entities/pantry_event_types.dart';
import '../../../../features/pantry/domain/entities/pantry_line.dart';
import '../../../../features/pantry/domain/services/pantry_canonical.dart';
import '../../../../features/pantry/domain/services/pantry_projection_service.dart';
import '../../../../features/pantry/domain/services/pantry_quick_parser.dart';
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
    return _lines(householdId).orderBy('lastUpdatedAt', descending: true).snapshots().map(
          (s) => s.docs.map(PantryLineFirestoreMapper.fromDoc).toList(),
        );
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
  }) async {
    final now = DateTime.now();
    final canonical = PantryCanonicalIds.localFromDisplayName(draft.name);
    final existing = await fetchLine(householdId, canonical);

    var line = _projection.mergeSmartParseAdd(
      userId: userId,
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

    final clientEventId = _uuid.v4();
    final eventRef = _events(householdId).doc(clientEventId);

    final batch = _firestore.batch();
    batch.set(
      eventRef,
      {
        'type': PantryEventTypes.itemAddedSmartParse,
        'schemaVersion': 1,
        'actorUserId': actorUserId,
        'clientEventId': clientEventId,
        'createdAt': FieldValue.serverTimestamp(),
        'processingState': 'processed',
        'payload': {
          'displayName': draft.name,
          'canonicalIngredientId': canonical,
          'amount': draft.amount,
          'unit': draft.unit,
          'parserConfidence': draft.confidence.name,
        },
      },
      SetOptions(merge: false),
    );

    batch.set(
      _lines(householdId).doc(canonical),
      PantryLineFirestoreMapper.toFirestore(line),
      SetOptions(merge: false),
    );

    await batch.commit();
  }

  Future<void> appendConfirmInStock({
    required String householdId,
    required String actorUserId,
    required String lineId,
  }) async {
    final existing = await fetchLine(householdId, lineId);
    if (existing == null) return;

    final now = DateTime.now();
    final line = _projection.applyConfirmInStock(existing: existing, now: now);
    final clientEventId = _uuid.v4();
    final eventRef = _events(householdId).doc(clientEventId);

    final batch = _firestore.batch();
    batch.set(
      eventRef,
      {
        'type': PantryEventTypes.lineConfirmed,
        'schemaVersion': 1,
        'actorUserId': actorUserId,
        'clientEventId': clientEventId,
        'createdAt': FieldValue.serverTimestamp(),
        'processingState': 'processed',
        'payload': {
          'lineId': lineId,
        },
      },
      SetOptions(merge: false),
    );

    batch.set(
      _lines(householdId).doc(lineId),
      PantryLineFirestoreMapper.toFirestore(line),
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Future<void> deleteLine(String householdId, String lineId) async {
    try {
      await _lines(householdId).doc(lineId).delete();
    } catch (e) {
      throw Exception('Failed to delete pantry item: ${e.toString()}');
    }
  }

  Future<void> updateLine(String householdId, PantryLine line) async {
    try {
      await _lines(householdId)
          .doc(line.id)
          .set(PantryLineFirestoreMapper.toFirestore(line), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update pantry item: ${e.toString()}');
    }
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
