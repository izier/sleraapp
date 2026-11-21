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
  factory ActivityCalendarDay({
    required DateTime day,
    required List<ActivityCalendarItem> items,
  }) {
    var planned = 0;
    var cooking = 0;
    var shopping = 0;
    var leftover = 0;
    var spend = 0.0;

    for (final item in items) {
      switch (item.type) {
        case ActivityCalendarItemType.planned:
          planned++;
        case ActivityCalendarItemType.cooking:
          cooking++;
        case ActivityCalendarItemType.shopping:
          shopping++;
          spend += item.amount;
        case ActivityCalendarItemType.leftover:
          leftover++;
      }
    }

    return ActivityCalendarDay._(
      day: day,
      items: items,
      plannedCount: planned,
      cookingCount: cooking,
      shoppingCount: shopping,
      leftoverCount: leftover,
      totalSpend: spend,
    );
  }

  const ActivityCalendarDay._({
    required this.day,
    required this.items,
    required this.plannedCount,
    required this.cookingCount,
    required this.shoppingCount,
    required this.leftoverCount,
    required this.totalSpend,
  });

  final DateTime day;
  final List<ActivityCalendarItem> items;
  final int plannedCount;
  final int cookingCount;
  final int shoppingCount;
  final int leftoverCount;
  final double totalSpend;

  int get totalCount => items.length;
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
      for (var dayNum = 1; dayNum <= last.day; dayNum++)
        BuilderDayHelper.buildDay(
          DateTime(month.year, month.month, dayNum),
          grouped,
        ),
    ];
  }

  static DateTime dayKey(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }
}

class BuilderDayHelper {
  const BuilderDayHelper._();

  static ActivityCalendarDay buildDay(
    DateTime date,
    Map<DateTime, List<ActivityCalendarItem>> grouped,
  ) {
    final raw = grouped[date];
    if (raw == null || raw.isEmpty) {
      return ActivityCalendarDay(day: date, items: const []);
    }
    final sorted = raw.toList()..sort((a, b) => a.date.compareTo(b.date));
    return ActivityCalendarDay(day: date, items: sorted);
  }
}
