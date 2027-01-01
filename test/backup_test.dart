import 'dart:convert';
import 'dart:io';

import 'package:expense_tracker/backup_data.dart';
import 'package:expense_tracker/bill_reminder.dart';
import 'package:expense_tracker/expense.dart';
import 'package:expense_tracker/goals_data.dart';
import 'package:expense_tracker/look.dart';
import 'package:expense_tracker/quick_add.dart';
import 'package:expense_tracker/reminder.dart';
import 'package:expense_tracker/repeat.dart';
import 'package:expense_tracker/safe_file.dart';
import 'package:expense_tracker/wallet_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Expense spend(int? id, String title, double amount, DateTime date) => Expense(
      id: id,
      title: title,
      amount: amount,
      category: 'Food',
      date: date,
    );

void main() {
  final lunch = spend(1, 'Lunch', 120.5, DateTime(2026, 12, 20, 12));
  final jeep = spend(2, 'Jeep, "UV" ñ', 15, DateTime(2026, 12, 29, 8));

  test('A backup brings everything back', () {
    final data = BackupData.fromText(
      BackupData(
        savedAt: DateTime(2026, 12, 31, 20),
        expenses: [lunch, jeep],
        budget: 5000,
        budgets: {'2026-11': 4000, '2026-12': null},
        templates: [
          const Template(
            title: 'Internet',
            amount: 1500,
            category: 'Bills',
            dueDay: 15,
            lastPaid: '2026-12',
          ),
          Template(
            title: 'Gym',
            amount: 100,
            category: 'Others',
            repeat: Repeat(
              start: DateTime(2026, 12, 28),
              unit: RepeatUnit.week,
              every: 2,
              weekdays: {5, 1},
            ),
            doneUntil: DateTime(2026, 12, 30),
            paused: true,
          ),
        ],
        goals: const Goals(
          noSpend: {'2026-12-30'},
          limits: {'Food': 3000},
          target: 4,
        ),
        savings: {'2026-11': 800},
        wallet: WalletCheck(
          cash: 2000,
          date: DateTime(2026, 12, 28),
          lastId: 9,
        ),
        look: const Look(season: Season.amihan, friend: Friend.sirena),
        reminder: '20:0',
        billReminder: const BillReminder(on: true, daysBefore: 3),
      ).toText(),
    );

    expect(data.savedAt, DateTime(2026, 12, 31, 20));
    expect(
      data.expenses.map((e) => e.toMap()),
      [lunch.toMap(), jeep.toMap()],
    );
    expect(data.budget, 5000);
    expect(data.budgets, {'2026-11': 4000, '2026-12': null});
    final [internet, gym] = data.templates;
    expect(internet.dueDay, 15);
    expect(internet.lastPaid, '2026-12');
    expect(internet.repeat, isNull);
    expect(gym.repeat!.start, DateTime(2026, 12, 28));
    expect(gym.repeat!.label, 'Every 2 weeks, Mon, Fri');
    expect(gym.doneUntil, DateTime(2026, 12, 30));
    expect(gym.paused, isTrue);
    expect(data.goals!.noSpend, {'2026-12-30'});
    expect(data.goals!.limits, {'Food': 3000});
    expect(data.goals!.target, 4);
    expect(data.savings, {'2026-11': 800});
    expect(data.wallet!.cash, 2000);
    expect(data.wallet!.date, DateTime(2026, 12, 28));
    // IDs of another database must not be used.
    expect(data.wallet!.lastId, 0);
    expect(data.look!.season, Season.amihan);
    expect(data.look!.friend, Friend.sirena);
    expect(data.reminder, '20:0');
    expect(data.billReminder!.on, isTrue);
    expect(data.billReminder!.daysBefore, 3);
    expect(data.billReminder!.time, const TimeOfDay(hour: 8, minute: 0));
  });

  test('Backups of older versions can still be read', () {
    final old = BackupData.fromText(
      jsonEncode({
        'budget': 5000,
        'expenses': [lunch.toMap()],
      }),
    );

    expect(old.expenses.single.title, 'Lunch');
    expect(old.budget, 5000);
    expect(old.templates, isEmpty);
    expect(old.goals, isNull);
    expect(old.wallet, isNull);
    expect(old.look, isNull);
    expect(old.reminder, isNull);
    expect(old.billReminder, isNull);
  });

  test('A damaged backup is refused as a whole', () {
    final good = BackupData(expenses: [lunch, jeep]).toText();
    expect(
      () => BackupData.fromText(good.substring(0, good.length ~/ 2)),
      throwsFormatException,
    );
    expect(
      () => BackupData.fromText('{"expenses":[{"title":"No amount"}]}'),
      throwsA(anything),
    );
  });

  test('Only missing expenses are added, and twins stay two', () {
    expect(missingExpenses([lunch, jeep], [lunch, jeep]), isEmpty);
    expect(missingExpenses([lunch], [lunch, jeep]), [jeep]);
    expect(missingExpenses([lunch], [lunch, lunch]), [lunch]);
    expect(missingExpenses([], [lunch, jeep]), [lunch, jeep]);
  });

  group('Wallet check after a restore', () {
    final check = WalletCheck(
      cash: 1000,
      date: DateTime(2026, 12, 28),
      lastId: 5,
    );
    final snack = spend(6, 'Snack', 50, DateTime(2026, 12, 30));
    // Both were restored, so they have new IDs.
    final oldOne = spend(7, 'Old', 300, DateTime(2026, 12, 1));
    final newOne = spend(8, 'New', 20, DateTime(2026, 12, 29));

    test('does not count old expenses as new spending', () {
      final after = [snack, oldOne, newOne];
      final next = walletAfterRestore(
        current: check,
        backup: null,
        before: [snack],
        after: after,
      )!;

      expect(next.cash, 1000);
      expect(next.recordedSince(after), 70);
      // It is still right after saving and loading.
      final loaded = WalletCheck.fromMap(
        jsonDecode(jsonEncode(next.toMap())) as Map<String, dynamic>,
        savedOn: DateTime(2020),
      );
      expect(loaded.recordedSince(after), 70);
      expect(loaded.date, check.date);
    });

    test('stays the same when nothing old was added', () {
      expect(
        walletAfterRestore(
          current: check,
          backup: null,
          before: [snack],
          after: [snack, newOne],
        ),
        isNull,
      );
    });

    test('comes from the backup on a new phone', () {
      final after = [snack, oldOne, newOne];
      final next = walletAfterRestore(
        current: null,
        backup: WalletCheck(cash: 1000, date: check.date),
        before: [],
        after: after,
      )!;
      expect(next.recordedSince(after), 70);
    });
  });

  test('A wallet check of an older version still works', () {
    final old = WalletCheck.fromMap(
      {'cash': 500, 'lastId': 1},
      savedOn: DateTime(2026, 12, 28),
    );
    expect(old.date, DateTime(2026, 12, 28));
    expect(old.recordedSince([lunch, jeep]), 15);
  });

  test('Reminder times are checked', () {
    expect(parseTime('20:0'), const TimeOfDay(hour: 20, minute: 0));
    expect(parseTime(''), isNull);
    expect(parseTime('25:0'), isNull);
    expect(parseTime('8:x'), isNull);
  });

  test('Saving replaces the text and leaves no draft', () async {
    final folder = await Directory.systemTemp.createTemp('alkansaya');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/goals.json');

    await writeSafely(file, 'first');
    // Not awaited one by one, like quick taps.
    await Future.wait([
      for (var i = 0; i < 20; i++) writeSafely(file, 'text $i'),
    ]);

    expect(await file.readAsString(), 'text 19');
    expect(await folder.list().length, 1);

    await keepDamaged(file);
    expect(await File('${file.path}.damaged').readAsString(), 'text 19');
  });

  test('A failed save does not stop the next one', () async {
    final folder = await Directory.systemTemp.createTemp('alkansaya');
    addTearDown(() => folder.delete(recursive: true));

    await expectLater(
      writeSafely(File('${folder.path}/missing/a.txt'), 'x'),
      throwsA(isA<FileSystemException>()),
    );
    final file = File('${folder.path}/b.txt');
    await writeSafely(file, 'ok');
    expect(await file.readAsString(), 'ok');
  });
}
