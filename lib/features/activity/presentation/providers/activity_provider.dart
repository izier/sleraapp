import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

enum ActivityType { cooking, shopping, social }

class UserActivity {
  const UserActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    this.metadata = const {},
  });

  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;
}

final activityProvider = StreamProvider<List<UserActivity>>((ref) {
  final uid = verifiedAuthenticatedUid(ref);
  if (uid == null) return Stream.value(const <UserActivity>[]);

  return resilientFirestoreStream(
    FirebaseFirestore.instance
        .collection('activities')
        .where('userId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return UserActivity(
              id: doc.id,
              type: ActivityType.values.firstWhere(
                (e) => e.name == data['type'],
                orElse: () => ActivityType.social,
              ),
              title: data['title'] ?? '',
              subtitle: data['subtitle'] ?? '',
              timestamp:
                  (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
              metadata: data['metadata'] as Map<String, dynamic>? ?? {},
            );
          }).toList();
        }),
    fallback: const <UserActivity>[],
    contextLabel: 'activities',
  );
});

Stream<List<Map<String, dynamic>>> _historyStreamForUser({
  required Ref ref,
  required String collection,
}) {
  final uid = verifiedAuthenticatedUid(ref);
  final householdKey = ref.watch(currentUserHouseholdKeyProvider);
  if (uid == null || householdKey == null) {
    return Stream.value(const <Map<String, dynamic>>[]);
  }

  final householdId = householdKey.currentHouseholdId?.trim();
  final useSharedHousehold =
      householdId != null &&
      householdId.isNotEmpty &&
      !householdId.startsWith('private_');
  final baseQuery = FirebaseFirestore.instance.collection(collection);
  final filteredQuery = useSharedHousehold
      ? baseQuery.where('householdId', isEqualTo: householdId)
      : baseQuery.where('userId', isEqualTo: uid);

  return resilientFirestoreStream(
    filteredQuery
        .orderBy('completedAt', descending: true)
        .limit(30)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList(),
        ),
    fallback: const <Map<String, dynamic>>[],
    contextLabel: collection,
  );
}

final shoppingHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return _historyStreamForUser(ref: ref, collection: 'shopping_history');
});

final cookingHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return _historyStreamForUser(ref: ref, collection: 'cooking_history');
});
