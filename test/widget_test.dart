import 'package:expense_tracker/budget_chart.dart';
import 'package:expense_tracker/budget_dialog.dart';
import 'package:expense_tracker/budget_history.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/expense_form.dart';
import 'package:expense_tracker/goals.dart';
import 'package:expense_tracker/goals_data.dart';
import 'package:expense_tracker/home.dart';
import 'package:expense_tracker/home_widget.dart';
import 'package:expense_tracker/mascot.dart';
import 'package:expense_tracker/motion.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:expense_tracker/welcome.dart';
import 'package:flutter/services.dart';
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
            onQuickAdd: () {},
            monthCount: 3,
            onMonthCount: (_) {},
          ),
        ),
      ),
    );

    // Ends only if every animation on Home comes to rest.
    await tester.pumpAndSettle();

    expect(find.text('P150'), findsWidgets);
    expect(find.text('P50 over your P100 budget'), findsOneWidget);
    expect(find.byKey(const Key('overspent')), findsOneWidget);
    expect(find.text(moodMessage(Mood.sad)), findsOneWidget);
  });

  testWidgets('Favorites on Home shows favorites and bills', (tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Template? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeView(
            expenses: const [],
            budget: null,
            formatPeso: (amount) => 'P$amount',
            onQuickAdd: () {},
            monthCount: 3,
            onMonthCount: (_) {},
            templates: const [
              Template(title: 'Lunch', amount: 200, category: 'Food'),
              Template(
                title: 'Water',
                amount: 200,
                category: 'Bills',
                dueDay: 1,
              ),
              Template(
                title: 'Electric',
                amount: 1500,
                category: 'Bills',
                dueDay: 20,
              ),
            ],
            onTemplate: (item) => tapped = item,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Favorites'), findsOneWidget);
    expect(
      find.text('I-tap para mabilis ma-record ang lagi mong gastos.'),
      findsOneWidget,
    );
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);
    await tester.tap(find.text('Electric'));
    expect(tapped?.dueDay, 20);
  });

  testWidgets('The + on the home screen widget is handled once', (
    tester,
  ) async {
    const channel = MethodChannel('alkansaya/widget');
    var waiting = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method != 'takeAdd') return null;
      final add = waiting;
      waiting = false;
      return add;
    });

    var added = 0;
    listenToHomeWidget(() => added++);
    await tester.pump();
    expect(added, 1);

    listenToHomeWidget(() => added++);
    await tester.pump();
    expect(added, 1);

    channel.setMethodCallHandler(null);
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('Numbers count from the old value to the new one', (
    tester,
  ) async {
    Widget count(double value, {bool still = false}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: CountUp(value, format: (n) => n.toStringAsFixed(2)),
          ),
        );
    double shown() =>
        double.parse(tester.widget<Text>(find.byType(Text)).data!);

    await tester.pumpWidget(count(100.25));
    expect(shown(), 0);
    await tester.pumpAndSettle();
    expect(shown(), 100.25);

    await tester.pumpWidget(count(200));
    await tester.pump(const Duration(milliseconds: 100));
    expect(shown(), inExclusiveRange(100.25, 200));
    await tester.pumpAndSettle();
    expect(shown(), 200);

    // With animations turned off, the number is there at once.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(count(300, still: true));
    expect(shown(), 300);
  });

  testWidgets('Confetti and screen changes do not block taps', (tester) async {
    final taps = <String>[];
    Widget screen(String name) => MaterialApp(
          home: Stack(
            fit: StackFit.expand,
            children: [
              ScreenFade(
                child: ColoredBox(
                  key: ValueKey(name),
                  color: Colors.white,
                  child: Center(
                    child: TextButton(
                      onPressed: () => taps.add(name),
                      child: Text(name),
                    ),
                  ),
                ),
              ),
              const Confetti(play: true),
            ],
          ),
        );

    await tester.pumpWidget(screen('one'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('one'));

    await tester.pumpWidget(screen('two'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('two'));

    expect(taps, ['one', 'two']);
    await tester.pumpAndSettle();
    expect(find.text('one'), findsNothing);
  });

  testWidgets('Welcome shows the slogan and opens the app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: WelcomeScreen(next: (_) => const Text('dashboard'))),
    );
    expect(find.text('AlkanSaya'), findsOneWidget);
    expect(find.text(slogan), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('dashboard'), findsOneWidget);
    expect(find.text(slogan), findsNothing);
  });

  testWidgets('Budget question fits with and without a budget', (
    tester,
  ) async {
    final taps = <String>[];
    Widget prompt(double? budget, double lastSpent) => MaterialApp(
          home: Scaffold(
            body: BudgetPrompt(
              month: 'January',
              lastMonth: 'December',
              lastSpent: lastSpent,
              budget: budget,
              formatPeso: (amount) => 'P${amount.toStringAsFixed(0)}',
              onSet: () => taps.add('set'),
              onDone: () => taps.add('done'),
            ),
          ),
        );

    await tester.pumpWidget(prompt(null, 0));
    expect(find.text('Set a budget for January?'), findsOneWidget);
    await tester.tap(find.text('Set budget'));
    await tester.tap(find.text('Not now'));

    await tester.pumpWidget(prompt(20000, 3550));
    expect(
      find.text('Keep P20000 as your budget for January?'),
      findsOneWidget,
    );
    expect(find.text('You spent P3550 in December.'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.tap(find.text('Keep'));

    expect(taps, ['set', 'done', 'set', 'done']);
  });

  test('A budget stays until the next change', () {
    final history = budgetHistoryFromMap(
      {'2026-12': 20000, '2027-03': 15000, '2027-05': null},
    );
    double? planned(int year, int month) =>
        plannedBudget(history, DateTime(year, month));

    expect(planned(2026, 11), isNull); // before the first saved budget
    expect(planned(2026, 12), 20000);
    expect(planned(2027, 2), 20000);
    expect(planned(2027, 3), 15000);
    expect(planned(2027, 6), isNull); // removed in May
  });

  test('Graph scale uses round amounts', () {
    expect(chartScale(20000), (step: 5000.0, count: 4));
    expect(chartScale(4500), (step: 2000.0, count: 3));
    expect(chartScale(0), (step: 10.0, count: 4));

    expect(shortAmount(0, 20000), '0');
    expect(shortAmount(7500, 7500), '7,500');
    expect(shortAmount(2500, 10000), '2.5K');
    expect(shortAmount(20000, 20000), '20K');
    expect(shortAmount(1500000, 2000000), '1.5M');
  });

  test('Amounts on the bars are short', () {
    expect(compactPeso(850), '₱850');
    expect(compactPeso(20000), '₱20K');
    expect(compactPeso(68049), '₱68K');
    expect(compactPeso(68150.5), '₱68.2K');
    expect(compactPeso(1500000), '₱1.5M');
  });

  testWidgets('Budget graph shows the amounts of a tapped month', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Widget chart(int count) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BudgetChart(
                months: [
                  for (var i = count - 1; i >= 0; i--)
                    MonthSpending(
                      DateTime(2027, 3 - i),
                      spent: i == 1 ? 150 : 40,
                      budget: i < 2 ? 100 : null,
                    ),
                ],
                formatPeso: (amount) => 'P${amount.toStringAsFixed(0)}',
              ),
            ),
          ),
        );

    await tester.pumpWidget(chart(3));
    await tester.pumpAndSettle();
    expect(find.text('P60 left'), findsOneWidget);
    // The amounts on top of the bars of the current month.
    expect(find.text('₱100'), findsOneWidget);
    expect(find.text('₱40'), findsOneWidget);

    await tester.tap(
      find.bySemanticsLabel('Feb 2027: spent P150, budget P100'),
      warnIfMissed: false, // the graph around it takes the tap
    );
    await tester.pump();
    expect(find.text('P50 over budget'), findsOneWidget);
    expect(find.text('₱150'), findsOneWidget);
    expect(find.text('₱40'), findsNothing);

    await tester.tap(
      find.bySemanticsLabel('Jan 2027: spent P40, no budget saved'),
      warnIfMissed: false, // the graph around it takes the tap
    );
    await tester.pump();
    expect(find.text('No budget saved for this month'), findsOneWidget);

    for (final count in [6, 12, 24]) {
      await tester.pumpWidget(chart(count));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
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
