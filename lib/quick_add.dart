import 'package:material_ui/material_ui.dart';

import 'database.dart';
import 'expense.dart';
import 'goals.dart' show dayKey;
import 'repeat.dart';
import 'theme.dart';
import 'widgets.dart';

/// A saved expense: a favorite, a monthly bill with a due day, or one that
/// repeats in another way.
class Template {
  const Template({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.dueDay,
    this.lastPaid = '',
    this.repeat,
    this.doneUntil,
    this.paused = false,
  });

  final int? id;
  final String title;
  final double amount;
  final String category;
  final int? dueDay; // only for monthly bills
  final String lastPaid; // month, such as 2026-12

  /// Null for favorites and for monthly bills, which use [dueDay].
  final Repeat? repeat;

  /// Everything due up to this day was recorded or skipped.
  final DateTime? doneUntil;
  final bool paused;

  /// How it repeats. Null means favorite.
  Repeat? get rule {
    final day = dueDay;
    if (repeat != null || day == null) return repeat;
    // Any month with 31 days works as the start.
    return Repeat(start: DateTime(2020, 1, day), unit: RepeatUnit.month);
  }

  /// The dates that still wait for an answer, oldest first.
  List<DateTime> dueDates(DateTime now) {
    final rule = this.rule;
    if (rule == null || paused) return const [];
    return rule.dates(after: handledUntil(now), until: now);
  }

  /// The next date after today. Null for favorites and paused ones.
  DateTime? nextDue(DateTime now) {
    final rule = this.rule;
    if (rule == null || paused) return null;
    final handled = handledUntil(now);
    return rule.next(handled.isAfter(now) ? handled : now);
  }

  /// An expense that was just saved and repeats from its date.
  factory Template.repeating(Expense expense, Repeat rule) {
    // Plain Monthly is a monthly bill, so the bill reminders cover it.
    final monthly = rule.kind == RepeatKind.monthly;
    final item = Template(
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      dueDay: monthly ? rule.start.day : null,
      repeat: monthly ? null : rule,
    );
    return item._with(doneUntil: item.answered(expense.date));
  }

  Template _with({required DateTime doneUntil}) => Template(
        id: id,
        title: title,
        amount: amount,
        category: category,
        dueDay: dueDay,
        lastPaid: lastPaid,
        repeat: repeat,
        doneUntil: doneUntil,
        paused: paused,
      );

  /// The new [doneUntil] after everything up to [day] was recorded or
  /// skipped. A monthly bill is done for that whole month, also when it is
  /// paid early.
  DateTime answered(DateTime day) {
    final until =
        dueDay == null ? day : DateTime(day.year, day.month + 1, 0);
    final done = doneUntil;
    return done != null && done.isAfter(until) ? done : until;
  }

  /// The last day that needs no answer anymore.
  DateTime handledUntil(DateTime now) {
    final done = doneUntil;
    if (done != null) return done;
    final start = repeat?.start;
    if (start != null) {
      return DateTime(start.year, start.month, start.day - 1);
    }
    // A bill from before version 4.3, such as in an old backup.
    return lastPaid == monthKey(now)
        ? DateTime(now.year, now.month + 1, 0)
        : DateTime(now.year, now.month, 0);
  }

  static String monthKey(DateTime d) => '${d.year}-${d.month}';

  Map<String, Object?> toMap() => {
        'title': title,
        'amount': amount,
        'category': category,
        'due_day': dueDay,
        'last_paid': lastPaid,
        'repeat_rule': repeat?.toText(),
        'done_until': doneUntil == null ? null : dayKey(doneUntil!),
        'paused': paused ? 1 : 0,
      };

  factory Template.fromMap(Map<String, Object?> map) {
    // These are missing in backups from before version 4.3.
    final rule = map['repeat_rule'] as String?;
    final done = map['done_until'] as String?;
    return Template(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      dueDay: map['due_day'] as int?,
      lastPaid: map['last_paid'] as String? ?? '',
      repeat: rule == null ? null : Repeat.fromText(rule),
      doneUntil: done == null ? null : DateTime.parse(done),
      paused: map['paused'] == 1,
    );
  }
}

Future<List<Template>> getTemplates() async {
  final db = await ExpenseDatabase.instance.database;
  // Favorites first, then monthly bills by due day, then the other repeats.
  final rows = await db.query(
    'templates',
    orderBy: 'repeat_rule IS NOT NULL, due_day, title',
  );
  return rows.map(Template.fromMap).toList();
}

Future<void> saveTemplate(Template t) async {
  final db = await ExpenseDatabase.instance.database;
  final map = t.toMap();
  if (t.rule != null && t.doneUntil == null) {
    // Written down, so it stays due after the month ends.
    map['done_until'] = dayKey(t.handledUntil(DateTime.now()));
  }
  if (t.id == null) {
    await db.insert('templates', map);
  } else {
    await db.update('templates', map, where: 'id = ?', whereArgs: [t.id]);
  }
}

/// Records [expenses] and marks [t] as answered up to [day]. Without
/// expenses it is skipped. All of it is saved, or none.
/// Returns the IDs of the new expenses, for [undoAnswer].
Future<List<int>> answerDue(
  Template t,
  DateTime day,
  List<Expense> expenses,
) async {
  final db = await ExpenseDatabase.instance.database;
  return db.transaction((txn) async {
    final ids = <int>[
      for (final expense in expenses)
        await txn.insert('expenses', expense.toMap()),
    ];
    await txn.update(
      'templates',
      {'done_until': dayKey(t.answered(day))},
      where: 'id = ?',
      whereArgs: [t.id],
    );
    return ids;
  });
}

/// Takes back an answer: removes only the expenses it added, and [t], as it
/// was before the answer, is due again.
Future<void> undoAnswer(Template t, List<int> ids) async {
  final db = await ExpenseDatabase.instance.database;
  await db.transaction((txn) async {
    for (final id in ids) {
      await txn.delete('expenses', where: 'id = ?', whereArgs: [id]);
    }
    await txn.update(
      'templates',
      {'done_until': dayKey(t.handledUntil(DateTime.now()))},
      where: 'id = ?',
      whereArgs: [t.id],
    );
  });
}

/// Lists saved expenses. Tapping one returns it to the dashboard.
class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key});

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  List<Template> _items = [];

  @override
  void initState() {
    super.initState();
    _run(() async {});
  }

  /// Runs a database change, then reloads the list.
  Future<void> _run(Future<void> Function() change) async {
    try {
      await change();
      final items = await getTemplates();
      if (mounted) setState(() => _items = items);
    } catch (error) {
      debugPrint('Template error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong.')),
      );
    }
  }

  Future<void> _edit([Template? item]) async {
    final result = await showDialog<Template>(
      context: context,
      builder: (_) => TemplateDialog(item: item),
    );
    if (result != null) await _run(() => saveTemplate(result));
  }

  Future<void> _delete(Template item) => _run(() async {
        final db = await ExpenseDatabase.instance.database;
        await db.delete('templates', where: 'id = ?', whereArgs: [item.id]);
      });

  static String _howOften(Template item) {
    final day = item.dueDay;
    return day == null
        ? item.rule?.label ?? 'Favorite'
        : 'Monthly, day $day';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Add'),
        backgroundColor: context.colors.header,
        foregroundColor: context.colors.onHeader,
        scrolledUnderElevation: 0,
      ),
      body: _items.isEmpty
          ? const Center(child: Text('Tap + to save a favorite or bill.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: _items.map((item) {
                return ListTile(
                  leading: CategoryIcon(item.category),
                  title: Text(item.title),
                  subtitle: Text(
                    '₱${item.amount.toStringAsFixed(2)} '
                    '• ${_howOften(item)}',
                  ),
                  onTap: () => Navigator.pop(context, item),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) =>
                        action == 'edit' ? _edit(item) : _delete(item),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Remove')),
                    ],
                  ),
                );
              }).toList(),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _edit,
        tooltip: 'New',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TemplateDialog extends StatefulWidget {
  const TemplateDialog({super.key, this.item});

  final Template? item;

  @override
  State<TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<TemplateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.item?.title);
  late final _amount = TextEditingController(
    text: widget.item?.amount.toStringAsFixed(2),
  );
  late final _day = TextEditingController(
    text: widget.item?.dueDay?.toString() ?? '1',
  );
  late String _category = widget.item?.category ?? 'Food';
  late bool _monthly = widget.item?.dueDay != null;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _day.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      Template(
        id: widget.item?.id,
        title: _title.text.trim(),
        amount: double.parse(_amount.text.trim()),
        category: _category,
        dueDay: _monthly ? int.parse(_day.text.trim()) : null,
        lastPaid: widget.item?.lastPaid ?? '',
        // The switch replaces any other way to repeat.
        repeat: _monthly ? null : widget.item?.repeat,
        doneUntil: _monthly || widget.item?.repeat != null
            ? widget.item?.doneUntil
            : null,
        paused: widget.item?.paused ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'New' : 'Edit'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a title' : null,
            ),
            TextFormField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Usual amount'),
              validator: (v) {
                final n = double.tryParse((v ?? '').trim());
                return n == null || !n.isFinite || n <= 0
                    ? 'Enter an amount greater than zero'
                    : null;
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: expenseCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => _category = v ?? _category,
            ),
            SwitchListTile(
              title: const Text('Monthly bill'),
              value: _monthly,
              onChanged: (v) => setState(() => _monthly = v),
            ),
            if (_monthly)
              TextFormField(
                controller: _day,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Due day (1-31)'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 1 || n > 31 ? 'Enter 1 to 31' : null;
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
