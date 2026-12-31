import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/recap.dart';
import 'package:expense_tracker/recap_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String peso(double amount) => 'P${amount.toStringAsFixed(0)}';

Expense spend(String category, double amount, DateTime date) => Expense(
      title: category,
      amount: amount,
      category: category,
      date: date,
    );

final records = [
  spend('Food', 500, DateTime(2026, 12, 1, 8)),
  spend('Shopping', 100, DateTime(2026, 12, 2)),
  spend('Food', 300, DateTime(2026, 11, 30, 23)),
  spend('Shopping', 700, DateTime(2026, 11, 3)),
];

Recap recap(DateTime month, {Set<String> noSpend = const {}}) => buildRecap(
      expenses: records,
      budgets: {'2026-12': 1000},
      noSpend: noSpend,
      month: month,
      formatPeso: peso,
    );

void main() {
  test('Recap compares with the month before', () {
    final december = recap(
      DateTime(2026, 12),
      // The 1st has an expense, so it is not a no-spend day.
      noSpend: {'2026-12-01', '2026-12-05', '2026-11-05'},
    );

    expect(december.total, 600);
    expect(december.previousTotal, 1000);
    expect(december.left, 400);
    expect(december.biggest!.amount, 500);
    expect(december.categories.first.key, 'Food');
    expect(december.recordedDays, 3);
    expect(december.helped.map((n) => n.title), [
      'Shopping went down',
      '1 no-spend day',
    ]);
    expect(december.watch.single.title, 'Food went up');
  });

  test('Recap without a budget, an earlier month or expenses', () {
    final november = recap(DateTime(2026, 11));
    expect(november.budget, isNull);
    expect(november.left, isNull);
    expect(november.previousTotal, isNull);
    expect(november.helped, isEmpty);
    expect(november.watch.single.title, 'Shopping took the biggest share');

    // An empty month is not shown as saving the whole budget.
    final january = recap(DateTime(2027, 1));
    expect(january.left, isNull);
    expect(january.biggest, isNull);
    expect(january.watch, isEmpty);
  });

  test('Only ended months with expenses have a recap', () {
    expect(recapMonths(records, DateTime(2026, 12, 31)), [
      DateTime(2026, 11),
    ]);
    expect(recapMonths(records, DateTime(2027, 1, 1)), [
      DateTime(2026, 12),
      DateTime(2026, 11),
    ]);
  });

  testWidgets('The recap card opens and dismisses', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecapCard(
            month: DateTime(2026, 12),
            onOpen: () => taps.add('open'),
            onDismiss: () => taps.add('dismiss'),
          ),
        ),
      ),
    );

    expect(find.text('Your December recap is ready'), findsOneWidget);
    await tester.tap(find.text('See'));
    await tester.tap(find.byTooltip('Dismiss'));
    expect(taps, ['open', 'dismiss']);
  });

  testWidgets('The amount actually saved can be added', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Savings? stored;
    await tester.pumpWidget(
      MaterialApp(
        home: RecapScreen(
          month: DateTime(2026, 12),
          expenses: records,
          budgets: const {'2026-12': 1000},
          noSpend: const {},
          formatPeso: peso,
          load: () async => {},
          save: (savings) async => stored = savings,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Left from your budget'), findsOneWidget);

    await tester.tap(find.text('Add amount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '1,500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(stored, {'2026-12': 1500});
    expect(find.text('Actually saved: P1500'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
