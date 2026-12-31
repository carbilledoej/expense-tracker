import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'budget_history.dart';
import 'expense.dart';
import 'safe_file.dart';

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// One line under "What helped" or "What to watch".
typedef RecapNote = ({String title, String detail, String value});

/// The summary of one month, worked out from the records each time, so a
/// late entry is counted too.
class Recap {
  const Recap({
    required this.month,
    required this.total,
    required this.previousTotal,
    required this.categories,
    required this.biggest,
    required this.budget,
    required this.recordedDays,
    required this.helped,
    required this.watch,
  });

  final DateTime month;
  final double total;

  /// Null when the month before has no expenses.
  final double? previousTotal;

  /// Totals per category, largest first.
  final List<MapEntry<String, double>> categories;

  /// Null when the month has no expenses.
  final Expense? biggest;

  /// Null when no budget is known for the month.
  final double? budget;

  /// Days with an expense or marked "No spend".
  final int recordedDays;

  final List<RecapNote> helped;
  final List<RecapNote> watch;

  int get days => DateTime(month.year, month.month + 1, 0).day;

  /// What is left from the budget, negative when over it. Null without a
  /// budget, or without expenses, so an empty month is not shown as savings.
  double? get left =>
      budget == null || biggest == null ? null : budget! - total;
}

Iterable<Expense> _inMonth(List<Expense> expenses, DateTime month) =>
    expenses.where(
      (e) => e.date.year == month.year && e.date.month == month.month,
    );

Map<String, double> _byCategory(Iterable<Expense> expenses) {
  final totals = <String, double>{};
  for (final e in expenses) {
    totals[e.category] = (totals[e.category] ?? 0) + e.amount;
  }
  return totals;
}

/// The months that have a recap: ended, with expenses. Newest first.
List<DateTime> recapMonths(List<Expense> expenses, DateTime now) {
  final current = DateTime(now.year, now.month);
  final months = {
    for (final e in expenses)
      if (e.date.isBefore(current)) DateTime(e.date.year, e.date.month),
  };
  return months.toList()..sort((a, b) => b.compareTo(a));
}

/// [noSpend] holds days such as 2026-12-31.
Recap buildRecap({
  required List<Expense> expenses,
  required BudgetHistory budgets,
  required Set<String> noSpend,
  required DateTime month,
  required String Function(double) formatPeso,
}) {
  final items = _inMonth(expenses, month).toList();
  final total = items.fold<double>(0, (sum, e) => sum + e.amount);

  final beforeMonth = DateTime(month.year, month.month - 1);
  final beforeName = monthNames[beforeMonth.month - 1];
  final before = _inMonth(expenses, beforeMonth).toList();
  final previousTotal = before.isEmpty
      ? null
      : before.fold<double>(0, (sum, e) => sum + e.amount);

  final totals = _byCategory(items);
  final categories = totals.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  Expense? biggest;
  for (final e in items) {
    if (biggest == null || e.amount > biggest.amount) biggest = e;
  }

  String dayOf(DateTime d) => d.toIso8601String().substring(0, 10);
  final spentDays = {for (final e in items) dayOf(e.date)};
  final prefix = budgetKey(month);
  final noSpendDays = noSpend
      .where((d) => d.startsWith(prefix) && !spentDays.contains(d))
      .length;

  // How each category changed. Only with a month to compare.
  final changes = <MapEntry<String, double>>[];
  if (previousTotal != null && items.isNotEmpty) {
    final old = _byCategory(before);
    for (final category in {...totals.keys, ...old.keys}) {
      final change = (totals[category] ?? 0) - (old[category] ?? 0);
      if (change.abs() >= 0.005) changes.add(MapEntry(category, change));
    }
    changes.sort((a, b) => a.value.compareTo(b.value));
  }
  final down = changes.where((c) => c.value < 0).toList();
  final up = changes.where((c) => c.value > 0).toList();

  RecapNote wentDown(MapEntry<String, double> c) => (
        title: '${c.key} went down',
        detail: 'Compared with $beforeName',
        value: '−${formatPeso(-c.value)}',
      );

  final helped = <RecapNote>[
    if (down.isNotEmpty) wentDown(down.first),
    if (noSpendDays > 0)
      (
        title: noSpendDays == 1
            ? '1 no-spend day'
            : '$noSpendDays no-spend days',
        detail: 'Days you marked on Goals',
        value: '✓',
      ),
    if (down.length > 1) wentDown(down[1]),
  ].take(2).toList();

  String share(double amount) => '${(amount / total * 100).round()}%';
  final top = categories.isEmpty ? null : categories.first;
  final rise = up.isEmpty ? null : up.last; // the largest rise

  final watch = <RecapNote>[
    if (rise != null)
      (
        title: '${rise.key} went up',
        detail: rise.key == top?.key
            ? 'Your biggest category, ${share(top!.value)} of spending'
            : 'Compared with $beforeName',
        value: '+${formatPeso(rise.value)}',
      ),
    if (top != null && top.key != rise?.key)
      (
        title: '${top.key} took the biggest share',
        detail: '${share(top.value)} of spending',
        value: formatPeso(top.value),
      ),
  ];

  return Recap(
    month: month,
    total: total,
    previousTotal: previousTotal,
    categories: categories,
    biggest: biggest,
    budget: plannedBudget(budgets, month),
    recordedDays: {
      ...spentDays,
      ...noSpend.where((d) => d.startsWith(prefix)),
    }.length,
    helped: helped,
    watch: watch,
  );
}

/// The amounts the user says they really saved, by month, such as
/// {'2026-12': 1500}.
typedef Savings = Map<String, double>;

Savings savingsFromMap(Map<String, dynamic> map) =>
    map.map((key, value) => MapEntry(key, (value as num).toDouble()));

Future<File> _file(String name) async =>
    File(p.join(await getDatabasesPath(), name));

Future<Savings> loadSavings() async {
  final file = await _file('savings.json');
  if (!await file.exists()) return {};
  try {
    return savingsFromMap(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  } on FormatException catch (error) {
    // A damaged file cannot be repaired, so start again.
    debugPrint('Savings file is damaged: $error');
    await keepDamaged(file);
    return {};
  }
}

Future<void> saveSavings(Savings savings) async {
  await writeSafely(await _file('savings.json'), jsonEncode(savings));
}

/// The last month whose recap card was opened or dismissed. Empty if none.
Future<String> loadRecapSeen() async {
  final file = await _file('recap_seen.txt');
  return await file.exists() ? await file.readAsString() : '';
}

Future<void> saveRecapSeen(String month) async {
  await writeSafely(await _file('recap_seen.txt'), month);
}
