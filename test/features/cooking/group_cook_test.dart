import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/cooking/domain/entities/group_cook_session.dart';
import 'package:slera/features/cooking/presentation/providers/group_cook_provider.dart';

class _NullAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    with Fake
    implements AuthNotifier {
  _NullAuthNotifier() : super(const AsyncData(null));
}

void main() {
  group('GroupCookSession Unit Tests', () {
    test('GroupCookChef fromMap and toMap', () {
      final now = DateTime.now();
      final chef = GroupCookChef(
        userId: 'user_123',
        displayName: 'Chef Alex',
        avatarUrl: 'https://example.com/avatar.jpg',
        assignedStepIndex: 2,
        joinedAt: now,
      );

      final map = chef.toMap();
      expect(map['userId'], equals('user_123'));
      expect(map['displayName'], equals('Chef Alex'));
      expect(map['assignedStepIndex'], equals(2));

      final restored = GroupCookChef.fromMap({
        'userId': 'user_123',
        'displayName': 'Chef Alex',
        'avatarUrl': 'https://example.com/avatar.jpg',
        'assignedStepIndex': 2,
        'joinedAt': now.millisecondsSinceEpoch,
      });

      expect(restored.userId, equals('user_123'));
      expect(restored.assignedStepIndex, equals(2));
    });

    test('GroupCookSession fromMap and toMap with coChefs', () {
      final now = DateTime.now();
      final chef1 = GroupCookChef(
        userId: 'host_1',
        displayName: 'Host Chef',
        assignedStepIndex: 0,
        joinedAt: now,
      );

      final session = GroupCookSession(
        id: 'session_999',
        householdId: 'house_88',
        recipeId: 'recipe_77',
        recipeTitle: 'Spaghetti Bolognese',
        hostUserId: 'host_1',
        coChefs: [chef1],
        currentStepIndex: 1,
        updatedAt: now,
      );

      final map = session.toMap();
      expect(map['householdId'], equals('house_88'));
      expect(map['recipeTitle'], equals('Spaghetti Bolognese'));
      expect(map['coChefs'], isA<List>());

      final restored = GroupCookSession.fromMap('session_999', {
        'householdId': 'house_88',
        'recipeId': 'recipe_77',
        'recipeTitle': 'Spaghetti Bolognese',
        'hostUserId': 'host_1',
        'coChefs': [chef1.toMap()],
        'currentStepIndex': 1,
        'updatedAt': now.millisecondsSinceEpoch,
      });

      expect(restored.id, equals('session_999'));
      expect(restored.coChefs.length, equals(1));
      expect(restored.coChefs.first.displayName, equals('Host Chef'));
    });

    test('GroupCookChef copyWith updates properties', () {
      final now = DateTime.now();
      final chef = GroupCookChef(
        userId: 'u1',
        displayName: 'Chef 1',
        assignedStepIndex: 0,
        joinedAt: now,
      );

      final updated = chef.copyWith(displayName: 'Head Chef', assignedStepIndex: 3);
      expect(updated.displayName, equals('Head Chef'));
      expect(updated.assignedStepIndex, equals(3));
      expect(updated.userId, equals('u1'));
    });

    test('GroupCookSession copyWith filters out coChef on leave', () {
      final now = DateTime.now();
      final chefA = GroupCookChef(userId: 'u1', displayName: 'Chef 1', joinedAt: now);
      final chefB = GroupCookChef(userId: 'u2', displayName: 'Chef 2', joinedAt: now);

      final session = GroupCookSession(
        id: 's1',
        householdId: 'h1',
        recipeId: 'r1',
        recipeTitle: 'Pasta',
        hostUserId: 'u1',
        coChefs: [chefA, chefB],
        currentStepIndex: 0,
        updatedAt: now,
      );

      final updatedCoChefs = session.coChefs.where((c) => c.userId != 'u2').toList();
      final updatedSession = session.copyWith(coChefs: updatedCoChefs);

      expect(updatedSession.coChefs.length, equals(1));
      expect(updatedSession.coChefs.first.userId, equals('u1'));
    });

    test('isSharedHouseholdId rejects empty and private_* solo IDs', () {
      expect(isSharedHouseholdId(null), isFalse);
      expect(isSharedHouseholdId(''), isFalse);
      expect(isSharedHouseholdId('   '), isFalse);
      expect(
        isSharedHouseholdId('private_7BHUeyw2KESrlUbtWbBv4F7MzSB2'),
        isFalse,
      );
      expect(isSharedHouseholdId('household_123'), isTrue);
    });

    test('activeHouseholdGroupCooksProvider emits empty for private_* and unauthenticated', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => _NullAuthNotifier()),
        ],
      );
      addTearDown(container.dispose);

      Future<List<GroupCookSession>> readHouseholdSessions(String householdId) {
        final provider = activeHouseholdGroupCooksProvider(householdId);
        final sub = container.listen(provider, (_, _) {});
        addTearDown(sub.close);
        return container.read(provider.future);
      }

      expect(
        await readHouseholdSessions('private_7BHUeyw2KESrlUbtWbBv4F7MzSB2'),
        isEmpty,
      );
      expect(await readHouseholdSessions(''), isEmpty);
      expect(await readHouseholdSessions('household_123'), isEmpty);
    });
  });
}

