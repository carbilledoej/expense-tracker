import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'backup_data.dart';
import 'bill_reminder.dart';
import 'budget_history.dart';
import 'database.dart';
import 'expense.dart';
import 'goals_data.dart';
import 'look.dart';
import 'quick_add.dart';
import 'recap_data.dart';
import 'reminder.dart';
import 'safe_file.dart';
import 'wallet_data.dart';

String _today() => DateTime.now().toIso8601String().substring(0, 10);

Future<bool> _save(String name, String text) async {
  final result = await FilePicker.saveFile(
    fileName: name,
    bytes: Uint8List.fromList(utf8.encode(text)),
  );
  return result != null; // null means the user cancelled
}

/// Runs a part that must not stop the expenses from being saved or restored.
Future<T?> _optional<T>(String name, Future<T?> Function() run) async {
  try {
    return await run();
  } catch (error) {
    debugPrint('$name error: $error');
    return null;
  }
}

/// Null when there are no goals or the file is damaged.
Future<Goals?> _currentGoals() => _optional('Goals', loadGoals);

/// Saves everything to a file that can be restored.
Future<bool> saveBackup(
  List<Expense> expenses,
  double? budget,
  BudgetHistory budgets,
) async {
  final now = DateTime.now();
  final data = BackupData(
    savedAt: now,
    expenses: expenses,
    budget: budget,
    budgets: budgets,
    templates: await getTemplates(),
    goals: await _currentGoals(),
    savings: await loadSavings(),
    wallet: await _optional('Wallet', loadWallet),
    look: look.value,
    reminder: await _optional('Reminder', reminderForBackup),
    billReminder: await _optional('Bill reminder', loadBillReminder),
  );

  final saved = await _save('expense_backup_${_today()}.json', data.toText());
  if (saved) {
    // For "Last backup" on the More page.
    await _optional<void>('Backup date', () async {
      await writeSafely(await _dateFile, now.toIso8601String());
    });
  }
  return saved;
}

Future<File> get _dateFile async =>
    File(p.join(await getDatabasesPath(), 'last_backup.txt'));

/// When the last backup was saved. Null before the first one since
/// version 4.2.
Future<DateTime?> lastBackupDate() async {
  final file = await _dateFile;
  if (!await file.exists()) return null;
  return DateTime.tryParse(await file.readAsString());
}

/// Saves a spreadsheet copy. It is for viewing and cannot be restored.
Future<bool> exportCsv(List<Expense> expenses, String name) {
  String cell(String value) {
    // Stops a title such as "=1+1" from running as a spreadsheet formula.
    final safe = value.startsWith(RegExp(r'[=+\-@]')) ? "'$value" : value;
    return '"${safe.replaceAll('"', '""')}"';
  }

  final rows = [
    'Date,Title,Category,Amount',
    for (final e in expenses)
      '${e.date.toIso8601String().substring(0, 10)},'
          '${cell(e.title)},${cell(e.category)},'
          '${e.amount.toStringAsFixed(2)}',
  ];

  // The first character tells Excel the file is UTF-8.
  return _save(name, '\uFEFF${rows.join('\r\n')}');
}

/// Lets the user choose a backup and reads all of it. Changes nothing.
/// Returns null if the user cancels.
Future<RestorePreview?> pickBackup() async {
  final file = await FilePicker.pickFile();
  if (file == null) return null;

  return RestorePreview(
    data: BackupData.fromText(utf8.decode(await file.readAsBytes())),
    onPhone: await ExpenseDatabase.instance.getExpenses(),
    templates: await getTemplates(),
  );
}

/// Adds the expenses in a backup that are not in the database yet.
/// Nothing is deleted or overwritten.
Future<({int added, double? budget})> applyBackup(BackupData data) async {
  final before = await ExpenseDatabase.instance.getExpenses();
  final missing = missingExpenses(before, data.expenses);
  final db = await ExpenseDatabase.instance.database;

  // All of them are added, or none.
  await db.transaction((txn) async {
    for (final e in missing) {
      await txn.insert('expenses', e.toMap());
    }
  });

  await _optional<void>('Wallet', () async {
    final check = walletAfterRestore(
      current: await loadWallet(),
      backup: data.wallet,
      before: before,
      after: await ExpenseDatabase.instance.getExpenses(),
    );
    if (check != null) await saveWallet(check);
  });

  for (final t in missingTemplates(await getTemplates(), data.templates)) {
    await saveTemplate(t);
  }

  final goals = data.goals;
  if (goals != null) {
    final current = await _currentGoals();
    await saveGoals(current == null ? goals : current.mergedWith(goals));
  }

  if (data.budgets.isNotEmpty) {
    // Budgets already on this phone win.
    await saveBudgetHistory({...data.budgets, ...await loadBudgetHistory()});
  }

  if (data.savings.isNotEmpty) {
    // Amounts already on this phone win.
    await saveSavings({...data.savings, ...await loadSavings()});
  }

  // Also only when nothing was chosen on this phone.
  await _optional<void>('Look', () async {
    final backupLook = data.look;
    if (backupLook == null || await lookSaved()) return;
    await saveLook(backupLook);
    look.value = backupLook;
  });

  await _optional<void>('Reminder', () async {
    final time = data.reminder;
    if (time != null) await reminderFromBackup(time);
  });

  await _optional<void>('Bill reminder', () async {
    final bills = data.billReminder;
    if (bills != null) await billReminderFromBackup(bills);
  });

  return (added: missing.length, budget: data.budget);
}
