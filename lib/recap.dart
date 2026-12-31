import 'package:material_ui/material_ui.dart';

import 'budget_history.dart';
import 'coins.dart';
import 'expense.dart';
import 'mascot.dart';
import 'money_moments.dart';
import 'motion.dart';
import 'recap_data.dart';
import 'season_scene.dart';
import 'theme.dart';
import 'widgets.dart';

/// The small card on Home that opens the recap of the month that ended.
class RecapCard extends StatelessWidget {
  const RecapCard({
    super.key,
    required this.month,
    required this.onOpen,
    required this.onDismiss,
  });

  final DateTime month;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.colors.key,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Your ${monthNames[month.month - 1]} recap is ready',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: onOpen, child: const Text('See')),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: onDismiss,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}

AppBar _recapBar(BuildContext context, String title) {
  return AppBar(
    title: Text(title),
    backgroundColor: context.colors.header,
    foregroundColor: context.colors.onHeader,
    scrolledUnderElevation: 0,
  );
}

/// A title, a quieter line under it, and an amount or button at the end.
class _Line extends StatelessWidget {
  const _Line(this.title, {this.detail, this.value, this.trailing});

  final String title;
  final String? detail;
  final String? value;
  final Widget? trailing;

  static const _bold = TextStyle(fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _bold),
                if (detail != null)
                  Text(
                    detail!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (value != null) Text(value!, style: _bold),
          ?trailing,
        ],
      ),
    );
  }
}

Widget _box(List<Widget> children, {Color? color}) {
  return Card(
    color: color,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

/// The recap of one month.
class RecapScreen extends StatefulWidget {
  const RecapScreen({
    super.key,
    required this.month,
    required this.expenses,
    required this.budgets,
    required this.noSpend,
    required this.formatPeso,
    this.load = loadSavings,
    this.save = saveSavings,
  });

  final DateTime month;
  final List<Expense> expenses;
  final BudgetHistory budgets;
  final Set<String> noSpend;
  final String Function(double) formatPeso;

  // Replaced in tests.
  final Future<Savings> Function() load;
  final Future<void> Function(Savings) save;

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends State<RecapScreen> {
  // Null until loaded, so a failed load never overwrites the file.
  Savings? _savings;

  // Grows with each amount typed as saved, for the coin animation.
  int _drops = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final savings = await widget.load();
      if (mounted) setState(() => _savings = savings);
    } catch (error) {
      debugPrint('Savings loading error: $error');
    }
  }

  Future<void> _setSaved() async {
    final savings = _savings;
    if (savings == null) return;
    final key = budgetKey(widget.month);

    final text = await showDialog<String>(
      context: context,
      builder: (_) => SavedDialog(current: savings[key]),
    );
    if (text == null || !mounted) return;

    // An empty value removes the amount.
    final next = {...savings};
    final amount = double.tryParse(text);
    if (amount == null) {
      next.remove(key);
    } else {
      next[key] = amount;
    }

    try {
      await widget.save(next);
      if (!mounted) return;
      setState(() {
        _savings = next;
        if (amount != null && amount > 0) _drops++;
      });
    } catch (error) {
      debugPrint('Savings saving error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save.')),
      );
    }
  }

  /// What the friend says. It encourages and never scolds.
  (Mood, String) _greeting(Recap recap) {
    final left = recap.left;
    final previous = recap.previousTotal;
    final now = DateTime.now();
    final justEnded = recap.month == DateTime(now.year, now.month - 1);

    if (left != null && left < 0) {
      return (
        Mood.sad,
        justEnded
            ? "It happens. Let's recover this month!"
            : 'It happens. Every month is a fresh start.',
      );
    }
    if (left != null) return (Mood.happy, 'Nice work! You stayed within budget.');
    if (previous != null && recap.total < previous) {
      return (Mood.happy, 'Nice, you spent less than the month before!');
    }
    return (Mood.happy, 'Good job keeping records!');
  }

  String _comparison(Recap recap) {
    final beforeName =
        monthNames[DateTime(recap.month.year, recap.month.month - 1).month - 1];
    final previous = recap.previousTotal;
    if (previous == null) return 'No expenses in $beforeName to compare';

    final change = recap.total - previous;
    if (change.abs() < 0.005) return 'The same as $beforeName';

    final percent = (change.abs() / previous * 100).round();
    return '${widget.formatPeso(change.abs())} '
        '${change < 0 ? 'less' : 'more'} than $beforeName'
        '${percent > 0 ? ' ($percent%)' : ''}';
  }

  /// The friend, with what is left from the budget or why there is no such
  /// amount. Money left lies beside the friend as coins.
  Widget _header(Recap recap) {
    final colors = context.colors;
    final (mood, message) = _greeting(recap);
    final left = recap.left;
    final budget = recap.budget;
    final name = monthNames[recap.month.month - 1];
    final coins =
        left == null || budget == null ? 0 : coinsFor(left, budget);

    return Stack(
      children: [
        const Positioned.fill(
          child: SeasonScene(sky: false, trim: false, ground: 0.74),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: colors.onHeader,
              fontWeight: FontWeight.w700,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(message, style: const TextStyle(fontSize: 17)),
                const SizedBox(height: 10),
                if (left == null)
                  Text(
                    recap.biggest == null
                        ? 'No expenses in $name.'
                        : 'No budget was saved for $name, so there is no '
                            '"left from budget" amount.',
                  )
                else ...[
                  Text(left < 0 ? 'Over your budget by' : 'Left from your budget'),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: CountUp(
                      left.abs(),
                      format: widget.formatPeso,
                      style: const TextStyle(
                        fontSize: 40,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${widget.formatPeso(recap.budget!)} budget, '
                    '${widget.formatPeso(recap.total)} spent',
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Mascot(mood, size: 140, bob: true),
                    if (coins > 0) CoinPiles(coins),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _notes(String title, List<RecapNote> notes) {
    if (notes.isEmpty) return const [];
    return [
      SectionTitle(title),
      _box([
        for (final note in notes)
          _Line(note.title, detail: note.detail, value: note.value),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final peso = widget.formatPeso;
    final recap = buildRecap(
      expenses: widget.expenses,
      budgets: widget.budgets,
      noSpend: widget.noSpend,
      month: widget.month,
      formatPeso: peso,
    );
    final name = monthNames[recap.month.month - 1];
    final saved = _savings?[budgetKey(recap.month)];
    final biggest = recap.biggest;

    return Scaffold(
      appBar: _recapBar(context, '$name ${recap.month.year}'),
      body: ScrollPage(
        children: [
          _header(recap),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _box(color: context.colors.key, [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: SavingAlkansya(size: 60, drops: _drops),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Line(
                          saved == null
                              ? 'Actually saved'
                              : 'Actually saved: ${peso(saved)}',
                          detail: 'Optional, such as what went into your '
                              'alkansya',
                          trailing: TextButton(
                            onPressed: _savings == null ? null : _setSaved,
                            child:
                                Text(saved == null ? 'Add amount' : 'Change'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ]),
                const SectionTitle('Spending'),
                _box([
                  _Line(
                    'Total spent',
                    detail: _comparison(recap),
                    value: peso(recap.total),
                  ),
                  _Line(
                    'Recorded days',
                    detail: 'Includes days marked "No spend"',
                    value: '${recap.recordedDays} of ${recap.days}',
                  ),
                ]),
                if (recap.categories.isNotEmpty) ...[
                  const SectionTitle('Top Categories'),
                  _box([
                    for (final c in recap.categories.take(3)) ...[
                      _Line(c.key, value: peso(c.value)),
                      FillBar(
                        c.value / recap.total,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(5),
                        color: categoryStyle(c.key).color,
                      ),
                      const SizedBox(height: 6),
                    ],
                  ]),
                ],
                if (biggest != null) ...[
                  const SectionTitle('Biggest Expense'),
                  _box([
                    _Line(
                      biggest.title,
                      detail: '${biggest.category} • '
                          '${biggest.date.day} $name',
                      value: peso(biggest.amount),
                    ),
                  ]),
                ],
                ..._notes('What Helped', recap.helped),
                ..._notes('What to Watch', recap.watch),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every month that has ended and has expenses.
class RecapListScreen extends StatelessWidget {
  const RecapListScreen({
    super.key,
    required this.expenses,
    required this.budgets,
    required this.noSpend,
    required this.formatPeso,
    required this.onOpen,
  });

  final List<Expense> expenses;
  final BudgetHistory budgets;
  final Set<String> noSpend;
  final String Function(double) formatPeso;
  final void Function(DateTime month) onOpen;

  Widget _month(DateTime month) {
    final recap = buildRecap(
      expenses: expenses,
      budgets: budgets,
      noSpend: noSpend,
      month: month,
      formatPeso: formatPeso,
    );
    final left = recap.left;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          onTap: () => onOpen(month),
          title: Text(
            '${monthNames[month.month - 1]} ${month.year}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            '${formatPeso(recap.total)} spent\n'
            '${left == null ? 'No budget saved' : left < 0 ? '${formatPeso(-left)} over budget' : '${formatPeso(left)} left from budget'}',
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final months = recapMonths(expenses, DateTime.now());

    return Scaffold(
      appBar: _recapBar(context, 'Monthly Recaps'),
      body: months.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text(
                  'Your first recap appears after a month with expenses ends.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
              children: [for (final month in months) _month(month)],
            ),
    );
  }
}

/// Asks how much was really saved. Returns '' to remove it.
class SavedDialog extends StatefulWidget {
  const SavedDialog({super.key, this.current});

  final double? current;

  @override
  State<SavedDialog> createState() => _SavedDialogState();
}

class _SavedDialogState extends State<SavedDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: widget.current?.toStringAsFixed(2) ?? '',
  );

  String get _value => _controller.text.replaceAll(',', '').trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Actually Saved'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            prefixText: '₱ ',
            helperText: 'Leave empty to remove it',
          ),
          validator: (_) {
            if (_value.isEmpty) return null;
            final amount = double.tryParse(_value);
            return amount == null || !amount.isFinite || amount < 0
                ? 'Enter 0 or more'
                : null;
          },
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
              Navigator.pop(context, _value);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
