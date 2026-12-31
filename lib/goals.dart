import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'main.dart';

String _day(DateTime d) => d.toIso8601String().substring(0, 10);

// Built from year, month and day so it stays correct across clock changes.
DateTime _daysAgo(DateTime d, int n) => DateTime(d.year, d.month, d.day - n);

/// Days in a row with a record. Today does not break the streak until it ends.
int streak(Set<String> recorded, DateTime now) {
  var day = recorded.contains(_day(now)) ? now : _daysAgo(now, 1);
  var count = 0;
  while (recorded.contains(_day(day))) {
    count++;
    day = _daysAgo(day, 1);
  }
  return count;
}

/// Goals tab. Settings are kept in goals.json, not in the database.
class GoalsView extends StatefulWidget {
  const GoalsView({
    super.key,
    required this.expenses,
    required this.formatPeso,
  });

  final List<Expense> expenses;
  final String Function(double) formatPeso;

  @override
  State<GoalsView> createState() => _GoalsViewState();
}

class _GoalsViewState extends State<GoalsView> {
  Set<String> _noSpend = {};
  Map<String, double> _limits = {};
  int _target = 3;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<File> get _file async =>
      File(p.join(await getDatabasesPath(), 'goals.json'));

  Future<void> _load() async {
    try {
      final file = await _file;
      if (await file.exists()) {
        final data =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        _noSpend = (data['noSpend'] as List).cast<String>().toSet();
        _limits = (data['limits'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble()));
        _target = data['target'] as int;
      }
      if (mounted) setState(() => _loaded = true);
    } catch (error) {
      // Stay unloaded, so a damaged file is not overwritten.
      debugPrint('Goals loading error: $error');
    }
  }

  Future<void> _change(VoidCallback update) async {
    setState(update);
    try {
      await (await _file).writeAsString(jsonEncode({
        'noSpend': _noSpend.toList(),
        'limits': _limits,
        'target': _target,
      }));
    } catch (error) {
      debugPrint('Goals saving error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save.')),
      );
    }
  }

  /// Adds a limit, or edits [current] when given.
  Future<void> _setLimit([MapEntry<String, double>? current]) async {
    final result = await showDialog<MapEntry<String, double>>(
      context: context,
      builder: (_) => LimitDialog(current: current),
    );
    if (result != null && mounted) {
      await _change(() => _limits[result.key] = result.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: Text('Loading goals...'));

    final now = DateTime.now();
    final today = _day(now);
    final spent = widget.expenses.map((e) => _day(e.date)).toSet();
    final days = streak({...spent, ..._noSpend}, now);

    // Monday to today. A day with an expense is not a no-spend day.
    final week = [
      for (var i = 0; i < now.weekday; i++) _day(_daysAgo(now, i)),
    ];
    final done = week
        .where((d) => _noSpend.contains(d) && !spent.contains(d))
        .length;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: const TextStyle(fontSize: 20)),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.local_fire_department,
                color: Colors.orange, size: 40),
            title: Text('$days-day streak'),
            subtitle: const Text(
              'Record an expense or mark no spend each day.',
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (spent.contains(today))
          const Text('Today is recorded.')
        else
          FilledButton.icon(
            onPressed: () => _change(() {
              _noSpend.contains(today)
                  ? _noSpend.remove(today)
                  : _noSpend.add(today);
            }),
            icon: Icon(
              _noSpend.contains(today) ? Icons.undo : Icons.check,
            ),
            label: Text(
              _noSpend.contains(today)
                  ? 'Undo no spend today'
                  : 'No spend today',
            ),
          ),
        heading('No-Spend Days This Week'),
        Card(
          child: ListTile(
            title: Text(
              done >= _target
                  ? 'Challenge complete! $done of $_target'
                  : '$done of $_target days',
            ),
            subtitle: LinearProgressIndicator(
              value: (done / _target).clamp(0.0, 1.0),
            ),
            trailing: DropdownButton<int>(
              value: _target,
              items: [
                for (var n = 1; n <= 7; n++)
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (n) {
                if (n != null) _change(() => _target = n);
              },
            ),
          ),
        ),
        heading('Monthly Limits'),
        if (_limits.isEmpty) const Text('No limits yet.'),
        for (final limit in _limits.entries)
          Builder(
            builder: (context) {
              final used = widget.expenses
                  .where((e) =>
                      e.category == limit.key &&
                      e.date.year == now.year &&
                      e.date.month == now.month)
                  .fold<double>(0, (sum, e) => sum + e.amount);
              final over = used > limit.value;
              return Card(
                child: ListTile(
                  onTap: () => _setLimit(limit),
                  title: Text(over ?'${limit.key}: over limit' : limit.key),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        value: (used / limit.value).clamp(0.0, 1.0),
                        color: over
                            ? Theme.of(context).colorScheme.error
                            : Colors.teal,
                      ),
                      Text(
                        '${widget.formatPeso(used)} of '
                        '${widget.formatPeso(limit.value)}',
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit),
                        onPressed: () => _setLimit(limit),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.delete),
                        onPressed: () =>
                            _change(() => _limits.remove(limit.key)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        TextButton.icon(
          onPressed: () => _setLimit(),
          icon: const Icon(Icons.add),
          label: const Text('Set a category limit'),
        ),
      ],
    );
  }
}

class LimitDialog extends StatefulWidget {
  const LimitDialog({super.key, this.current});

  /// The limit being edited, or null when adding one.
  final MapEntry<String, double>? current;

  @override
  State<LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<LimitDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    // Shows 5000 instead of 5000.0.
    text: widget.current?.value.toString().replaceFirst(RegExp(r'\.0$'), ''),
  );
  late String _category = widget.current?.key ?? expenseCategories.first;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double? get _value => double.tryParse(_amount.text.replaceAll(',', '').trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.current == null ? 'Category Limit' : 'Edit $_category Limit',
      ),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          children: [
            if (widget.current == null)
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: expenseCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => _category = v ?? _category,
              ),
            TextFormField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Monthly limit',
                prefixText: '₱ ',
              ),
              validator: (_) {
                final n = _value;
                return n == null || !n.isFinite || n <= 0
                    ? 'Enter an amount greater than zero'
                    : null;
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
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, MapEntry(_category, _value!));
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
