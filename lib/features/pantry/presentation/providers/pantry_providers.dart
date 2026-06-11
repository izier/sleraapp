import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../infrastructure/data_sources/local/cache_ds.dart';
import '../../../../infrastructure/data_sources/local/pantry_local_ds.dart';
import '../../../../infrastructure/data_sources/remote/firebase/pantry_remote_ds.dart';
import '../../../../infrastructure/repositories/pantry_repository_impl.dart';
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

Future<String> resolvePantryHouseholdId(AppUser user) async {
  var householdId = user.currentHouseholdId;
  if (householdId != null && householdId.isNotEmpty) {
    return householdId;
  }

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.id)
      .get();
  householdId = doc.data()?['currentHouseholdId']?.toString();
  if (householdId != null && householdId.isNotEmpty) {
    return householdId;
  }

  return 'private_${user.id}';
}
