import 'package:material_ui/material_ui.dart';

import 'coins.dart';
import 'expense.dart';
import 'goal_path.dart';
import 'goals_data.dart';
import 'mascot.dart';
import 'motion.dart';
import 'season_scene.dart';
import 'theme.dart';
import 'tour.dart';
import 'widgets.dart';

/// A date without the time, such as 2026-12-31.
String dayKey(DateTime d) => d.toIso8601String().substring(0, 10);

// Built from year, month and day so it stays correct across clock changes.
DateTime _daysAgo(DateTime d, int n) => DateTime(d.year, d.month, d.day - n);

/// Days in a row with a record. Today does not break the streak until it ends.
int streak(Set<String> recorded, DateTime now) {
  var day = recorded.contains(dayKey(now)) ? now : _daysAgo(now, 1);
  var count = 0;
  while (recorded.contains(dayKey(day))) {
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

  // Grows with each day marked as no spend, for the coin animation.
  int _drops = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final goals = await loadGoals() ?? const Goals();
      // Copies, because the defaults cannot be changed.
      _noSpend = {...goals.noSpend};
      _limits = {...goals.limits};
      _target = goals.target;
      if (mounted) setState(() => _loaded = true);
    } catch (error) {
      // Stay unloaded, so a damaged file is not overwritten.
      debugPrint('Goals loading error: $error');
    }
  }

  Future<void> _change(VoidCallback update) async {
    setState(update);
    try {
      await saveGoals(
        Goals(noSpend: _noSpend, limits: _limits, target: _target),
      );
    } catch (error) {
      debugPrint('Goals saving error: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save.')),
      );
    }
  }

  void _toggleNoSpend(String today) {
    final marking = !_noSpend.contains(today);
    _change(() {
      if (marking) {
        _noSpend.add(today);
        _drops++;
      } else {
        _noSpend.remove(today);
      }
    });
    if (!marking) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Another one for the alkansya!')),
    );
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
    final today = dayKey(now);
    final spent = widget.expenses.map((e) => dayKey(e.date)).toSet();
    final days = streak({...spent, ..._noSpend}, now);

    // Monday to today. A day with an expense is not a no-spend day.
    final week = [
      for (var i = 0; i < now.weekday; i++) dayKey(_daysAgo(now, i)),
    ];
    final done = week
        .where((d) => _noSpend.contains(d) && !spent.contains(d))
        .length;

    final colors = context.colors;
    final recorded = {...spent, ..._noSpend};
    final mood = goalsMood(
      noSpendDays: done,
      target: _target,
      streak: days,
      recordedToday: recorded.contains(today),
    );

    final page = ScrollPage(
      children: [
        Stack(
          children: [
            const Positioned.fill(
              child: SeasonScene(trim: false, land: 0.28, ground: 0.95),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TourTarget(
                  TourSpot.streak,
                  child: Padding(
                    // Leaves room for the drawing in the corner.
                    padding: const EdgeInsets.fromLTRB(20, 4, 104, 0),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: colors.onHeader),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: CountUp(
                              days.toDouble(),
                              format: (n) => '${n.round()}-day streak',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            mood == Mood.happy
                                ? 'Keep it going!'
                                : moodMessage(mood),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Text(
                            'Record an expense or mark no spend each day.',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                TourTarget(
                  TourSpot.week,
                  child: GoalPath(
                    mood: mood,
                    drops: _drops,
                    today: now.weekday - 1,
                    recorded: [
                      // Monday to Sunday of this week.
                      for (var i = 0; i < 7; i++)
                        recorded.contains(
                          dayKey(_daysAgo(now, now.weekday - 1 - i)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _goalSettings(now, today, spent, done),
          ),
        ),
      ],
    );

    return Stack(
      fit: StackFit.expand,
      children: [page, Confetti(play: mood == Mood.celebrate)],
    );
  }

  List<Widget> _goalSettings(
    DateTime now,
    String today,
    Set<String> spent,
    int done,
  ) {
    return [
        const SizedBox(height: 8),
        if (spent.contains(today))
          const TourTarget(
            TourSpot.noSpend,
            child: Text('Today is recorded.'),
          )
        else
          TourTarget(
            TourSpot.noSpend,
            child: FilledButton.icon(
              onPressed: () => _toggleNoSpend(today),
              icon: Icon(
                _noSpend.contains(today) ? Icons.undo : Icons.check,
              ),
              label: Text(
                _noSpend.contains(today)
                    ? 'Undo no spend today'
                    : 'No spend today',
              ),
            ),
          ),
        const SectionTitle('No-Spend Days This Week'),
        TourTarget(
          TourSpot.challenge,
          child: Card(
            child: ListTile(
              title: Text(
                done >= _target
                    ? 'Challenge complete! $done of $_target'
                    : '$done of $_target days',
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < _target; i++) CoinSlot(filled: i < done),
                  ],
                ),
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
        ),
        const SectionTitle('Monthly Limits'),
        if (_limits.isEmpty) const Text('No limits yet.'),
        for (final limit in _limits.entries)
          Builder(
            key: ValueKey(limit.key),
            builder: (context) {
              final used = widget.expenses
                  .where((e) =>
                      e.category == limit.key &&
                      e.date.year == now.year &&
                      e.date.month == now.month)
                  .fold<double>(0, (sum, e) => sum + e.amount);
              final over = used > limit.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CategoryIcon(limit.key),
                  onTap: () => _setLimit(limit),
                  title: Text(over ? '${limit.key}: over limit' : limit.key),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FillBar(
                        (used / limit.value).clamp(0.0, 1.0),
                        color: over
                            ? Theme.of(context).colorScheme.error
                            : null,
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
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit),
                        onPressed: () => _setLimit(limit),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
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
        TourTarget(
          TourSpot.limits,
          child: TextButton.icon(
            onPressed: () => _setLimit(),
            icon: const Icon(Icons.add),
            label: const Text('Set a category limit'),
          ),
        ),
    ];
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
