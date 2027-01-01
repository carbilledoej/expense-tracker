import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'expense.dart';
import 'friend_page.dart';
import 'mascot.dart';
import 'quick_add.dart';
import 'repeat.dart';
import 'theme.dart';
import 'widgets.dart';

/// Such as "3 days" or, when it is not daily, "2 beses".
String _times(Template item, int count) =>
    item.rule?.kind == RepeatKind.daily ? '$count days' : '$count beses';

/// Such as "Pamasahe (3 days), Grocery at Internet".
String dueNames(List<Template> due, DateTime now) {
  final names = [
    for (final item in due.take(3))
      switch (item.dueDates(now).length) {
        > 1 && final count => '${item.title} (${_times(item, count)})',
        _ => item.title,
      },
    if (due.length > 3) '${due.length - 3} pa',
  ];
  if (names.length < 2) return names.join();
  return '${names.take(names.length - 1).join(', ')} at ${names.last}';
}

/// The card on Home when something waits for an answer.
class DueCard extends StatelessWidget {
  const DueCard({
    super.key,
    required this.due,
    required this.onOpen,
    required this.onLater,
  });

  final List<Template> due;
  final VoidCallback onOpen;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const label = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

    return Card(
      color: Color.alphaBlend(
        colors.save.withValues(alpha: 0.25),
        colors.background,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${due.length} ang due na, nabayaran mo na ba?',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '${dueNames(due, DateTime.now())}. '
              'Hindi pa kasama sa total mo.',
            ),
            const SizedBox(height: 10),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton(
                    onPressed: onOpen,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: colors.save,
                      foregroundColor: colors.onSave,
                    ),
                    child: const Text('Tingnan', style: label),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onLater,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      backgroundColor: colors.background,
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    ),
                    child: const FittedBox(child: Text('Mamaya', style: label)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks about each due expense: Record or Skip. Nothing is recorded by
/// itself. Returns true for "Balik sa Home".
class DueScreen extends StatefulWidget {
  const DueScreen({
    super.key,
    required this.due,
    required this.now,
    required this.formatPeso,
    this.onAnswer = answerDue,
    this.onUndo = undoAnswer,
  });

  final List<Template> due;
  final DateTime now;
  final String Function(double) formatPeso;

  /// Saves an answer. Tests replace these two.
  final Future<List<int>> Function(Template, DateTime, List<Expense>) onAnswer;
  final Future<void> Function(Template, List<int>) onUndo;

  @override
  State<DueScreen> createState() => _DueScreenState();
}

class _DueScreenState extends State<DueScreen> {
  // The ones that were answered.
  final Set<Template> _done = {};

  @override
  Widget build(BuildContext context) {
    final finished = _done.length == widget.due.length;

    return FriendPage(
      title: 'Due na',
      mood: finished ? Mood.jump : Mood.happy,
      message: finished
          ? 'Ayos! Updated na ang records mo.'
          : 'I-record lang ang talagang binayaran mo.',
      actions: [
        if (finished)
          MainAction(
            'Balik sa Home',
            onPressed: () => Navigator.pop(context, true),
          ),
      ],
      children: [
        for (final item in widget.due)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DueItem(
              item: item,
              now: widget.now,
              formatPeso: widget.formatPeso,
              onAnswer: widget.onAnswer,
              onUndo: widget.onUndo,
              onDone: (done) => setState(
                () => done ? _done.add(item) : _done.remove(item),
              ),
            ),
          ),
      ],
    );
  }
}

class _DueItem extends StatefulWidget {
  const _DueItem({
    required this.item,
    required this.now,
    required this.formatPeso,
    required this.onAnswer,
    required this.onUndo,
    required this.onDone,
  });

  final Template item;
  final DateTime now;
  final String Function(double) formatPeso;
  final Future<List<int>> Function(Template, DateTime, List<Expense>) onAnswer;
  final Future<void> Function(Template, List<int>) onUndo;
  final ValueChanged<bool> onDone;

  @override
  State<_DueItem> createState() => _DueItemState();
}

class _DueItemState extends State<_DueItem> {
  late final List<DateTime> _dates = widget.item.dueDates(widget.now);
  late final _amount = TextEditingController(
    text: widget.item.amount.toStringAsFixed(2).replaceFirst('.00', ''),
  );

  // The dates that were not paid.
  final Set<DateTime> _off = {};

  // The IDs of the recorded expenses. Null until answered, empty for Skip.
  List<int>? _answer;
  bool _busy = false;

  double get _each => double.tryParse(_amount.text) ?? 0;
  int get _count => _dates.length - _off.length;
  double get _total => _each * _count;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() change) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await change();
    } catch (error) {
      debugPrint('Due expense error: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Something went wrong.')),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save(List<Expense> expenses) => _run(() async {
        FocusScope.of(context).unfocus();
        final ids = await widget.onAnswer(widget.item, _dates.last, expenses);
        if (!mounted) return;
        _answer = ids;
        widget.onDone(true);
      });

  Future<void> _record() => _save([
        for (final date in _dates)
          if (!_off.contains(date))
            Expense(
              title: widget.item.title,
              amount: _each,
              category: widget.item.category,
              date: date,
            ),
      ]);

  Future<void> _undo() => _run(() async {
        await widget.onUndo(widget.item, _answer!);
        if (!mounted) return;
        _answer = null;
        widget.onDone(false);
      });

  String get _when {
    final label = widget.item.rule?.label ?? '';
    if (_dates.length > 1) return '$label, ${_times(widget.item, _dates.length)}';
    final ago = daysAgo(_dates.single, widget.now);
    return ago.endsWith('ago')
        ? '$label, due ${shortDate(_dates.single, widget.now)}'
        : '$label, due $ago';
  }

  String get _recordLabel {
    final total = widget.formatPeso(_total);
    if (_dates.length == 1) return 'Record';
    final days = widget.item.rule?.kind == RepeatKind.daily
        ? _count == 1 ? ' day' : ' days'
        : '';
    return _count == 0 ? 'Record' : 'Record $_count$days, $total';
  }

  /// Such as Wed 6, or 30 Dec when the dates are in different months.
  String _dateLabel(DateTime date) {
    final first = _dates.first;
    final last = _dates.last;
    return first.year == last.year && first.month == last.month
        ? '${weekdayNames[date.weekday - 1]} ${date.day}'
        : shortDate(date, widget.now);
  }

  Widget _amountField() {
    return TextField(
      controller: _amount,
      onChanged: (_) => setState(() {}),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        // At most two decimals, as on the number pad.
        FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}\.?\d{0,2}')),
      ],
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      decoration: InputDecoration(
        prefixText: '₱',
        isDense: true,
        labelText: 'Amount',
        filled: true,
        fillColor: context.colors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _dateChips() {
    final colors = context.colors;
    return Wrap(
      spacing: 8,
      children: [
        for (final date in _dates)
          FilterChip(
            label: Text(
              _dateLabel(date),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                decoration:
                    _off.contains(date) ? TextDecoration.lineThrough : null,
              ),
            ),
            selected: !_off.contains(date),
            selectedColor: colors.key,
            backgroundColor: colors.background,
            onSelected: (on) => setState(
              () => on ? _off.remove(date) : _off.add(date),
            ),
          ),
      ],
    );
  }

  Widget _buttons() {
    final colors = context.colors;
    const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w800);

    return Row(
      spacing: 8,
      children: [
        Expanded(
          flex: 8,
          child: FilledButton(
            onPressed: _busy || _total <= 0 ? null : _record,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: colors.main,
              foregroundColor: colors.onMain,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_recordLabel, style: label),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: FilledButton(
            onPressed: _busy ? null : () => _save(const []),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              backgroundColor: colors.key,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
            ),
            child: const Text('Skip', style: label),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final answer = _answer;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CategoryIcon(item.category),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(_when),
                    ],
                  ),
                ),
                if (answer == null) ...[
                  const SizedBox(width: 8),
                  SizedBox(width: 112, child: _amountField()),
                ],
              ],
            ),
            if (answer == null) ...[
              if (_dates.length > 1) ...[
                const SizedBox(height: 12),
                const Text('Alisin ang araw na hindi mo binayaran:'),
                _dateChips(),
              ],
              const SizedBox(height: 12),
              _buttons(),
            ] else
              Row(
                children: [
                  const SizedBox(width: 56),
                  Expanded(
                    child: Text(
                      answer.isEmpty
                          ? 'Skipped, walang na-record'
                          : '✓ Recorded, ${widget.formatPeso(_total)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _undo,
                    child: const Text('Undo'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
