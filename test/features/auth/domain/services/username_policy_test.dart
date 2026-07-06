import 'package:slera/features/auth/domain/services/username_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UsernamePolicy', () {
    test('normalizes whitespace and casing', () {
      expect(UsernamePolicy.normalize('  Slera_User.01  '), 'slera_user.01');
    });

    test('accepts lowercase usernames with dot and underscore', () {
      expect(UsernamePolicy.isValid('slera_user.01'), isTrue);
    });

    test('rejects usernames that are too short, too long, or unsafe', () {
      expect(UsernamePolicy.isValid('ab'), isFalse);
      expect(UsernamePolicy.isValid('a' * 51), isFalse);
      expect(UsernamePolicy.isValid('slera@kitchen'), isFalse);
      expect(UsernamePolicy.isValid('slera kitchen'), isFalse);
    });

    test('creates a valid deterministic fallback from an OAuth seed', () {
      final username = UsernamePolicy.fallbackFromSeed(
        seed: 'Chef Slera!',
        uid: 'ABC123456789',
      );

      expect(username, 'chef.slera.abc12345');
      expect(UsernamePolicy.isValid(username), isTrue);
    });

    test('clips long fallback seeds to the username limit', () {
      final username = UsernamePolicy.fallbackFromSeed(
        seed: 'very-long-chef-name-that-would-overflow-the-username-limit',
        uid: 'ABC123456789',
      );

      expect(username.length, lessThanOrEqualTo(UsernamePolicy.maxLength));
      expect(username.endsWith('.abc12345'), isTrue);
      expect(UsernamePolicy.isValid(username), isTrue);
    });
  });
}
