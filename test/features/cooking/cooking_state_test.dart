import 'package:bumbu/features/cooking/presentation/providers/cooking_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('StepTimer.copyWith can clear nullable timer fields', () {
    final startedAt = DateTime(2026, 1, 1, 12);
    final timer = StepTimer(
      id: 'timer',
      duration: 60,
      remaining: 30,
      isRunning: true,
      startTime: startedAt,
      remainingAtStart: 30,
    );

    final reset = timer.copyWith(
      isRunning: false,
      startTime: null,
      remainingAtStart: null,
    );

    expect(reset.startTime, isNull);
    expect(reset.remainingAtStart, isNull);
    expect(reset.isRunning, isFalse);
  });

  test('CookingState.copyWith can clear activeRecipeId', () {
    const state = CookingState(activeRecipeId: 'recipe-1');

    final cleared = state.copyWith(activeRecipeId: null);

    expect(cleared.activeRecipeId, isNull);
  });
}
