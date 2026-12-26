import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/utils/latest_intent_coordinator.dart';

void main() {
  group('LatestIntentCoordinator', () {
    test('rapid Like -> Unlike converges to Unlike in remote database', () async {
      final coordinator = LatestIntentCoordinator();
      final committed = <bool>[];
      final firstCompleter = Completer<void>();

      final firstCall = coordinator.enqueue(
        key: 'like:u1:r1',
        desired: true,
        commit: (val) async {
          committed.add(val);
          if (committed.length == 1) {
            await firstCompleter.future;
          }
        },
      );

      // User immediately cancels (unlikes) while first remote write is in flight.
      final secondCall = coordinator.enqueue(
        key: 'like:u1:r1',
        desired: false,
        commit: (val) async {
          committed.add(val);
        },
      );

      // Complete first write; coordinator should flush the latest intent (false).
      firstCompleter.complete();
      await Future.wait([firstCall, secondCall]);

      expect(committed, equals([true, false]));
    });

    test('rapid Like -> Unlike -> Like collapses intermediate state and ends Liked', () async {
      final coordinator = LatestIntentCoordinator();
      final committed = <bool>[];
      final firstCompleter = Completer<void>();

      final c1 = coordinator.enqueue(
        key: 'save:u1:r1',
        desired: true,
        commit: (val) async {
          committed.add(val);
          if (committed.length == 1) await firstCompleter.future;
        },
      );
      final c2 = coordinator.enqueue(
        key: 'save:u1:r1',
        desired: false,
        commit: (val) async => committed.add(val),
      );
      final c3 = coordinator.enqueue(
        key: 'save:u1:r1',
        desired: true,
        commit: (val) async => committed.add(val),
      );

      firstCompleter.complete();
      await Future.wait([c1, c2, c3]);

      expect(committed.last, isTrue);
      expect(committed.length, equals(2));
    });

    test('rolls back when final remote commit fails', () async {
      final coordinator = LatestIntentCoordinator();
      var rolledBack = false;

      await expectLater(
        coordinator.enqueue(
          key: 'like:u1:r2',
          desired: true,
          commit: (_) async => throw StateError('network failed'),
          onRollback: (_, _) => rolledBack = true,
        ),
        throwsStateError,
      );

      expect(rolledBack, isTrue);
    });
  });
}
