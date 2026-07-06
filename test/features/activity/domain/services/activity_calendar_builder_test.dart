import 'package:slera/features/activity/domain/services/activity_calendar_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthDays returns every day in the visible month', () {
    final days = ActivityCalendarBuilder.monthDays(
      month: DateTime(2026, 2),
      items: const [],
    );

    expect(days.length, 28);
    expect(days.first.day, DateTime(2026, 2, 1));
    expect(days.last.day, DateTime(2026, 2, 28));
  });

  test('monthDays groups and sorts items by calendar day', () {
    final days = ActivityCalendarBuilder.monthDays(
      month: DateTime(2026, 6),
      items: [
        ActivityCalendarItem(
          id: 'cook-2',
          type: ActivityCalendarItemType.cooking,
          date: DateTime(2026, 6, 5, 18),
          title: 'Dinner',
        ),
        ActivityCalendarItem(
          id: 'shop-1',
          type: ActivityCalendarItemType.shopping,
          date: DateTime(2026, 6, 5, 9),
          title: 'Groceries',
          amount: 120000,
        ),
        ActivityCalendarItem(
          id: 'plan-1',
          type: ActivityCalendarItemType.planned,
          date: DateTime(2026, 7),
          title: 'Outside month',
        ),
      ],
    );

    final june5 = days.singleWhere((day) => day.day == DateTime(2026, 6, 5));
    expect(june5.totalCount, 2);
    expect(june5.shoppingCount, 1);
    expect(june5.cookingCount, 1);
    expect(june5.plannedCount, 0);
    expect(june5.totalSpend, 120000);
    expect(june5.items.map((item) => item.id), ['shop-1', 'cook-2']);
  });
}
