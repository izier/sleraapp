import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/firestore_constants.dart';
import '../../../../features/pantry/domain/entities/pantry_event_types.dart';
import '../../../../features/pantry/domain/entities/pantry_line.dart';
import '../../../../features/pantry/domain/services/pantry_canonical.dart';
import '../../../../features/pantry/domain/services/pantry_projection_service.dart';
import '../../../../features/pantry/domain/services/pantry_quick_parser.dart';
import '../../../mappers/pantry_line_firestore_mapper.dart';

/// Remote pantry: `users/{uid}/pantry_lines` + `users/{uid}/pantry_events`.
///
/// P0: client writes events + projected lines (batch). Later: events-only + Cloud Function projection.
class PantryRemoteDataSource {
  PantryRemoteDataSource(this._firestore, this._projection);

  final FirebaseFirestore _firestore;
  final PantryProjectionService _projection;

  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> _lines(String userId) =>
      _firestore
          .collection(FirestoreConstants.users)
          .doc(userId)
          .collection(FirestoreConstants.pantryLines);

  CollectionReference<Map<String, dynamic>> _events(String userId) =>
      _firestore
          .collection(FirestoreConstants.users)
          .doc(userId)
          .collection(FirestoreConstants.pantryEvents);

  Stream<List<PantryLine>> watchLines(String userId) {
    return _lines(userId).orderBy('lastUpdatedAt', descending: true).snapshots().map(
          (s) => s.docs.map(PantryLineFirestoreMapper.fromDoc).toList(),
        );
  }

  Future<PantryLine?> fetchLine(String userId, String lineDocId) async {
    final doc = await _lines(userId).doc(lineDocId).get();
    if (!doc.exists) return null;
    return PantryLineFirestoreMapper.fromDoc(doc);
  }

  Future<void> appendSmartParseAdd({
    required String userId,
    required String actorUserId,
    required PantryQuickDraft draft,
  }) async {
    final now = DateTime.now();
    final canonical = PantryCanonicalIds.localFromDisplayName(draft.name);
    final existing = await fetchLine(userId, canonical);

    final line = _projection.mergeSmartParseAdd(
      userId: userId,
      draft: draft,
      existing: existing,
      now: now,
    );

    final clientEventId = _uuid.v4();
    final eventRef = _events(userId).doc(clientEventId);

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
      _lines(userId).doc(canonical),
      PantryLineFirestoreMapper.toFirestore(line),
      SetOptions(merge: false),
    );

    await batch.commit();
  }

  Future<void> appendConfirmInStock({
    required String userId,
    required String actorUserId,
    required String lineId,
  }) async {
    final existing = await fetchLine(userId, lineId);
    if (existing == null) return;

    final now = DateTime.now();
    final line = _projection.applyConfirmInStock(existing: existing, now: now);
    final clientEventId = _uuid.v4();
    final eventRef = _events(userId).doc(clientEventId);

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
      _lines(userId).doc(lineId),
      PantryLineFirestoreMapper.toFirestore(line),
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Future<void> deleteLine(String userId, String lineId) async {
    try {
      await _lines(userId).doc(lineId).delete();
    } catch (e) {
      throw Exception('Failed to delete pantry item: ${e.toString()}');
    }
  }

  Future<void> updateLine(String userId, PantryLine line) async {
    try {
      await _lines(userId)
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
