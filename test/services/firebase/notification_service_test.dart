import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/domain/entities/pantry_line.dart';
import 'package:slera/features/pantry/domain/entities/unit_family.dart';
import 'package:slera/services/firebase/notification_service.dart';

class _FakeFirebaseMessaging extends Fake implements FirebaseMessaging {
  _FakeFirebaseMessaging({this.permissionError});

  final Object? permissionError;
  int requestPermissionCalls = 0;

  @override
  Future<NotificationSettings> requestPermission({
    bool alert = true,
    bool announcement = false,
    bool badge = true,
    bool carPlay = false,
    bool criticalAlert = false,
    bool provisional = false,
    bool sound = true,
    bool providesAppNotificationSettings = false,
  }) async {
    requestPermissionCalls++;
    if (permissionError != null) {
      throw permissionError!;
    }
    throw UnimplementedError();
  }
}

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

  group('NotificationService web guards', () {
    test('skips requestPermission when web messaging is unsupported', () async {
      final messaging = _FakeFirebaseMessaging(
        permissionError: StateError('should not be called'),
      );
      final container = ProviderContainer();
      addTearDown(container.dispose);

      late NotificationService service;
      final testProvider = Provider<NotificationService>((ref) {
        service = NotificationService(
          ref,
          messaging: messaging,
          isWeb: true,
          isMessagingSupported: () async => false,
        );
        return service;
      });
      container.read(testProvider);

      await service.init();
      expect(messaging.requestPermissionCalls, 0);
    });

    test(
      'handles requestPermission failure and skips local notification plugins on web',
      () async {
        final messaging = _FakeFirebaseMessaging(permissionError: TypeError());
        final container = ProviderContainer();
        addTearDown(container.dispose);

        late NotificationService service;
        final testProvider = Provider<NotificationService>((ref) {
          service = NotificationService(
            ref,
            messaging: messaging,
            isWeb: true,
            isMessagingSupported: () async => true,
            onMessageStream: const Stream<RemoteMessage>.empty(),
            onMessageOpenedAppStream: const Stream<RemoteMessage>.empty(),
          );
          return service;
        });
        container.read(testProvider);

        await service.init();
        await service.showLocalNotification(title: 'Test', body: 'Body');
        await service.scheduleCookingTimerAlarm(
          id: 1,
          recipeId: 'r1',
          recipeTitle: 'Dish',
          timerId: 't1',
          seconds: 30,
        );
        await service.showOngoingCookingNotification(
          recipeId: 'r1',
          recipeTitle: 'Dish',
          stepIndex: 0,
          totalSteps: 2,
          stepInstruction: 'Cook',
        );
        await service.cancelCookingTimerAlarm(1);
        await service.cancelOngoingCookingNotification();

        expect(messaging.requestPermissionCalls, 1);
      },
    );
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
