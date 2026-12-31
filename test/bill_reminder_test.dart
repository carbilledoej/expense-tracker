import 'package:expense_tracker/bill_reminder.dart';
import 'package:expense_tracker/bill_reminder_screen.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Template bill(int? day, {String title = 'Internet', String lastPaid = ''}) =>
    Template(
      title: title,
      amount: 1500,
      category: 'Bills',
      dueDay: day,
      lastPaid: lastPaid,
    );

void main() {
  const normal = BillReminder(on: true);

  List<DateTime> times(
    Template template,
    DateTime now, {
    BillReminder setting = normal,
    int months = 3,
  }) =>
      [
        for (final alert
            in billAlerts([template], setting, now, months: months))
          alert.at,
      ];

  test('The default is 2 days before at 8:00 AM, and off', () {
    expect(const BillReminder().on, isFalse);
    expect(times(bill(15), DateTime(2027, 1, 1)), [
      DateTime(2027, 1, 13, 8),
      DateTime(2027, 2, 13, 8),
      DateTime(2027, 3, 13, 8),
    ]);
  });

  test('A bill early in the month is reminded in the month before', () {
    expect(times(bill(1), DateTime(2026, 12, 20), months: 2), [
      DateTime(2026, 12, 30, 8),
    ]);
  });

  test('Day 31 uses the last day of short months', () {
    expect(
      times(
        bill(31),
        DateTime(2027, 1, 1),
        setting: const BillReminder(on: true, daysBefore: 0),
      ),
      [
        DateTime(2027, 1, 31, 8),
        DateTime(2027, 2, 28, 8),
        DateTime(2027, 3, 31, 8),
      ],
    );
  });

  test('Paid bills, favorites and past times are left out', () {
    final now = DateTime(2027, 1, 10);
    expect(
      times(bill(15, lastPaid: '2027-1'), now, months: 2),
      [DateTime(2027, 2, 13, 8)],
    );
    expect(times(bill(null), now), isEmpty);
    // The reminder of the 11th was on the 9th.
    expect(times(bill(11), now, months: 2), [DateTime(2027, 2, 9, 8)]);
  });

  test('The soonest reminder comes first', () {
    final alerts = billAlerts(
      [bill(20, title: 'Water'), bill(10, title: 'Rent')],
      normal,
      DateTime(2027, 1, 1),
      months: 1,
    );
    expect(alerts.map((a) => a.bill.title), ['Rent', 'Water']);
  });

  test('The notification says when, without the amount', () {
    expect(billAlertTitle('Rent', 0), 'Rent is due today');
    expect(billAlertTitle('Rent', 1), 'Rent is due tomorrow');
    expect(billAlertTitle('Rent', 2), 'Rent is due in 2 days');
  });

  testWidgets('Choosing the days returns the setting', (tester) async {
    tester.view.physicalSize = const Size(412, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    BillReminder? value;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () async => value = await Navigator.push<BillReminder>(
                context,
                MaterialPageRoute(
                  builder: (_) => BillReminderScreen(
                    current: const BillReminder(),
                    templates: [bill(15)],
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('8:00 AM'), findsOneWidget);
    expect(find.textContaining('Susunod: Internet'), findsOneWidget);

    await tester.tap(find.text('5 days before'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(value!.on, isTrue);
    expect(value!.daysBefore, 5);
    expect(value!.time, const TimeOfDay(hour: 8, minute: 0));
  });

  testWidgets('Without bills it tells how to add one', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: BillReminderScreen(current: BillReminder(), templates: []),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Wala ka pang monthly bill'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
