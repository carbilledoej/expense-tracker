import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/goals.dart';
import 'package:expense_tracker/goals_data.dart';
import 'package:expense_tracker/home.dart';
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
}
