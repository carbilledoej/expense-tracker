import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'main.dart';
import 'quick_add.dart';

String _today() => DateTime.now().toIso8601String().substring(0, 10);

Future<bool> _save(String name, String text) async {
  final result = await FilePicker.saveFile(
    fileName: name,
    bytes: Uint8List.fromList(utf8.encode(text)),
  );
  return result != null; // null means the user cancelled
}

/// Saves every expense and the budget to a file that can be restored.
Future<bool> saveBackup(List<Expense> expenses, double? budget) async {
  final templates = await getTemplates();
  final data = {
    'budget': budget,
    'templates': templates.map((t) => t.toMap()).toList(),
    'expenses': expenses.map((e) => e.toMap()).toList(),
  };
  return _save('expense_backup_${_today()}.json', jsonEncode(data));
}

/// Saves a spreadsheet copy. It is for viewing and cannot be restored.
Future<bool> exportCsv(List<Expense> expenses) {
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
  return _save('expenses_${_today()}.csv', '\uFEFF${rows.join('\r\n')}');
}

String _key(Expense e) =>
    jsonEncode([e.title, e.amount, e.category, e.date.toIso8601String()]);

/// Adds the expenses in a backup that are not in the database yet.
/// Nothing is deleted or overwritten. Returns null if the user cancels.
Future<({int added, double? budget})?> restoreBackup() async {
  final file = await FilePicker.pickFile();
  if (file == null) return null;

  final data = jsonDecode(utf8.decode(await file.readAsBytes()))
      as Map<String, dynamic>;

  // Read the whole file first, so a damaged file changes nothing.
  final incoming = (data['expenses'] as List)
      .map((row) => Expense.fromMap({...row as Map<String, dynamic>, 'id': 0}))
      .toList();

  final templates = (data['templates'] as List? ?? [])
      .map((row) => Template.fromMap(row as Map<String, dynamic>))
      .toList();

  // Count what we already have, so identical entries are not doubled.
  final existing = <String, int>{};
  for (final e in await ExpenseDatabase.instance.getExpenses()) {
    existing.update(_key(e), (n) => n + 1, ifAbsent: () => 1);
  }

  var added = 0;
  final db = await ExpenseDatabase.instance.database;

  await db.transaction((txn) async {
    for (final e in incoming) {
      final left = existing[_key(e)] ?? 0;
      if (left > 0) {
        existing[_key(e)] = left - 1;
        continue;
      }
      await txn.insert('expenses', e.toMap());
      added++;
    }
  });

  final saved = (await getTemplates()).map((t) => t.title).toSet();
  for (final t in templates) {
    if (!saved.contains(t.title)) await saveTemplate(t);
  }

  return (added: added, budget: (data['budget'] as num?)?.toDouble());
}
