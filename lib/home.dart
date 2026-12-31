import 'package:material_ui/material_ui.dart';

import 'expense.dart';
import 'goals.dart';
import 'mascot.dart';
import 'motion.dart';
import 'quick_add.dart';
import 'theme.dart';
import 'widgets.dart';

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
    this.budgetPrompt,
    this.onBudget,
    required this.monthCount,
    required this.onMonthCount,
    this.favorites = const [],
    this.onFavorite,
    this.noSpend = const {},
  });

  final List<Template> favorites;
  final void Function(Template)? onFavorite;
  final Set<String> noSpend;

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
  final Widget? budgetPrompt;
  final VoidCallback? onBudget;

  double _sum(Iterable<Expense> items) =>
      items.fold(0, (total, e) => total + e.amount);

  Iterable<Expense> _inMonth(DateTime m) => expenses
      .where((e) => e.date.year == m.year && e.date.month == m.month);

  /// A small colored box with a label and a value.
  Widget _tile(Color color, IconData icon, Color iconColor, String label,
      double value, String Function(double) format) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CountUp(
                      value,
                      format: format,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A round shortcut under Quick Add.
  Widget _shortcut(Widget icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: 76,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              icon,
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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

    String budgetText = 'Tap here to set a budget.';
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

    final recorded = {...expenses.map((e) => dayKey(e.date)), ...noSpend};
    final days = streak(recorded, now);
    final mood = homeMood(
      spent: total,
      budget: limit,
      recordedToday: recorded.contains(dayKey(now)),
    );

    return ScrollPage(
      children: [
        HeaderArea(
          color: colors.home,
          top: MascotSpeech(
            mood: mood,
            // Without a budget there is no "left" to talk about.
            message: mood == Mood.happy && limit == null
                ? 'Nice, today is recorded!'
                : moodMessage(mood),
          ),
          child: SpendingCard(
            label: 'Spent this month',
            total: total,
            budget: budget,
            detail: budgetText,
            formatPeso: formatPeso,
            onTap: onBudget,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (budgetPrompt != null) ...[
                budgetPrompt!,
                const SizedBox(height: 12),
              ],
              Row(
                spacing: 12,
                children: [
                  _tile(colors.today, Icons.today, const Color(0xFF1E88E5),
                      'Today', today, formatPeso),
                  _tile(colors.streak, Icons.local_fire_department,
                      const Color(0xFFF2502E), 'Streak',
                      days.toDouble(),
                      (n) => n.round() == 1 ? '1 day' : '${n.round()} days'),
                ],
              ),
              if (top.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: CategoryIcon(top.first.key),
                    title: const Text('Top category'),
                    subtitle: Text(top.first.key),
                    trailing: Text(
                      formatPeso(top.first.value),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
              if (dueBills != null) ...[
                const SectionTitle('Bills Due'),
                dueBills!,
              ],
              const SectionTitle('Quick Add'),
              Row(
                spacing: 4,
                // With few favorites, keep the shortcuts together.
                mainAxisAlignment: favorites.length < 3
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.spaceBetween,
                children: [
                  for (final item in favorites.take(3))
                    _shortcut(
                      CategoryIcon(item.category, size: 58),
                      item.title,
                      () => onFavorite?.call(item),
                    ),
                  _shortcut(
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(21),
                      ),
                      child: const Icon(Icons.more_horiz, size: 32),
                    ),
                    favorites.isEmpty ? 'Set up' : 'More',
                    onQuickAdd,
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: SectionTitle('Last $monthCount Months')),
                  DropdownButton<int>(
                    value: monthCount,
                    items: const [3, 6, 12, 24]
                        .map((n) => DropdownMenuItem(
                              value: n,
                              child: Text('$n months'),
                            ))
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
                        title: FillBar(
                          highest == 0 ? 0 : totals[i] / highest,
                        ),
                        trailing: Text(formatPeso(totals[i])),
                      ),
                  ],
                ),
              ),
              const SectionTitle('Latest Expenses'),
              if (expenses.isEmpty)
                const Text('No expenses yet. Tap + to add one.'),
              // The list is already sorted with the newest first.
              for (final e in expenses.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CategoryIcon(e.category),
                  title: Text(
                    e.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text('${e.category} • ${formatDate(e.date)}'),
                  trailing: Text(
                    formatPeso(e.amount),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onTap: () => onOpen(e),
                ),
              Center(
                child: TextButton(
                  onPressed: onSeeAll,
                  child: const Text('See all expenses'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
