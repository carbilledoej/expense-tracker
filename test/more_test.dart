import 'dart:io';

import 'package:expense_tracker/backup_data.dart';
import 'package:expense_tracker/bill_reminder.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/friend_page.dart';
import 'package:expense_tracker/more.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:expense_tracker/records_screens.dart';
import 'package:expense_tracker/wallet.dart';
import 'package:expense_tracker/wallet_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String peso(double amount) => 'P${amount.toStringAsFixed(2)}';

Expense spend(int id, double amount, DateTime date) => Expense(
      id: id,
      title: 'Item $id',
      amount: amount,
      category: 'Food',
      date: date,
    );

void screenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget more({List<Expense>? expenses, required MoreStatus status}) =>
    MaterialApp(
      home: MoreScreen(
        expenses: () => expenses,
        formatPeso: peso,
        onBackUp: () async => true,
        onChanged: () async {},
        onRestored: (_) async {},
        loadStatus: () async => status,
      ),
    );

const nothing = (
  lastCheck: null,
  reminder: null,
  bills: null,
  lastBackup: null,
);

/// Opens [screen] and gives what it returns to [onClosed].
Widget opener(Widget screen, void Function(Object?) onClosed) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: FilledButton(
            onPressed: () async => onClosed(
              await Navigator.push<Object?>(
                context,
                MaterialPageRoute(builder: (_) => screen),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );

void main() {
  test('The version is the one in pubspec.yaml', () {
    final version = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((line) => line.startsWith('version:'));
    expect(version, startsWith('version: $appVersion+'));
  });

  test('Dates are told simply', () {
    final now = DateTime(2027, 1, 2, 1);
    expect(shortDate(DateTime(2027, 1, 1), now), '1 Jan');
    expect(shortDate(DateTime(2026, 12, 28), now), '28 Dec 2026');
    expect(daysAgo(DateTime(2027, 1, 2), now), 'today');
    expect(daysAgo(DateTime(2027, 1, 1, 23), now), 'yesterday');
    expect(daysAgo(DateTime(2026, 12, 21), now), '12 days ago');
  });

  testWidgets('More tells the status of each tool', (tester) async {
    screenSize(tester, const Size(412, 1400));
    final now = DateTime.now();
    await tester.pumpWidget(
      more(
        expenses: [],
        status: (
          lastCheck: now,
          reminder: const TimeOfDay(hour: 20, minute: 0),
          bills: const BillReminder(on: true),
          lastBackup: now,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Last check: ${shortDate(now, now)}'), findsOneWidget);
    expect(find.text('8:00 PM, tap to change'), findsOneWidget);
    expect(find.text('2 days before, 8:00 AM'), findsOneWidget);
    for (final s in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(s.value, isTrue);
    }
    expect(find.text('Last backup: today'), findsOneWidget);
    expect(find.text('AlkanSaya $appVersion'), findsOneWidget);
  });

  testWidgets('Without expenses, only Restore and settings work', (
    tester,
  ) async {
    screenSize(tester, const Size(412, 1400));
    await tester.pumpWidget(more(status: nothing));
    await tester.pumpAndSettle();

    bool enabled(String title) => tester
        .widget<ListTile>(
          find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
        )
        .enabled;
    expect(find.text('No backup yet'), findsOneWidget);
    // The daily reminder and the bill reminders.
    expect(find.text('Off'), findsNWidgets(2));
    // An empty backup must not be saved by mistake.
    expect(enabled('Back up'), isFalse);
    expect(enabled('Wallet check'), isFalse);
    expect(enabled('Export CSV'), isFalse);
    expect(enabled('Restore'), isTrue);
  });

  group('Wallet check', () {
    final last = WalletCheck(
      cash: 2000,
      date: DateTime(2026, 12, 28),
      lastId: 1,
    );
    final expenses = [
      spend(3, 400, DateTime(2026, 12, 30)),
      spend(2, 1450, DateTime(2026, 12, 29)),
      spend(1, 999, DateTime(2026, 12, 1)),
    ];

    for (final record in [true, false]) {
      testWidgets(
        record ? 'saves missing cash as Untracked' : 'can finish without it',
        (tester) async {
          screenSize(tester, const Size(412, 915));
          WalletCheck? saved;
          Expense? added;
          Object? message;
          await tester.pumpWidget(
            opener(
              WalletScreen(
                last: last,
                expenses: expenses,
                formatPeso: peso,
                save: (check) async => saved = check,
                insert: (expense) async {
                  added = expense;
                  return 4;
                },
              ),
              (result) => message = result,
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();

          Future<void> answer(String text, String button) async {
            await tester.enterText(find.byType(TextField), text);
            await tester.tap(find.text(button));
            await tester.pumpAndSettle();
          }

          expect(find.text('Tanong 1 of 3'), findsOneWidget);
          await answer('', 'Next');
          expect(find.text('I-type muna ang amount.'), findsOneWidget);
          await answer('1,430', 'Next');
          await answer('1000', 'Next');
          expect(find.textContaining('P1850.00'), findsOneWidget);
          await answer('9999', 'Tingnan ang result');
          expect(find.textContaining('Hindi puwedeng higit'), findsOneWidget);
          await answer('400', 'Tingnan ang result');

          expect(find.text('P120.00'), findsOneWidget);
          expect(find.text('P1550.00'), findsOneWidget);
          // Nothing is saved before a choice is made.
          expect(saved, isNull);

          await tester.tap(
            find.text(record ? 'Save as Untracked' : 'Finish without saving it'),
          );
          await tester.pumpAndSettle();

          expect(added?.amount, record ? 120 : null);
          expect(saved!.cash, 1430);
          expect(saved!.lastId, record ? 4 : 3);
          expect(message, 'Wallet check saved.');
        },
      );
    }

    testWidgets('"Wala" counts as zero, and back keeps the answers', (
      tester,
    ) async {
      screenSize(tester, const Size(412, 915));
      WalletCheck? saved;
      await tester.pumpWidget(
        opener(
          WalletScreen(
            last: last,
            expenses: expenses,
            formatPeso: peso,
            save: (check) async => saved = check,
          ),
          (_) {},
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      // 2000 minus 1850 is what should be left.
      await tester.enterText(find.byType(TextField), '150');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('150'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wala akong natanggap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wala, puro cash'));
      await tester.pumpAndSettle();
      expect(find.text('Ayos! Tugma ang cash at records mo.'), findsOneWidget);
      expect(saved!.cash, 150);
      expect(saved!.lastId, 3);
    });

    testWidgets('The first check only asks for the cash', (tester) async {
      screenSize(tester, const Size(412, 915));
      WalletCheck? saved;
      await tester.pumpWidget(
        opener(
          WalletScreen(
            last: null,
            expenses: expenses,
            formatPeso: peso,
            save: (check) async => saved = check,
          ),
          (_) {},
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '500');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved!.cash, 500);
      expect(find.text('Open'), findsOneWidget);
    });

    test('knows when cash matches or is more', () {
      WalletResult result(double actual) =>
          WalletResult(start: 0.1, added: 0.2, spent: 0, actual: actual);
      expect(result(0.3).missing, 0);
      expect(result(1.3).missing, -1);
    });
  });

  testWidgets('Restore shows what will be added first', (tester) async {
    screenSize(tester, const Size(412, 915));
    final one = spend(1, 10, DateTime(2026, 12, 1));
    final two = spend(2, 20, DateTime(2026, 12, 2));
    const bill = Template(title: 'Internet', amount: 1, category: 'Bills');
    Object? sure;
    await tester.pumpWidget(
      opener(
        RestoreScreen(
          preview: RestorePreview(
            data: BackupData(
              expenses: [one, two],
              savedAt: DateTime(2026, 12, 19),
              templates: const [bill],
            ),
            onPhone: [one],
            templates: const [],
          ),
        ),
        (result) => sure = result,
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('From your 19 December 2026 backup'), findsOneWidget);
    expect(find.text('New favorites and bills'), findsOneWidget);
    await tester.tap(find.text('Add 1 expense'));
    await tester.pumpAndSettle();
    expect(sure, isTrue);
  });

  testWidgets('CSV holds this month or everything', (tester) async {
    screenSize(tester, const Size(412, 915));
    final now = DateTime.now();
    final expenses = [
      spend(1, 10, now),
      spend(2, 20, DateTime(now.year - 1, now.month)),
    ];
    var exported = <Expense>[];
    // False keeps the screen open, like cancelling the file picker.
    await tester.pumpWidget(
      MaterialApp(
        home: ExportScreen(
          expenses: expenses,
          export: (chosen, name) async {
            exported = chosen;
            return false;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Export 1 expense'));
    await tester.pumpAndSettle();
    expect(exported, [expenses.first]);

    await tester.tap(find.text('Everything'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export 2 expenses'));
    await tester.pumpAndSettle();
    expect(exported, expenses);
  });

  testWidgets('Large text fits on a small phone', (tester) async {
    screenSize(tester, const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    for (final screen in [
      const BackupDoneScreen(count: 128),
      const ExportScreen(expenses: []),
      WalletResultScreen(
        result: const WalletResult(
          start: 2000,
          added: 1000,
          spent: 1450,
          actual: 1430,
        ),
        since: DateTime(2026, 12, 28),
        formatPeso: peso,
      ),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(more(expenses: [], status: nothing));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
