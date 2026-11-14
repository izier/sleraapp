import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../data/datasources/cache_ds.dart';
import '../../data/datasources/pantry_local_ds.dart';
import '../../data/datasources/pantry_remote_ds.dart';
import '../../data/repositories/pantry_repository_impl.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/pantry_line.dart';
import '../../domain/repositories/pantry_repository.dart';
import '../../domain/services/pantry_projection_service.dart';

final pantryRepositoryProvider = Provider<PantryRepository>((ref) {
  return PantryRepositoryImpl(
    remote: PantryRemoteDataSource(
      FirebaseFirestore.instance,
      const PantryProjectionService(),
    ),
    local: PantryLocalDataSource(CacheDataSource()),
  );
});

/// Live pantry projection for the signed-in user (empty stream when logged out).
final pantryLinesProvider = StreamProvider<List<PantryLine>>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.isLoading) {
    return const Stream.empty();
  }
  final uid = verifiedAuthenticatedUid(ref);
  final user = auth.value;
  if (uid == null || user == null) {
    clearPantryHouseholdIdCache();
    return Stream.value(const <PantryLine>[]);
  }
  final repository = ref.watch(pantryRepositoryProvider);
  return resilientFirestoreStream(
    ref
        .watch(pantryHouseholdIdProvider(user).future)
        .asStream()
        .asyncExpand(repository.watchLines),
    fallback: const <PantryLine>[],
    contextLabel: 'pantry_lines($uid)',
  );
});

final pantryHouseholdIdProvider = FutureProvider.family<String, AppUser>((
  ref,
  user,
) async {
  return resolvePantryHouseholdId(user);
});

final Map<String, String> _pantryHouseholdIdCache = {};

void clearPantryHouseholdIdCache([String? userId]) {
  if (userId != null) {
    _pantryHouseholdIdCache.remove(userId);
  } else {
    _pantryHouseholdIdCache.clear();
  }
}

Future<String> resolvePantryHouseholdId(
  AppUser user, {
  FirebaseFirestore? firestore,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  final fallback = 'private_${user.id}';

  var candidate = user.currentHouseholdId?.trim();
  if (candidate == null || candidate.isEmpty) {
    final cached = _pantryHouseholdIdCache[user.id];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    try {
      final doc = await db.collection('users').doc(user.id).get();
      candidate = doc.data()?['currentHouseholdId']?.toString().trim();
    } on FirebaseException {
      return fallback;
    }
  }

  final verified = await verifyAccessibleHouseholdId(
    db,
    userId: user.id,
    candidateHouseholdId: candidate,
  );
  _pantryHouseholdIdCache[user.id] = verified;
  return verified;
}

/// Ensures [candidateHouseholdId] is either the user's own private household
/// or an existing shared household whose `memberIds` includes [userId].
Future<String> verifyAccessibleHouseholdId(
  FirebaseFirestore firestore, {
  required String userId,
  required String? candidateHouseholdId,
}) async {
  final fallback = 'private_$userId';
  final candidate = candidateHouseholdId?.trim() ?? '';
  if (candidate.isEmpty) return fallback;
  if (candidate.startsWith('private_')) {
    return candidate == fallback ? candidate : fallback;
  }

  try {
    final householdDoc = await firestore
        .collection('households')
        .doc(candidate)
        .get();
    final memberIds = householdDoc.data()?['memberIds'];
    if (householdDoc.exists &&
        memberIds is List &&
        memberIds.map((e) => e.toString()).contains(userId)) {
      return candidate;
    }
  } on FirebaseException {
    return fallback;
  }
  return fallback;
}
