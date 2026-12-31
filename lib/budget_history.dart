import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'safe_file.dart';

/// The budget of each month in which it was set or changed, such as
/// {'2026-12': 20000}. Null means the budget was removed. A budget stays
/// until the next change, so months without a change are not listed.
typedef BudgetHistory = Map<String, double?>;

/// The key of a month, such as 2026-12. Keys sort from old to new.
String budgetKey(DateTime d) => d.toIso8601String().substring(0, 7);

/// The planned budget of [month]. Null when there was none, or when the
/// month is older than the first saved budget.
double? plannedBudget(BudgetHistory history, DateTime month) {
  final wanted = budgetKey(month);
  String? latest;
  for (final key in history.keys) {
    if (key.compareTo(wanted) > 0) continue;
    if (latest == null || key.compareTo(latest) > 0) latest = key;
  }
  return latest == null ? null : history[latest];
}

BudgetHistory budgetHistoryFromMap(Map<String, dynamic> map) =>
    map.map((key, value) => MapEntry(key, (value as num?)?.toDouble()));

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'budget_history.json'));

Future<BudgetHistory> loadBudgetHistory() async {
  final file = await _file;
  if (!await file.exists()) return {};
  try {
    return budgetHistoryFromMap(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  } on FormatException catch (error) {
    // A damaged file cannot be repaired, so start again.
    debugPrint('Budget history is damaged: $error');
    await keepDamaged(file);
    return {};
  }
}

Future<void> saveBudgetHistory(BudgetHistory history) async {
  await writeSafely(await _file, jsonEncode(history));
}
