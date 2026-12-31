import 'package:expense_tracker/budget_dialog.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/expense_form.dart';
import 'package:expense_tracker/goals.dart';
import 'package:expense_tracker/goals_data.dart';
import 'package:expense_tracker/home.dart';
import 'package:expense_tracker/mascot.dart';
import 'package:expense_tracker/motion.dart';
import 'package:expense_tracker/welcome.dart';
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

    // Ends only if every animation on Home comes to rest.
    await tester.pumpAndSettle();

    expect(find.text('P150'), findsWidgets);
    expect(find.text('P50 over your P100 budget'), findsOneWidget);
    expect(find.text(moodMessage(Mood.sad)), findsOneWidget);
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
    expect(find.text('Expense Tracker'), findsOneWidget);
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
