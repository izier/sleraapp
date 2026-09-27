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
    String? city,
    String? district,
    String? subdistrict,
    String? barcode,
    String? storeName,
    String? storeType,
  });

  Future<void> appendLeftoverDish({
    required String userId,
    required String householdId,
    required String actorUserId,
    required String recipeId,
    required String recipeTitle,
    required String historyId,
    required double servings,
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

  Future<void> deleteLines({
    required String householdId,
    required Iterable<String> lineIds,
  });

  Future<void> updateLine({
    required String householdId,
    required PantryLine line,
    DateTime? expectedLastUpdatedAt,
  });
}
