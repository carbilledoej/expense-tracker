import 'package:expense_tracker/coins.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/expense_days.dart';
import 'package:expense_tracker/goal_path.dart';
import 'package:expense_tracker/mascot.dart';
import 'package:expense_tracker/money_moments.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Expense spend(String title, double amount, DateTime date) =>
    Expense(title: title, amount: amount, category: 'Food', date: date);

void main() {
  test('Expenses are grouped by day, with no-spend days between', () {
    final days = groupByDay(
      [
        spend('Dinner', 200, DateTime(2027, 1, 6, 19)),
        spend('Lunch', 150, DateTime(2027, 1, 6, 12)),
        spend('Rice', 900, DateTime(2027, 1, 4)),
      ],
      // The 4th has an expense, so it is not a no-spend day.
      {'2027-01-05', '2027-01-04'},
    );

    expect(days.map((d) => d.day), [
      DateTime(2027, 1, 6),
      DateTime(2027, 1, 5),
      DateTime(2027, 1, 4),
    ]);
    expect(days[0].expenses.map((e) => e.title), ['Dinner', 'Lunch']);
    expect(days[1].expenses, isEmpty);
    expect(days[2].expenses.single.amount, 900);
  });

  test('Days are named from today', () {
    final now = DateTime(2027, 1, 1, 9);
    expect(dayTitle(DateTime(2027, 1, 1), now), 'Today');
    expect(dayTitle(DateTime(2026, 12, 31), now), 'Yesterday');
    expect(dayTitle(DateTime(2026, 12, 28), now), 'Mon, 28 December');
  });

  testWidgets('A day shows its total and opens an expense', (tester) async {
    final today = DateTime.now();
    Expense? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExpenseDays(
            days: groupByDay(
              [spend('Dinner', 200, today), spend('Lunch', 150, today)],
              {'2020-01-01'},
            ),
            formatPeso: (amount) => 'P${amount.toStringAsFixed(0)}',
            onTap: (e) => tapped = e,
          ),
        ),
      ),
    );

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('P350'), findsOneWidget);
    expect(find.text('No-spend day, nice!'), findsOneWidget);
    await tester.tap(find.text('Lunch'));
    expect(tapped?.amount, 150);
    await tester.pumpAndSettle();
  });

  test('Money left is at least one coin, and never too many', () {
    expect(coinsFor(-5, 100), 0);
    expect(coinsFor(0, 100), 0);
    expect(coinsFor(1, 10000), 1);
    expect(coinsFor(50, 100), 5);
    expect(coinsFor(100, 100), maxCoins);
    expect(coinsFor(100, 0), 0);
  });

  testWidgets('The friend jumps when the coin arrives', (tester) async {
    Widget message({bool still = false}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: const Material(child: ExpenseSaved('P185')),
          ),
        );
    Mood mood() => tester.widget<Mascot>(find.byType(Mascot)).mood;

    await tester.pumpWidget(message());
    expect(find.text('P185'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CoinSlot), findsOneWidget);
    expect(mood(), Mood.happy);
    await tester.pumpAndSettle();
    expect(find.byType(CoinSlot), findsNothing);
    expect(mood(), Mood.jump);

    // With animations turned off there is no coin.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(message(still: true));
    expect(find.byType(CoinSlot), findsNothing);
    expect(mood(), Mood.jump);
  });

  testWidgets('A coin drops into the alkansya only when asked', (
    tester,
  ) async {
    Widget alkansya(int drops) => MaterialApp(
          home: Center(child: SavingAlkansya(size: 100, drops: drops)),
        );

    await tester.pumpWidget(alkansya(0));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CoinSlot), findsNothing);

    await tester.pumpWidget(alkansya(1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CoinSlot), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(CoinSlot), findsNothing);
  });

  testWidgets('The coin piles come to rest', (tester) async {
    for (var count = 1; count <= maxCoins; count++) {
      await tester.pumpWidget(MaterialApp(home: CoinPiles(count)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('The path fits a narrow phone on every day', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (var today = 0; today < 7; today++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                GoalPath(
                  mood: Mood.happy,
                  today: today,
                  recorded: [for (var i = 0; i < 7; i++) i <= today],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel(RegExp('today, recorded')), findsOneWidget);
    }
  });
}
