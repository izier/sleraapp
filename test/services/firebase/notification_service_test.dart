import 'package:bumbu/features/pantry/domain/entities/pantry_line.dart';
import 'package:bumbu/features/pantry/domain/entities/unit_family.dart';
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

  test('dedupe notification document IDs are stable', () {
    const key = 'pantry_expiry:2026-06-04:rice:2026-06-05';

    expect(notificationDedupeDocId(key), notificationDedupeDocId(key));
    expect(dedupedLocalNotificationId(key), dedupedLocalNotificationId(key));
  });

  test('pantry expiry dedupe key is per item set and day', () {
    final now = DateTime(2026, 6, 4, 9);
    final first = pantryExpiryDedupeKey(
      date: now,
      items: [
        _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
        _line(id: 'egg', expiration: DateTime(2026, 6, 4)),
      ],
    );
    final reordered = pantryExpiryDedupeKey(
      date: now,
      items: [
        _line(id: 'egg', expiration: DateTime(2026, 6, 4)),
        _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
      ],
    );
    final tomorrow = pantryExpiryDedupeKey(
      date: now.add(const Duration(days: 1)),
      items: [
        _line(id: 'egg', expiration: DateTime(2026, 6, 4)),
        _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
      ],
    );

    expect(first, reordered);
    expect(tomorrow, isNot(first));
  });

  testWidgets('pantry expiry scheduler debounces unchanged stream updates', (
    tester,
  ) async {
    final checkedItems = <List<PantryLine>>[];
    final scheduler = PantryExpiryNotificationScheduler(
      debounceDuration: const Duration(milliseconds: 100),
      now: () => DateTime(2026, 6, 4, 9),
      checkExpiringItems: (items) {
        checkedItems.add(items);
        return Future.value();
      },
    );

    scheduler.schedule([
      _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
      _line(id: 'salt', expiration: DateTime(2026, 7, 1)),
    ]);
    scheduler.schedule([
      _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
      _line(id: 'salt', expiration: DateTime(2026, 7, 1)),
    ]);

    await tester.pump(const Duration(milliseconds: 99));
    expect(checkedItems, isEmpty);

    await tester.pump(const Duration(milliseconds: 1));
    expect(checkedItems, hasLength(1));
    expect(checkedItems.single.map((item) => item.id), contains('rice'));
    expect(checkedItems.single.map((item) => item.id), isNot(contains('salt')));

    scheduler.schedule([_line(id: 'rice', expiration: DateTime(2026, 6, 5))]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(checkedItems, hasLength(1));

    scheduler.schedule([
      _line(id: 'rice', expiration: DateTime(2026, 6, 5)),
      _line(id: 'egg', expiration: DateTime(2026, 6, 6)),
    ]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(checkedItems, hasLength(2));

    scheduler.dispose();
  });
}

PantryLine _line({required String id, required DateTime expiration}) {
  return PantryLine(
    id: id,
    householdId: 'household-1',
    ingredientId: id,
    displayName: id,
    quantityValue: 1,
    quantityUnit: 'pcs',
    unitFamily: UnitFamily.count,
    quantityConfidence: 1,
    identityConfidence: 1,
    expirationExpected: expiration,
    lastEventAt: DateTime(2026, 6, 1),
    lastUpdatedAt: DateTime(2026, 6, 1),
  );
}
