import 'package:bumbu/services/firebase/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cookingTimerNotificationId is stable and bounded', () {
    final first = cookingTimerNotificationId(
      recipeId: 'recipe-1',
      timerId: 'step_0_timer_0',
    );
    final second = cookingTimerNotificationId(
      recipeId: 'recipe-1',
      timerId: 'step_0_timer_0',
    );
    final different = cookingTimerNotificationId(
      recipeId: 'recipe-1',
      timerId: 'step_0_timer_1',
    );

    expect(first, second);
    expect(first, inInclusiveRange(100000, 899999));
    expect(different, isNot(first));
  });
}
