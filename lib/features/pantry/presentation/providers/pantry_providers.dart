import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  return auth.when(
    data: (user) {
      if (user == null) {
        return Stream.value(const <PantryLine>[]);
      }
      final repository = ref.watch(pantryRepositoryProvider);
      return ref
          .watch(pantryHouseholdIdProvider(user).future)
          .asStream()
          .asyncExpand(repository.watchLines);
    },
    // Keep the stream pending while auth is loading so the UI shows a spinner
    loading: () => const Stream.empty(),
    // Propagate auth errors to the pantry UI
    error: (e, st) => Stream.error(e, st),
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

Future<String> resolvePantryHouseholdId(AppUser user) async {
  var householdId = user.currentHouseholdId;
  if (householdId != null && householdId.isNotEmpty) {
    _pantryHouseholdIdCache[user.id] = householdId;
    return householdId;
  }

  final cached = _pantryHouseholdIdCache[user.id];
  if (cached != null && cached.isNotEmpty) {
    return cached;
  }

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
      .get();
  householdId = doc.data()?['currentHouseholdId']?.toString();
  if (householdId != null && householdId.isNotEmpty) {
    _pantryHouseholdIdCache[user.id] = householdId;
    return householdId;
  }

  final fallback = 'private_${user.id}';
  _pantryHouseholdIdCache[user.id] = fallback;
  return fallback;
}
