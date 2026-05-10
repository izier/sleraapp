import '../../features/pantry/domain/entities/pantry_line.dart';
import '../../features/pantry/domain/repositories/pantry_repository.dart';
import '../../features/pantry/domain/services/pantry_quick_parser.dart';
import '../data_sources/local/pantry_local_ds.dart';
import '../data_sources/remote/firebase/pantry_remote_ds.dart';

class PantryRepositoryImpl implements PantryRepository {
  PantryRepositoryImpl({
    required PantryRemoteDataSource remote,
    required PantryLocalDataSource local,
  })  : _remote = remote,
        _local = local;

  final PantryRemoteDataSource _remote;
  final PantryLocalDataSource _local;

  @override
  Stream<List<PantryLine>> watchLines(String userId) {
    return _remote.watchLines(userId).asyncMap((lines) async {
      try {
        await _local.savePantryLines(
          userId,
          lines.map((e) => e.toJson()).toList(),
        );
      } catch (_) {}
      return lines;
    });
  }

  @override
  Future<void> appendSmartParseAdd({
    required String userId,
    required String actorUserId,
    required PantryQuickDraft draft,
  }) {
    return _remote.appendSmartParseAdd(
      userId: userId,
      actorUserId: actorUserId,
      draft: draft,
    );
  }

  @override
  Future<void> confirmLineInStock({
    required String userId,
    required String actorUserId,
    required String lineId,
  }) {
    return _remote.appendConfirmInStock(
      userId: userId,
      actorUserId: actorUserId,
      lineId: lineId,
    );
  }

  @override
  Future<void> deleteLine({required String userId, required String lineId}) {
    return _remote.deleteLine(userId, lineId);
  }

  @override
  Future<void> updateLine({required String userId, required PantryLine line}) {
    return _remote.updateLine(userId, line);
  }
}
