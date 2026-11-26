import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/firestore/users_public_sync.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';

void main() {
  group('AppUser equality and UsersPublicSync deduplication', () {
    test('AppUser implements deep value equality including socialLinks', () {
      final a = AppUser(
        id: 'u1',
        email: 'cook@slera.app',
        username: 'chef',
        displayName: 'Chef A',
        socialLinks: Map<String, String>.from({'ig': '@chefa'}),
        points: 10,
        subscriptionTier: SubscriptionTier.pro,
      );
      final b = AppUser(
        id: 'u1',
        email: 'cook@slera.app',
        username: 'chef',
        displayName: 'Chef A',
        socialLinks: Map<String, String>.from({'ig': '@chefa'}),
        points: 10,
        subscriptionTier: SubscriptionTier.pro,
      );
      final c = b.copyWith(socialLinks: {'ig': '@chefc'});

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });

    test('UsersPublicSync extracts only searchable public fields', () {
      final payload = UsersPublicSync.buildPublicDataFromPrivateMap({
        'username': 'chef',
        'displayName': 'Chef A',
        'subscriptionTier': 'pro',
        'avatarUrl': 'https://cdn.example.com/a.jpg',
        'bio': 'Home cook',
        'socialLinks': {'instagram': '@chef', 'empty': null},
        'allowChatFrom': 'everyone',
        'dailyAiUsage': 42,
        'email': 'private@slera.app',
      });

      expect(payload, {
        'username': 'chef',
        'displayName': 'Chef A',
        'subscriptionTier': 'pro',
        'avatarUrl': 'https://cdn.example.com/a.jpg',
        'bio': 'Home cook',
        'socialLinks': {'instagram': '@chef'},
        'allowChatFrom': 'everyone',
      });
    });

    test('UsersPublicSync omits subscriptionTier when stripped from signup seed', () {
      final payload = UsersPublicSync.buildPublicDataFromPrivateMap({
        'username': 'newcook',
        'displayName': 'New Cook',
      });

      expect(payload, {
        'username': 'newcook',
        'displayName': 'New Cook',
      });
      expect(payload.containsKey('subscriptionTier'), isFalse);
    });
  });
}
