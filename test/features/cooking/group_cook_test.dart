import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/domain/entities/group_cook_session.dart';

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
  });
}
