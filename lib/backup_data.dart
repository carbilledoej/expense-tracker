import 'dart:convert';

import 'bill_reminder.dart';
import 'budget_history.dart';
import 'expense.dart';
import 'goals_data.dart';
import 'look.dart';
import 'quick_add.dart';
import 'recap_data.dart';
import 'wallet_data.dart';

/// Everything in a backup file. Parts that an older version did not save
/// are empty or null.
class BackupData {
  const BackupData({
    required this.expenses,
    this.savedAt,
    this.budget,
    this.budgets = const {},
    this.templates = const [],
    this.goals,
    this.savings = const {},
    this.wallet,
    this.look,
    this.reminder,
    this.billReminder,
  });

  final List<Expense> expenses;
  final DateTime? savedAt;
  final double? budget;
  final BudgetHistory budgets;
  final List<Template> templates;
  final Goals? goals;
  final Savings savings;
  final WalletCheck? wallet;
  final Look? look;

  /// The time of the daily reminder, such as 20:0. Null when it is off.
  final String? reminder;
  final BillReminder? billReminder;

  String toText() => jsonEncode({
        'savedAt': savedAt?.toIso8601String(),
        'budget': budget,
        'budgets': budgets,
        'savings': savings,
        'goals': goals?.toMap(),
        'templates': templates.map((t) => t.toMap()).toList(),
        // Without the expense IDs, which mean nothing on another phone.
        'wallet': wallet == null
            ? null
            : {
                'cash': wallet!.cash,
                'date': wallet!.date.toIso8601String(),
              },
        'look': look?.toMap(),
        'reminder': reminder,
        'billReminder': billReminder?.toMap(),
        'expenses': expenses.map((e) => e.toMap()).toList(),
      });

  /// Reads the whole file, or throws when any part of it is damaged.
  factory BackupData.fromText(String text) {
    final data = jsonDecode(text) as Map<String, dynamic>;
    Map<String, dynamic>? part(String name) =>
        data[name] as Map<String, dynamic>?;

    final savedAt = data['savedAt'] as String?;
    final goals = part('goals'); // since version 3.0
    final wallet = part('wallet'); // since version 4.2, like the look
    final look = part('look');
    final bills = part('billReminder');

    return BackupData(
      savedAt: savedAt == null ? null : DateTime.parse(savedAt),
      expenses: (data['expenses'] as List)
          .map((row) =>
              Expense.fromMap({...row as Map<String, dynamic>, 'id': 0}))
          .toList(),
      budget: (data['budget'] as num?)?.toDouble(),
      budgets: budgetHistoryFromMap(part('budgets') ?? {}), // since 3.6
      templates: (data['templates'] as List? ?? [])
          .map((row) => Template.fromMap(row as Map<String, dynamic>))
          .toList(),
      goals: goals == null ? null : Goals.fromMap(goals),
      savings: savingsFromMap(part('savings') ?? {}), // since version 3.8
      wallet: wallet == null
          ? null
          : WalletCheck.fromMap(wallet, savedOn: DateTime.now()),
      look: look == null ? null : Look.fromMap(look),
      reminder: data['reminder'] as String?,
      billReminder: bills == null ? null : BillReminder.fromMap(bills),
    );
  }
}

/// What a restore would add, shown before anything changes.
class RestorePreview {
  RestorePreview({
    required this.data,
    required List<Expense> onPhone,
    required List<Template> templates,
  })  : missing = missingExpenses(onPhone, data.expenses).length,
        newTemplates = missingTemplates(templates, data.templates).length;

  final BackupData data;
  final int missing;
  final int newTemplates;

  int get inFile => data.expenses.length;
}

/// The favorites and bills of a backup whose title is not on this phone.
List<Template> missingTemplates(
  List<Template> onPhone,
  List<Template> inBackup,
) {
  final titles = {for (final t in onPhone) t.title};
  return inBackup.where((t) => !titles.contains(t.title)).toList();
}

String _key(Expense e) =>
    jsonEncode([e.title, e.amount, e.category, e.date.toIso8601String()]);

/// The expenses of a backup that are not on this phone. Identical entries
/// are counted, so two equal expenses stay two.
List<Expense> missingExpenses(List<Expense> onPhone, List<Expense> inBackup) {
  final existing = <String, int>{};
  for (final e in onPhone) {
    existing.update(_key(e), (n) => n + 1, ifAbsent: () => 1);
  }

  final missing = <Expense>[];
  for (final e in inBackup) {
    final left = existing[_key(e)] ?? 0;
    if (left > 0) {
      existing[_key(e)] = left - 1;
    } else {
      missing.add(e);
    }
  }
  return missing;
}
