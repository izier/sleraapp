enum ActivityCalendarItemType { planned, cooking, shopping, leftover }

class ActivityCalendarItem {
  const ActivityCalendarItem({
    required this.id,
    required this.type,
    required this.date,
    required this.title,
    this.subtitle = '',
    this.amount = 0,
    this.currency = '',
    this.route,
    this.extra = const <String, dynamic>{},
  });

  final String id;
  final ActivityCalendarItemType type;
  final DateTime date;
  final String title;
  final String subtitle;
  final double amount;
  final String currency;
  final String? route;
  final Map<String, dynamic> extra;
}

class ActivityCalendarDay {
  const ActivityCalendarDay({required this.day, required this.items});

  final DateTime day;
  final List<ActivityCalendarItem> items;

  int get plannedCount => items
      .where((item) => item.type == ActivityCalendarItemType.planned)
      .length;

  int get cookingCount => items
      .where((item) => item.type == ActivityCalendarItemType.cooking)
      .length;

  int get shoppingCount => items
      .where((item) => item.type == ActivityCalendarItemType.shopping)
      .length;

  int get leftoverCount => items
      .where((item) => item.type == ActivityCalendarItemType.leftover)
      .length;

  int get totalCount => items.length;

  double get totalSpend => items.fold<double>(
    0,
    (sum, item) => item.type == ActivityCalendarItemType.shopping
        ? sum + item.amount
        : sum,
  );
}

class ActivityCalendarBuilder {
  const ActivityCalendarBuilder._();

  static List<ActivityCalendarDay> monthDays({
    required DateTime month,
    required Iterable<ActivityCalendarItem> items,
  }) {
    final first = DateTime(month.year, month.month);
    final last = DateTime(month.year, month.month + 1, 0);
    final grouped = <DateTime, List<ActivityCalendarItem>>{};

    for (final item in items) {
      final day = dayKey(item.date);
      if (day.isBefore(first) || day.isAfter(last)) continue;
      grouped.putIfAbsent(day, () => <ActivityCalendarItem>[]).add(item);
    }

    return [
      for (var offset = 0; offset < last.day; offset++)
        ActivityCalendarDay(
          day: first.add(Duration(days: offset)),
          items:
              (grouped[first.add(Duration(days: offset))] ?? const []).toList()
                ..sort((a, b) => a.date.compareTo(b.date)),
        ),
    ];
  }

  static DateTime dayKey(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }
}
