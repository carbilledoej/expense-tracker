import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/expense_form.dart';
import 'package:expense_tracker/goals.dart';
import 'package:expense_tracker/goals_data.dart';
import 'package:expense_tracker/home.dart';
import 'package:expense_tracker/mascot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Home shows the total and the budget', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeView(
            expenses: [
              Expense(
                id: 1,
                title: 'Lunch',
                amount: 150,
                category: 'Food',
                date: DateTime.now(),
              ),
            ],
            budget: 100,
            formatPeso: (amount) => 'P${amount.toStringAsFixed(0)}',
            formatDate: (_) => 'today',
            onOpen: (_) {},
            onQuickAdd: () {},
            onSeeAll: () {},
            monthCount: 3,
            onMonthCount: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('P150'), findsWidgets);
    expect(find.text('P50 over your P100 budget'), findsOneWidget);
    expect(find.text(moodMessage(Mood.sad)), findsOneWidget);
  });

  test('Home mood follows the budget, then the record of today', () {
    Mood mood(double spent, double? budget, {bool recorded = true}) =>
        homeMood(spent: spent, budget: budget, recordedToday: recorded);

    expect(mood(79, 100), Mood.happy);
    expect(mood(80, 100), Mood.worried);
    expect(mood(100, 100), Mood.worried);
    expect(mood(101, 100), Mood.sad);
    expect(mood(500, null), Mood.happy);
    expect(mood(10, 100, recorded: false), Mood.sleepy);
    expect(mood(101, 100, recorded: false), Mood.sad);
  });

  test('Goals mood celebrates a finished challenge or a full week', () {
    Mood mood(int done, int streak, {bool recorded = true}) => goalsMood(
          noSpendDays: done,
          target: 3,
          streak: streak,
          recordedToday: recorded,
        );

    expect(mood(3, 1), Mood.celebrate);
    expect(mood(0, 7), Mood.celebrate);
    expect(mood(0, 7, recorded: false), Mood.sleepy);
    expect(mood(0, 0), Mood.happy);
  });

  testWidgets('Every mood can be drawn', (tester) async {
    for (final mood in Mood.values) {
      await tester.pumpWidget(
        MaterialApp(home: Center(child: Mascot(mood, size: 120))),
      );
      expect(tester.takeException(), isNull);
    }
  });

  test('Streak counts back from today, or from yesterday', () {
    final now = DateTime(2027, 1, 2, 9);

    expect(streak({'2027-01-02', '2027-01-01', '2026-12-31'}, now), 3);
    expect(streak({'2027-01-01', '2026-12-31'}, now), 2);
    expect(streak({'2026-12-31'}, now), 0);
  });

  test('Restoring goals keeps the current settings', () {
    const current = Goals(
      noSpend: {'2027-01-01'},
      limits: {'Food': 5000},
      target: 5,
    );
    final backup = Goals.fromMap({
      'noSpend': ['2026-12-30'],
      'limits': {'Food': 500, 'Bills': 15000},
      'target': 2,
    });

    final merged = current.mergedWith(backup);

    expect(merged.noSpend, {'2027-01-01', '2026-12-30'});
    expect(merged.limits, {'Food': 5000, 'Bills': 15000});
    expect(merged.target, 5);
  });

  test('Number pad builds a valid amount', () {
    String type(String keys) => keys.split('').fold('', typeAmount);

    expect(type('1500'), '1500');
    expect(type('0.5'), '0.5');
    expect(type('.5'), '0.5');
    expect(type('007'), '7');
    expect(type('1.2.34'), '1.23');
    expect(type('12$backspaceKey'), '1');
    expect(type(backspaceKey), '');
    expect(showAmount('1234567.5'), '₱1,234,567.5');
    expect(showAmount(''), '₱0');
  });

  testWidgets('Adding needs an amount but not a title', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    FormResult? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.push<FormResult>(
                context,
                MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save expense'));
    await tester.pump();
    expect(find.text('Enter an amount first.'), findsOneWidget);

    await tester.tap(find.text('Bills'));
    for (final key in ['1', '5', '0']) {
      await tester.ensureVisible(find.text(key));
      await tester.tap(find.text(key));
      await tester.pump();
    }
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(result?.expense.amount, 150);
    expect(result?.expense.title, 'Bills');
    expect(result?.expense.category, 'Bills');
  });
}
