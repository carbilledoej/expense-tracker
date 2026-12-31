import 'package:material_ui/material_ui.dart';

import 'expense.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Overview of spending. It only displays what the dashboard passes in.
class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.expenses,
    required this.budget,
    required this.formatPeso,
    required this.formatDate,
    required this.onOpen,
    required this.onQuickAdd,
    required this.onSeeAll,
    this.dueBills,
    required this.monthCount,
    required this.onMonthCount,
  });

  final int monthCount;
  final void Function(int) onMonthCount;

  final List<Expense> expenses;
  final double? budget;
  final String Function(double) formatPeso;
  final String Function(DateTime) formatDate;
  final void Function(Expense) onOpen;
  final VoidCallback onQuickAdd;
  final VoidCallback onSeeAll;
  final Widget? dueBills;

  double _sum(Iterable<Expense> items) =>
      items.fold(0, (total, e) => total + e.amount);

  Iterable<Expense> _inMonth(DateTime m) => expenses
      .where((e) => e.date.year == m.year && e.date.month == m.month);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thisMonth = _inMonth(now).toList();
    final total = _sum(thisMonth);
    final today = _sum(thisMonth.where((e) => e.date.day == now.day));

    final categories = <String, double>{};
    for (final e in thisMonth) {
      categories[e.category] = (categories[e.category] ?? 0) + e.amount;
    }
    final top = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Oldest month first.
    final history = [
      for (var i = monthCount - 1; i >= 0; i--)
        DateTime(now.year, now.month - i),
    ];
    final totals = history.map((m) => _sum(_inMonth(m))).toList();
    final highest = totals.fold<double>(0, (a, b) => a > b ? a : b);

    String budgetText = 'Set a budget from the ⋮ menu.';
    final limit = budget;
    if (limit != null) {
      final left = limit - total;
      final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
      if (left < 0) {
        budgetText =
            '${formatPeso(-left)} over your ${formatPeso(limit)} budget';
      } else {
        final advice = daysLeft == 1
            ? 'Last day of the month'
            : '$daysLeft days left, about '
                '${formatPeso(left / daysLeft)} per day';
        budgetText =
            '${formatPeso(left)} left of ${formatPeso(limit)}\n$advice';
      }
    }

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: const TextStyle(fontSize: 20)),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        Card(
          color: Colors.teal,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Spent this month',
                  style: TextStyle(color: Colors.white),
                ),
                Text(
                  formatPeso(total),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(budgetText, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.today, color: Colors.teal),
                title: const Text('Today'),
                trailing: Text(formatPeso(today)),
              ),
              if (top.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.trending_up, color: Colors.teal),
                  title: Text('Top category: ${top.first.key}'),
                  trailing: Text(formatPeso(top.first.value)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: onQuickAdd,
          icon: const Icon(Icons.bolt),
          label: const Text('Quick Add'),
        ),
        if (dueBills != null) ...[const SizedBox(height: 8), dueBills!],
        Row(
          children: [
            Expanded(child: heading('Last $monthCount Months')),
            DropdownButton<int>(
              value: monthCount,
              items: const [3, 6, 12, 24]
                  .map((n) =>
                      DropdownMenuItem(value: n, child: Text('$n months')))
                  .toList(),
              onChanged: (n) {
                if (n != null) onMonthCount(n);
              },
            ),
          ],
        ),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < history.length; i++)
                ListTile(
                  dense: true,
                  leading: Text(
                    '${_months[history[i].month - 1]} '
                    '${history[i].year % 100}',
                  ),
                  title: LinearProgressIndicator(
                    value: highest == 0 ? 0 : totals[i] / highest,
                  ),
                  trailing: Text(formatPeso(totals[i])),
                ),
            ],
          ),
        ),
        heading('Latest Expenses'),
        if (expenses.isEmpty) const Text('No expenses yet. Tap + to add one.'),
        // The list is already sorted with the newest first.
        for (final e in expenses.take(5))
          ListTile(
            title: Text(e.title),
            subtitle: Text('${e.category} • ${formatDate(e.date)}'),
            trailing: Text(formatPeso(e.amount)),
            onTap: () => onOpen(e),
          ),
        TextButton(onPressed: onSeeAll, child: const Text('See all expenses')),
      ],
    );
  }
}
