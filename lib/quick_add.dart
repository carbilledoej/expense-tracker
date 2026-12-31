import 'package:material_ui/material_ui.dart';

import 'database.dart';
import 'expense.dart';

/// A saved expense: a favorite, or a monthly bill with a due day.
class Template {
  const Template({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.dueDay,
    this.lastPaid = '',
  });

  final int? id;
  final String title;
  final double amount;
  final String category;
  final int? dueDay; // null means favorite
  final String lastPaid; // month, such as 2026-12

  static String monthKey(DateTime d) => '${d.year}-${d.month}';

  bool isDue(DateTime now) {
    if (dueDay == null || lastPaid == monthKey(now)) return false;
    // Day 31 falls on the last day of shorter months.
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return now.day >= dueDay!.clamp(1, lastDay);
  }

  Map<String, Object?> toMap() => {
        'title': title,
        'amount': amount,
        'category': category,
        'due_day': dueDay,
        'last_paid': lastPaid,
      };

  factory Template.fromMap(Map<String, Object?> map) => Template(
        id: map['id'] as int?,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] as String,
        dueDay: map['due_day'] as int?,
        lastPaid: map['last_paid'] as String? ?? '',
      );
}

Future<List<Template>> getTemplates() async {
  final db = await ExpenseDatabase.instance.database;
  final rows = await db.query('templates', orderBy: 'due_day, title');
  return rows.map(Template.fromMap).toList();
}

Future<void> saveTemplate(Template t) async {
  final db = await ExpenseDatabase.instance.database;
  if (t.id == null) {
    await db.insert('templates', t.toMap());
  } else {
    await db.update('templates', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }
}

Future<void> markPaid(Template t) async {
  final db = await ExpenseDatabase.instance.database;
  await db.update(
    'templates',
    {'last_paid': Template.monthKey(DateTime.now())},
    where: 'id = ?',
    whereArgs: [t.id],
  );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Add'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _items.isEmpty
          ? const Center(child: Text('Tap + to save a favorite or bill.'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: _items.map((item) {
                return ListTile(
                  leading: Icon(
                    item.dueDay == null ? Icons.star : Icons.event_repeat,
                    color: Colors.teal,
                  ),
                  title: Text(item.title),
                  subtitle: Text(
                    '₱${item.amount.toStringAsFixed(2)} • '
                    '${item.dueDay == null ? 'Favorite' : 'Monthly, day ${item.dueDay}'}',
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
