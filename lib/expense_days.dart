import 'package:material_ui/material_ui.dart';

import 'alkansya.dart';
import 'expense.dart';
import 'goals.dart';
import 'mascot.dart';
import 'recap_data.dart';
import 'theme.dart';
import 'tour.dart';
import 'widgets.dart';

/// One day of the list. Without expenses it is a no-spend day.
typedef DayGroup = ({DateTime day, List<Expense> expenses});

/// Groups [expenses] by day, newest day first, and adds the [noSpend] days
/// that have no expense. The order within a day stays the same.
List<DayGroup> groupByDay(List<Expense> expenses, Iterable<String> noSpend) {
  final days = <String, List<Expense>>{for (final day in noSpend) day: []};
  for (final e in expenses) {
    days.putIfAbsent(dayKey(e.date), () => []).add(e);
  }
  final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final key in keys) (day: DateTime.parse(key), expenses: days[key]!),
  ];
}

/// Today, Yesterday, or a date such as Mon, 4 January.
String dayTitle(DateTime day, DateTime now) {
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  if (dayKey(day) == dayKey(now)) return 'Today';
  if (dayKey(day) == dayKey(yesterday)) return 'Yesterday';
  const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${names[day.weekday - 1]}, ${day.day} ${monthNames[day.month - 1]}';
}

/// The expenses of a month, day by day.
class ExpenseDays extends StatelessWidget {
  const ExpenseDays({
    super.key,
    required this.days,
    required this.formatPeso,
    required this.onTap,
  });

  final List<DayGroup> days;
  final String Function(double) formatPeso;
  final void Function(Expense) onTap;

  static const _bold = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

  Widget _expense(Expense expense) {
    return ListTile(
      onTap: () => onTap(expense),
      leading: CategoryIcon(expense.category),
      title: Text(
        expense.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(expense.category),
      trailing: Text(
        formatPeso(expense.amount),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _noSpend(BuildContext context, String title) {
    return Card(
      color: context.colors.key,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Row(
          children: [
            const ExcludeSemantics(
              child: Mascot(Mood.happy, size: 48, character: Alkansya()),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _bold),
                  const Text('No-spend day, nice!'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The tour points at the first row only, as a whole month is too tall.
  Widget _marked(bool first, Widget child) =>
      first ? TourTarget(TourSpot.days, child: child) : child;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:day, :expenses) in days) ...[
          const SizedBox(height: 14),
          if (expenses.isEmpty)
            _marked(
              day == days.first.day,
              _noSpend(context, dayTitle(day, now)),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                children: [
                  Expanded(child: Text(dayTitle(day, now), style: _bold)),
                  Text(
                    formatPeso(
                      expenses.fold(0, (total, e) => total + e.amount),
                    ),
                    style: _bold,
                  ),
                ],
              ),
            ),
            Card(
              child: Column(
                children: [
                  for (final (i, expense) in expenses.indexed)
                    _marked(
                      day == days.first.day && i == 0,
                      _expense(expense),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
