import 'package:expense_tracker/database.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:expense_tracker/repeat.dart';
import 'package:flutter_test/flutter_test.dart';

Repeat rule(
  DateTime start,
  RepeatUnit unit, {
  int every = 1,
  Set<int> weekdays = const {},
}) =>
    Repeat(start: start, unit: unit, every: every, weekdays: weekdays);

Template bill({
  int day = 15,
  String lastPaid = '',
  DateTime? doneUntil,
  bool paused = false,
}) =>
    Template(
      title: 'Internet',
      amount: 1500,
      category: 'Bills',
      dueDay: day,
      lastPaid: lastPaid,
      doneUntil: doneUntil,
      paused: paused,
    );

/// How bills were due before version 4.3.
bool oldIsDue(Template t, DateTime now) {
  if (t.lastPaid == Template.monthKey(now)) return false;
  final lastDay = DateTime(now.year, now.month + 1, 0).day;
  return now.day >= t.dueDay!.clamp(1, lastDay);
}

void main() {
  // A Friday.
  final start = DateTime(2027, 1, 1, 14, 30);

  List<DateTime> dates(Repeat r, DateTime after, DateTime until) =>
      r.dates(after: after, until: until);

  test('Daily and every few days', () {
    expect(
      dates(rule(start, RepeatUnit.day), start, DateTime(2027, 1, 4)),
      [DateTime(2027, 1, 2), DateTime(2027, 1, 3), DateTime(2027, 1, 4)],
    );
    expect(
      dates(
        rule(start, RepeatUnit.day, every: 3),
        DateTime(2026, 12, 1),
        DateTime(2027, 1, 8),
      ),
      [DateTime(2027, 1, 1), DateTime(2027, 1, 4), DateTime(2027, 1, 7)],
    );
  });

  test('Weekly keeps the weekday of the first date', () {
    final weekly = rule(start, RepeatUnit.week);
    expect(weekly.next(start), DateTime(2027, 1, 8));
    expect(weekly.next(DateTime(2027, 1, 7, 23)), DateTime(2027, 1, 8));
  });

  test('Chosen weekdays, also every 2 weeks', () {
    expect(
      dates(
        rule(start, RepeatUnit.week, weekdays: {1, 5}),
        start,
        DateTime(2027, 1, 11),
      ),
      [DateTime(2027, 1, 4), DateTime(2027, 1, 8), DateTime(2027, 1, 11)],
    );
    // The week of 4 January is left out.
    expect(
      dates(
        rule(start, RepeatUnit.week, every: 2, weekdays: {1, 5}),
        start,
        DateTime(2027, 1, 29),
      ),
      [
        DateTime(2027, 1, 11),
        DateTime(2027, 1, 15),
        DateTime(2027, 1, 25),
        DateTime(2027, 1, 29),
      ],
    );
  });

  test('Day 31 uses the last day of short months', () {
    final monthly = rule(DateTime(2027, 1, 31), RepeatUnit.month);
    expect(monthly.next(DateTime(2027, 1, 31)), DateTime(2027, 2, 28));
    expect(monthly.next(DateTime(2027, 2, 28)), DateTime(2027, 3, 31));
    expect(monthly.next(DateTime(2028, 2, 1)), DateTime(2028, 2, 29));
  });

  test('Every few months, over the new year', () {
    final rent = rule(DateTime(2026, 11, 5), RepeatUnit.month, every: 3);
    expect(rent.next(DateTime(2026, 11, 5)), DateTime(2027, 2, 5));
    expect(rent.next(DateTime(2020)), DateTime(2026, 11, 5));
    final longest =
        rule(DateTime(2027, 1, 31), RepeatUnit.month, every: maxEvery);
    expect(longest.next(DateTime(2027, 1, 31)), DateTime(2029, 7, 31));
  });

  test('Names and kinds', () {
    Repeat week(Set<int> days, [int every = 1]) =>
        rule(start, RepeatUnit.week, every: every, weekdays: days);

    expect(rule(start, RepeatUnit.day).label, 'Daily');
    expect(rule(start, RepeatUnit.day, every: 3).label, 'Every 3 days');
    expect(week({}).label, 'Weekly');
    expect(week({5, 1}).label, 'Every Mon, Fri');
    expect(week({5}, 2).label, 'Every 2 weeks, Fri');
    expect(rule(start, RepeatUnit.month).label, 'Monthly');
    expect(rule(start, RepeatUnit.month, every: 2).label, 'Every 2 months');
    expect(week({}).kind, RepeatKind.weekly);
    expect(week({5, 1}).kind, RepeatKind.custom);
    expect(rule(start, RepeatUnit.month).kind, RepeatKind.monthly);
  });

  test('Saving keeps the rule', () {
    final saved = rule(start, RepeatUnit.week, every: 2, weekdays: {5, 1});
    final loaded = Repeat.fromText(saved.toText());
    expect(loaded.start, DateTime(2027, 1, 1));
    expect(loaded.unit, RepeatUnit.week);
    expect(loaded.every, 2);
    expect(loaded.weekdays, {1, 5});
  });

  group('What is due', () {
    Template fare({DateTime? doneUntil, bool paused = false}) => Template(
          title: 'Pamasahe',
          amount: 50,
          category: 'Transportation',
          repeat: rule(start, RepeatUnit.day),
          doneUntil: doneUntil,
          paused: paused,
        );

    test('missed days wait, and handled ones do not come back', () {
      final now = DateTime(2027, 1, 8, 9);
      expect(fare(doneUntil: DateTime(2027, 1, 5)).dueDates(now), [
        DateTime(2027, 1, 6),
        DateTime(2027, 1, 7),
        DateTime(2027, 1, 8),
      ]);
      expect(fare(doneUntil: DateTime(2027, 1, 8)).dueDates(now), isEmpty);
      expect(
        fare(doneUntil: DateTime(2027, 1, 8)).nextDue(now),
        DateTime(2027, 1, 9),
      );
    });

    test('the first date counts when nothing was handled yet', () {
      expect(fare().dueDates(start), [DateTime(2027, 1, 1)]);
    });

    test('nothing while paused, and never for favorites', () {
      final now = DateTime(2027, 1, 8);
      expect(fare(paused: true).dueDates(now), isEmpty);
      expect(fare(paused: true).nextDue(now), isNull);
      const lunch = Template(title: 'Lunch', amount: 120, category: 'Food');
      expect(lunch.rule, isNull);
      expect(lunch.dueDates(now), isEmpty);
      expect(lunch.nextDue(now), isNull);
    });
  });

  group('Monthly bills from before version 4.3', () {
    test('are due on the same days as before', () {
      for (final day in [1, 15, 30, 31]) {
        for (final paid in ['', '2027-2']) {
          final old = bill(day: day, lastPaid: paid);
          for (var d = 1; d <= 28; d++) {
            final now = DateTime(2027, 2, d, 20);
            expect(
              old.dueDates(now).isNotEmpty,
              oldIsDue(old, now),
              reason: 'day $day, paid "$paid", on $d February',
            );
          }
        }
      }
    });

    test('show as Monthly', () {
      expect(bill().rule!.kind, RepeatKind.monthly);
      expect(bill().nextDue(DateTime(2027, 1, 2)), DateTime(2027, 1, 15));
      expect(
        bill(doneUntil: DateTime(2027, 1, 31)).nextDue(DateTime(2027, 1, 2)),
        DateTime(2027, 2, 15),
      );
    });

    test('can be read without the new fields', () {
      final old = Template.fromMap({
        'title': 'Internet',
        'amount': 1500,
        'category': 'Bills',
        'due_day': 15,
        'last_paid': '2026-12',
      });
      expect(old.dueDay, 15);
      expect(old.repeat, isNull);
      expect(old.doneUntil, isNull);
      expect(old.paused, isFalse);
    });
  });

  test('The database upgrade only adds, and knows both months', () {
    final statements = repeatUpgrade(DateTime(2027, 1, 5));
    expect(statements.join(), isNot(contains('DROP')));
    expect(statements.join(), isNot(contains('DELETE')));
    expect(statements.last, contains("WHEN '2027-1' THEN '2027-01-31'"));
    expect(statements.last, contains("ELSE '2026-12-31'"));
  });
}
