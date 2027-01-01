import 'package:material_ui/material_ui.dart';

import 'budget_chart.dart';
import 'budget_history.dart';
import 'expense.dart';
import 'goals.dart';
import 'mascot.dart';
import 'quick_add.dart';
import 'theme.dart';
import 'tour.dart';
import 'widgets.dart';

/// Overview of spending. It only displays what the dashboard passes in.
class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.expenses,
    required this.budget,
    this.budgets = const {},
    required this.formatPeso,
    required this.onQuickAdd,
    this.dueCard,
    this.budgetPrompt,
    this.recapCard,
    this.guideCard,
    this.onBudget,
    this.onMascot,
    required this.monthCount,
    required this.onMonthCount,
    this.templates = const [],
    this.onTemplate,
    this.noSpend = const {},
  });

  /// Favorites and bills. The first three are shown.
  final List<Template> templates;
  final void Function(Template)? onTemplate;
  final Set<String> noSpend;

  final int monthCount;
  final void Function(int) onMonthCount;

  final List<Expense> expenses;
  final double? budget;

  /// The budgets of past months, for the graph.
  final BudgetHistory budgets;
  final String Function(double) formatPeso;
  final VoidCallback onQuickAdd;

  /// Asks about what is due.
  final Widget? dueCard;
  final Widget? budgetPrompt;

  /// Offers the walkthrough once.
  final Widget? guideCard;

  /// Opens the recap of the month that ended.
  final Widget? recapCard;
  final VoidCallback? onBudget;

  /// Opens the seasons and friends.
  final VoidCallback? onMascot;

  double _sum(Iterable<Expense> items) =>
      items.fold(0, (total, e) => total + e.amount);

  Iterable<Expense> _inMonth(DateTime m) => expenses
      .where((e) => e.date.year == m.year && e.date.month == m.month);

  MonthSpending _monthSpending(DateTime month, {required bool isCurrent}) =>
      MonthSpending(
        month,
        spent: _sum(_inMonth(month)),
        budget: isCurrent ? budget : plannedBudget(budgets, month),
      );

  /// A round shortcut under Favorites.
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
    // Oldest month first.
    final history = [
      for (var i = monthCount - 1; i >= 0; i--)
        _monthSpending(DateTime(now.year, now.month - i), isCurrent: i == 0),
    ];

    String budgetText = 'Tap here to set a budget.';
    String? dailyHint;
    final limit = budget;
    if (limit != null) {
      final left = limit - total;
      final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day + 1;
      if (left < 0) {
        budgetText =
            '${formatPeso(-left)} over your ${formatPeso(limit)} budget';
      } else {
        budgetText = '${formatPeso(left)} left of ${formatPeso(limit)}';
        // On the last day it would only repeat the amount left.
        if (left > 0 && daysLeft > 1) {
          dailyHint =
              'You can spend about ${formatPeso(left / daysLeft)} a day';
        }
      }
    }

    final recorded = {...expenses.map((e) => dayKey(e.date)), ...noSpend};
    final mood = homeMood(
      spent: total,
      budget: limit,
      recordedToday: recorded.contains(dayKey(now)),
    );

    return ScrollPage(
      children: [
        HeaderArea(
          sky: true,
          top: TourTarget(
            TourSpot.friend,
            child: MascotSpeech(
              mood: mood,
              // Without a budget there is no "left" to talk about.
              message: mood == Mood.happy && limit == null
                  ? 'Nice, today is recorded!'
                  : moodMessage(mood),
              onTap: onMascot,
            ),
          ),
          child: TourTarget(
            TourSpot.spending,
            child: SpendingCard(
              label: 'Spent this month',
              total: total,
              budget: budget,
              detail: budgetText,
              hint: dailyHint,
              formatPeso: formatPeso,
              onTap: onBudget,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (guideCard != null) ...[
                guideCard!,
                const SizedBox(height: 12),
              ],
              if (recapCard != null) ...[
                recapCard!,
                const SizedBox(height: 12),
              ],
              if (budgetPrompt != null) ...[
                budgetPrompt!,
                const SizedBox(height: 12),
              ],
              ?dueCard,
              const SectionTitle('Favorites'),
              Transform.translate(
                // Closer to its title.
                offset: const Offset(0, -8),
                child: Text(
                  'I-tap para mabilis ma-record ang lagi mong gastos.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              TourTarget(
                TourSpot.quickAdd,
                child: Row(
                  spacing: 4,
                  // With few of them, keep the shortcuts together.
                  mainAxisAlignment: templates.length < 3
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    for (final item in templates.take(3))
                      _shortcut(
                        CategoryIcon(item.category, size: 58),
                        item.title,
                        () => onTemplate?.call(item),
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
                      templates.isEmpty ? 'Set up' : 'More',
                      onQuickAdd,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Expanded(child: SectionTitle('Budget vs Spending')),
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
              BudgetChart(months: history, formatPeso: formatPeso),
            ],
          ),
        ),
      ],
    );
  }
}
