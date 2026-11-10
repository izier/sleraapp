import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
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
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('activities')
      .where('userId', isEqualTo: user.id)
      .orderBy('timestamp', descending: true)
      .limit(50)
      .snapshots()
      .handleError((e) {
        Logger.error('Firestore stream failed', e, null, {
          'collection': 'activities',
        });
      })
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
      });
});

final shoppingHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  final householdId = user.currentHouseholdId ?? 'private_${user.id}';

  return FirebaseFirestore.instance
      .collection('shopping_history')
      .where('householdId', isEqualTo: householdId)
      .orderBy('completedAt', descending: true)
      .limit(30)
      .snapshots()
      .handleError((e) {
        Logger.error('Firestore stream failed', e, null, {
          'collection': 'shopping_history',
        });
      })
      .map(
        (snapshot) =>
            snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList(),
      );
});

final cookingHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  final householdId = user.currentHouseholdId ?? 'private_${user.id}';

  return FirebaseFirestore.instance
      .collection('cooking_history')
      .where('householdId', isEqualTo: householdId)
      .orderBy('completedAt', descending: true)
      .limit(30)
      .snapshots()
      .handleError((e) {
        Logger.error('Firestore stream failed', e, null, {
          'collection': 'cooking_history',
        });
      })
      .map(
        (snapshot) =>
            snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList(),
      );
});
