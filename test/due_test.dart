import 'package:expense_tracker/bill_reminder.dart';
import 'package:expense_tracker/due.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/expense_form.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:expense_tracker/repeat.dart';
import 'package:expense_tracker/repeat_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// A Friday.
final now = DateTime(2027, 1, 8, 9);

final fare = Template(
  id: 1,
  title: 'Pamasahe',
  amount: 50,
  category: 'Transportation',
  repeat: Repeat(start: DateTime(2027, 1, 5), unit: RepeatUnit.day),
  doneUntil: DateTime(2027, 1, 5),
);

final grocery = Template(
  id: 2,
  title: 'Grocery',
  amount: 800,
  category: 'Food',
  repeat: Repeat(start: DateTime(2027, 1, 1), unit: RepeatUnit.week),
  doneUntil: DateTime(2027, 1, 1),
);

String peso(double amount) => 'P${amount.toStringAsFixed(0)}';

void useTallPhone(WidgetTester tester, [double width = 412]) {
  tester.view.physicalSize = Size(width, 1300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('Answers', () {
    Template internet([DateTime? doneUntil]) => Template(
          title: 'Internet',
          amount: 1500,
          category: 'Bills',
          dueDay: 15,
          doneUntil: doneUntil,
        );

    test('a monthly bill is done for the month, also when paid early', () {
      final paid = internet(DateTime(2026, 12, 31)).answered(now);
      expect(paid, DateTime(2027, 1, 31));
      expect(internet(paid).dueDates(DateTime(2027, 1, 20)), isEmpty);
      expect(internet(paid).nextDue(now), DateTime(2027, 2, 15));
      // Never goes back.
      expect(internet(DateTime(2027, 2, 28)).answered(now),
          DateTime(2027, 2, 28));
    });

    test('an unpaid bill stays due after the month ends', () {
      expect(
        internet(DateTime(2026, 12, 31)).dueDates(DateTime(2027, 2, 16)),
        [DateTime(2027, 1, 15), DateTime(2027, 2, 15)],
      );
    });

    test('other repeats are done up to the day itself', () {
      expect(fare.answered(DateTime(2027, 1, 7)), DateTime(2027, 1, 7));
    });

    test('bill reminders follow the answers', () {
      const setting = BillReminder(on: true);
      final alerts = billAlerts(
        [internet(DateTime(2027, 1, 31)), fare],
        setting,
        now,
        months: 2,
      );
      expect(alerts.map((a) => a.due), [DateTime(2027, 2, 15)]);
    });
  });

  group('A new repeating expense', () {
    Expense rent(DateTime date) =>
        Expense(title: 'Rent', amount: 5000, category: 'Bills', date: date);

    test('Monthly becomes a monthly bill and starts next month', () {
      final date = DateTime(2027, 1, 8, 9);
      final item = Template.repeating(
        rent(date),
        const RepeatChoice(kind: RepeatKind.monthly).from(date)!,
      );
      expect(item.dueDay, 8);
      expect(item.repeat, isNull);
      expect(item.dueDates(DateTime(2027, 2, 7)), isEmpty);
      expect(item.dueDates(DateTime(2027, 2, 8)), [DateTime(2027, 2, 8)]);
    });

    test('The others keep their rule and do not ask for the first date', () {
      final date = DateTime(2027, 1, 8, 9);
      final item = Template.repeating(
        rent(date),
        const RepeatChoice(kind: RepeatKind.daily).from(date)!,
      );
      expect(item.dueDay, isNull);
      expect(item.repeat!.kind, RepeatKind.daily);
      expect(item.dueDates(date), isEmpty);
      expect(item.nextDue(date), DateTime(2027, 1, 9));
    });

    test('One time has no rule', () {
      expect(const RepeatChoice().from(now), isNull);
    });
  });

  test('Days of the month', () {
    expect(
      [1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 31].map(ordinal),
      [
        '1st', '2nd', '3rd', '4th', '11th', '12th', '13th',
        '21st', '22nd', '23rd', '31st',
      ],
    );
  });

  test('Names on the Home card', () {
    expect(dueNames([grocery], now), 'Grocery');
    expect(dueNames([fare, grocery], now), 'Pamasahe (3 days) at Grocery');
    expect(
      dueNames([fare, grocery, grocery, grocery, grocery], now),
      'Pamasahe (3 days), Grocery, Grocery at 2 pa',
    );
  });

  testWidgets('The Home card opens or waits', (tester) async {
    useTallPhone(tester, 320);
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DueCard(
            due: [grocery],
            onOpen: () => taps.add('open'),
            onLater: () => taps.add('later'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tingnan'));
    await tester.tap(find.text('Mamaya'));
    expect(taps, ['open', 'later']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Record leaves out the removed day, and Undo takes it back', (
    tester,
  ) async {
    useTallPhone(tester);
    final saved = <(String, DateTime, List<Expense>)>[];
    final undone = <List<int>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: DueScreen(
          due: [fare, grocery],
          now: now,
          formatPeso: peso,
          onAnswer: (item, day, expenses) async {
            saved.add((item.title, day, expenses));
            return [for (var i = 0; i < expenses.length; i++) 10 + i];
          },
          onUndo: (_, ids) async => undone.add(ids),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.text('Daily, 3 days'), findsOneWidget);
    expect(find.text('Weekly, due today'), findsOneWidget);
    expect(find.text('Record 3 days, P150'), findsOneWidget);

    await tester.tap(find.text('Thu 7'));
    await tester.enterText(find.byType(TextField).first, '60');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record 2 days, P120'));
    await tester.pumpAndSettle();

    final (title, day, expenses) = saved.single;
    expect(title, 'Pamasahe');
    expect(day, DateTime(2027, 1, 8));
    expect(
      expenses.map((e) => e.date),
      [DateTime(2027, 1, 6), DateTime(2027, 1, 8)],
    );
    expect(expenses.map((e) => e.amount), [60, 60]);
    expect(find.text('✓ Recorded, P120'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, [
      [10, 11],
    ]);
    expect(find.text('Record 2 days, P120'), findsOneWidget);
  });

  testWidgets('Skip records nothing, then the screen is finished', (
    tester,
  ) async {
    useTallPhone(tester, 320);
    final saved = <List<Expense>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: DueScreen(
          due: [grocery],
          now: now,
          formatPeso: peso,
          onAnswer: (_, _, expenses) async {
            saved.add(expenses);
            return [];
          },
          onUndo: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Balik sa Home'), findsNothing);

    // Without an amount there is nothing to record.
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(saved.single, isEmpty);
    expect(find.text('Skipped, walang na-record'), findsOneWidget);
    expect(find.text('Balik sa Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Ulitin? on Add expense', () {
    Future<List<FormResult?>> open(
      WidgetTester tester, [
      Expense? expense,
    ]) async {
      final results = <FormResult?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await Navigator.push<FormResult>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExpenseFormScreen(expense: expense),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('is One time until something is picked', (tester) async {
      useTallPhone(tester);
      final results = await open(tester);
      expect(find.text('One time'), findsOneWidget);
      await tester.tap(find.text('5'));
      await tester.tap(find.text('Save expense'));
      await tester.pumpAndSettle();
      expect(results.single!.expense.amount, 5);
      expect(results.single!.repeat, isNull);
    });

    testWidgets('sends the custom choice with the expense', (tester) async {
      useTallPhone(tester, 360);
      final results = await open(tester);
      await tester.tap(find.text('5'));
      await tester.tap(find.text('Ulitin?'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ise-save lang ito ngayon, gaya ng dati.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      // The only day stays on.
      final today = DateTime.now().weekday;
      await tester.tap(find.text(weekdayNames[today - 1]));
      await tester.pumpAndSettle();
      final other = today % 7 + 1;
      await tester.tap(find.text(weekdayNames[other - 1]));
      await tester.tap(find.byTooltip('Dagdagan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Susunod: '), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save expense'));
      await tester.pumpAndSettle();

      final repeat = results.single!.repeat!;
      expect(repeat.every, 2);
      expect(repeat.unit, RepeatUnit.week);
      expect(repeat.weekdays, {today, other});
    });

    testWidgets('is not there for a saved expense or a favorite', (
      tester,
    ) async {
      useTallPhone(tester);
      for (final id in [null, 7]) {
        await tester.pumpWidget(
          MaterialApp(
            home: ExpenseFormScreen(
              key: ValueKey(id),
              expense: Expense(
                id: id,
                title: 'Lunch',
                amount: 120,
                category: 'Food',
                date: now,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Ulitin?'), findsNothing);
      }
    });
  });
}
