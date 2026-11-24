import '../../domain/entities/pantry_line.dart';
import '../../domain/repositories/pantry_repository.dart';
import '../../domain/services/pantry_quick_parser.dart';
import '../datasources/pantry_local_ds.dart';
import '../datasources/pantry_remote_ds.dart';

class PantryRepositoryImpl implements PantryRepository {
  PantryRepositoryImpl({
    required PantryRemoteDataSource remote,
    required PantryLocalDataSource local,
  }) : _remote = remote,
       _local = local;

  final PantryRemoteDataSource _remote;
  final PantryLocalDataSource _local;

  @override
  Stream<List<PantryLine>> watchLines(String householdId) {
    return _remote.watchLines(householdId).asyncMap((lines) async {
      try {
        await _local.savePantryLines(
          householdId,
          lines.map((e) => e.toJson()).toList(),
        );
      } catch (_) {}
      return lines;
    });
  }

  @override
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
  }) {
    return _remote.appendSmartParseAdd(
      userId: userId,
      householdId: householdId,
      actorUserId: actorUserId,
      draft: draft,
      status: status,
      category: category,
      storageType: storageType,
      shelfLifeDays: shelfLifeDays,
      locationLabel: locationLabel,
      price: price,
      currency: currency,
      city: city,
      district: district,
      subdistrict: subdistrict,
      barcode: barcode,
      storeName: storeName,
      storeType: storeType,
    );
  }

  @override
  Future<void> appendLeftoverDish({
    required String userId,
    required String householdId,
    required String actorUserId,
    required String recipeId,
    required String recipeTitle,
    required String historyId,
    required double servings,
  }) {
    return _remote.appendLeftoverDish(
      userId: userId,
      householdId: householdId,
      actorUserId: actorUserId,
      recipeId: recipeId,
      recipeTitle: recipeTitle,
      historyId: historyId,
      servings: servings,
    );
  }

  @override
  Future<void> confirmLineInStock({
    required String householdId,
    required String actorUserId,
    required String lineId,
  }) {
    return _remote.appendConfirmInStock(
      householdId: householdId,
      actorUserId: actorUserId,
      lineId: lineId,
    );
  }

  @override
  Future<void> deleteLine({
    required String householdId,
    required String lineId,
  }) {
    return _remote.deleteLine(householdId, lineId);
  }

  @override
  Future<void> deleteLines({
    required String householdId,
    required Iterable<String> lineIds,
  }) {
    return _remote.deleteLines(householdId, lineIds);
  }

  @override
  Future<void> updateLine({
    required String householdId,
    required PantryLine line,
    DateTime? expectedLastUpdatedAt,
  }) {
    return _remote.updateLine(
      householdId,
      line,
      expectedLastUpdatedAt: expectedLastUpdatedAt,
    );
  }
}
