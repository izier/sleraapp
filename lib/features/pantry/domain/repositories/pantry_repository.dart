import '../entities/pantry_line.dart';
import '../services/pantry_quick_parser.dart';

abstract class PantryRepository {
  Stream<List<PantryLine>> watchLines(String householdId);

  Future<void> appendSmartParseAdd({
    required String userId,
    required String householdId,
    required String actorUserId,
    required PantryQuickDraft draft,
    double? price,
    String? currency,
  });

  Future<void> confirmLineInStock({
    required String householdId,
    required String actorUserId,
    required String lineId,
  });

  Future<void> deleteLine({
    required String householdId,
    required String lineId,
  });

  Future<void> updateLine({
    required String householdId,
    required PantryLine line,
  });
}
