import 'dart:convert';

import 'goals.dart' show dayKey;

enum RepeatUnit { day, week, month }

/// How a repeating expense is shown and filtered.
enum RepeatKind { daily, weekly, monthly, custom }

/// The most days, weeks or months between two dates.
const maxEvery = 30;

const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// When an expense repeats, such as every 2 weeks on Monday and Friday.
/// It only knows dates. Nothing here records an expense.
class Repeat {
  Repeat({
    required DateTime start,
    required this.unit,
    int every = 1,
    Set<int> weekdays = const {},
  })  : start = DateTime(start.year, start.month, start.day),
        every = every.clamp(1, maxEvery),
        weekdays = unit != RepeatUnit.week
            ? const {}
            : weekdays.isEmpty
                ? {start.weekday}
                : weekdays;

  /// The first date. Monthly ones keep its day of the month.
  final DateTime start;
  final RepeatUnit unit;
  final int every;

  /// 1 is Monday and 7 is Sunday. Empty unless the unit is a week.
  final Set<int> weekdays;

  RepeatKind get kind {
    if (every > 1) return RepeatKind.custom;
    return switch (unit) {
      RepeatUnit.day => RepeatKind.daily,
      RepeatUnit.month => RepeatKind.monthly,
      RepeatUnit.week =>
        weekdays.length == 1 ? RepeatKind.weekly : RepeatKind.custom,
    };
  }

  /// Such as Daily, Every 3 days, or Every Mon, Fri.
  String get label {
    final days = [
      for (var i = 1; i <= 7; i++)
        if (weekdays.contains(i)) weekdayNames[i - 1],
    ].join(', ');
    return switch (kind) {
      RepeatKind.daily => 'Daily',
      RepeatKind.weekly => 'Weekly',
      RepeatKind.monthly => 'Monthly',
      RepeatKind.custom => switch (unit) {
          RepeatUnit.day => 'Every $every days',
          RepeatUnit.month => 'Every $every months',
          RepeatUnit.week =>
            every == 1 ? 'Every $days' : 'Every $every weeks, $days',
        },
    };
  }

  /// Whether it falls on [day].
  bool isOn(DateTime day) {
    if (_days(start, day) < 0) return false;
    switch (unit) {
      case RepeatUnit.day:
        return _days(start, day) % every == 0;
      case RepeatUnit.week:
        // Counted from the Monday of the first week.
        final monday =
            DateTime(start.year, start.month, start.day - start.weekday + 1);
        return weekdays.contains(day.weekday) &&
            _days(monday, day) ~/ 7 % every == 0;
      case RepeatUnit.month:
        final months =
            (day.year - start.year) * 12 + day.month - start.month;
        // Day 31 falls on the last day of shorter months.
        final lastDay = DateTime(day.year, day.month + 1, 0).day;
        return months % every == 0 && day.day == start.day.clamp(1, lastDay);
    }
  }

  /// The dates after [after], up to and including [until]. Oldest first.
  List<DateTime> dates({required DateTime after, required DateTime until}) => [
        for (var day = _firstAfter(after);
            _days(day, until) >= 0;
            day = DateTime(day.year, day.month, day.day + 1))
          if (isOn(day)) day,
      ];

  /// The first date after [after].
  DateTime next(DateTime after) {
    var day = _firstAfter(after);
    while (!isOn(day)) {
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return day;
  }

  DateTime _firstAfter(DateTime after) => _days(start, after) < 0
      ? start
      : DateTime(after.year, after.month, after.day + 1);

  String toText() => jsonEncode({
        'start': dayKey(start),
        'unit': unit.name,
        'every': every,
        'weekdays': weekdays.toList()..sort(),
      });

  factory Repeat.fromText(String text) {
    final map = jsonDecode(text) as Map<String, dynamic>;
    return Repeat(
      start: DateTime.parse(map['start'] as String),
      unit: RepeatUnit.values.byName(map['unit'] as String),
      every: map['every'] as int,
      weekdays: (map['weekdays'] as List)
          .cast<int>()
          .where((d) => d >= 1 && d <= 7)
          .toSet(),
    );
  }
}

/// Counts days on the calendar, so the time of day does not matter.
int _days(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day)
    .difference(DateTime.utc(from.year, from.month, from.day))
    .inDays;
