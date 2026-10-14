import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Bite Actions & Social Providers Tests', () {
    test('isBiteLikedProvider yields false when user is unauthenticated', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(const AsyncData(null)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        isBiteLikedProvider('bite_123'),
        (previous, next) {},
      );
      addTearDown(subscription.close);
      await Future.delayed(Duration.zero);

      final isLiked = container.read(isBiteLikedProvider('bite_123'));
      expect(isLiked.value, isFalse);
    });

    test('isBiteLikedProvider yields false for empty biteId', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(const AsyncData(null)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        isBiteLikedProvider(''),
        (previous, next) {},
      );
      addTearDown(subscription.close);
      await Future.delayed(Duration.zero);

      final isLiked = container.read(isBiteLikedProvider(''));
      expect(isLiked.value, isFalse);
    });

    test('isBiteSavedProvider yields false when user is unauthenticated', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(const AsyncData(null)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        isBiteSavedProvider('bite_123'),
        (previous, next) {},
      );
      addTearDown(subscription.close);
      await Future.delayed(Duration.zero);

      final isSaved = container.read(isBiteSavedProvider('bite_123'));
      expect(isSaved.value, isFalse);
    });

    test('isBiteSavedProvider yields false for whitespace biteId', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(const AsyncData(null)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subscription = container.listen(
        isBiteSavedProvider('   '),
        (previous, next) {},
      );
      addTearDown(subscription.close);
      await Future.delayed(Duration.zero);

      final isSaved = container.read(isBiteSavedProvider('   '));
      expect(isSaved.value, isFalse);
    });

    test('toggleBiteLike and toggleBiteSave no-op safely when user is unauthenticated', () async {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => MockAuthNotifier(const AsyncData(null)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(socialActionsProvider.notifier);
      await expectLater(notifier.toggleBiteLike('bite_123', false), completes);
      await expectLater(notifier.toggleBiteSave('bite_123', false), completes);
      await expectLater(notifier.toggleBiteLike('', false), completes);
      await expectLater(notifier.toggleBiteSave('', false), completes);
    });
  });
}
