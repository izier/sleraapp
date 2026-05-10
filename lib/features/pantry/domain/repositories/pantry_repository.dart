import '../entities/pantry_line.dart';
import '../services/pantry_quick_parser.dart';

abstract class PantryRepository {
  Stream<List<PantryLine>> watchLines(String userId);

  Future<void> appendSmartParseAdd({
    required String userId,
    required String actorUserId,
    required PantryQuickDraft draft,
  });

  Future<void> confirmLineInStock({
    required String userId,
    required String actorUserId,
    required String lineId,
  });

  Future<void> deleteLine({
    required String userId,
    required String lineId,
  });

  Future<void> updateLine({
    required String userId,
    required PantryLine line,
  });
}
