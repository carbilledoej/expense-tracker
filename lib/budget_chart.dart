import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const double _plotHeight = 160;
const double _labelHeight = 36;
const double _barGap = 2;

/// Room above the graph for the amounts on top of the tallest bar.
const double _headroom = 36;

/// What was planned and what was spent in one month.
class MonthSpending {
  const MonthSpending(this.month, {required this.spent, this.budget});

  final DateTime month;
  final double spent;

  /// Null when no budget is known for this month.
  final double? budget;

  bool get isOver => budget != null && spent > budget!;

  String get name => '${_monthNames[month.month - 1]} ${month.year}';
}

/// Round steps for the scale at the side, so that [highest] fits.
({double step, int count}) chartScale(double highest) {
  final value = max(highest, 40.0);
  final rough = value / 4;
  final power = pow(10, (log(rough) / ln10).floor()).toDouble();
  final step = const <double>[1, 2, 2.5, 5, 10]
      .map((n) => n * power)
      .firstWhere((s) => s >= rough, orElse: () => 10 * power);
  return (step: step, count: (value / step).ceil());
}

/// A short amount for the scale, such as 5,000 or 20K. [top] is the highest
/// one, so that all of them are written the same way.
String shortAmount(double value, double top) {
  if (value == 0) return '0';
  if (top < 10000) {
    final text = value.toStringAsFixed(0);
    return text.length < 4
        ? text
        : '${text.substring(0, text.length - 3)},'
            '${text.substring(text.length - 3)}';
  }
  final (size, unit) = value >= 1000000 ? (1000000, 'M') : (1000, 'K');
  final short = (value / size).toString().replaceFirst(RegExp(r'\.0$'), '');
  return '$short$unit';
}

/// A short peso amount for the top of a bar, such as ₱850 or ₱68.1K.
String compactPeso(double amount) {
  if (amount < 999.5) return '₱${amount.toStringAsFixed(0)}';
  final (size, unit) = amount < 999950 ? (1000, 'K') : (1000000, 'M');
  final short = (amount / size).toStringAsFixed(1);
  return '₱${short.replaceFirst(RegExp(r'\.0$'), '')}$unit';
}

/// Two bars for each month: the planned budget and the actual spending.
/// Tap a month, or slide over the graph, to see its amounts.
class BudgetChart extends StatefulWidget {
  const BudgetChart({
    super.key,
    required this.months,
    required this.formatPeso,
  });

  /// Oldest first. The last one is the current month.
  final List<MonthSpending> months;
  final String Function(double) formatPeso;

  @override
  State<BudgetChart> createState() => _BudgetChartState();
}

class _BudgetChartState extends State<BudgetChart> {
  // Null shows the current month.
  DateTime? _picked;

  void _pick(int index) =>
      setState(() => _picked = widget.months[index].month);

  Widget _amount(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  /// The amounts of the picked month.
  Widget _details(MonthSpending item, {required bool isCurrent}) {
    final budget = item.budget;
    final IconData icon;
    final String text;
    if (budget == null) {
      icon = Icons.remove_circle_outline;
      text = 'No budget saved for this month';
    } else if (item.isOver) {
      icon = Icons.arrow_circle_up;
      text = '${widget.formatPeso(item.spent - budget)} over budget';
    } else {
      icon = Icons.check_circle_outline;
      text = '${widget.formatPeso(budget - item.spent)} '
          '${isCurrent ? 'left' : 'under budget'}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Row(
          spacing: 12,
          children: [
            _amount(
              'Planned',
              budget == null ? '–' : widget.formatPeso(budget),
            ),
            _amount('Actual', widget.formatPeso(item.spent)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          spacing: 6,
          children: [Icon(icon, size: 18), Expanded(child: Text(text))],
        ),
      ],
    );
  }

  /// The amounts at the side of the graph.
  Widget _scale(double step, int count, TextStyle style) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: _plotHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i <= count; i++)
              Positioned(
                left: 0,
                right: 0,
                height: 18,
                bottom: _plotHeight * i / count - 9,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    shortAmount(step * i, step * count),
                    style: style,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The width of one of the two bars in a month that is [width] wide.
  double _barWidth(double width) => min((width * 0.8 - _barGap) / 2, 24);

  /// One month: the planned budget and the actual spending, side by side.
  Widget _month(int index, double top, double width, {required bool picked}) {
    final item = widget.months[index];
    final colors = context.colors;
    final budget = item.budget;
    final planned = budget == null
        ? 'no budget saved'
        : 'budget ${widget.formatPeso(budget)}';
    final barWidth = _barWidth(width);

    Widget bar(double amount, Color color) => SizedBox(
          width: barWidth,
          child: RisingBar(
            // Even a small amount stays visible.
            amount <= 0 ? 0 : max(amount / top, 0.015),
            width: barWidth,
            color: color,
          ),
        );

    return Semantics(
      container: true,
      button: true,
      selected: picked,
      label: '${item.name}: spent ${widget.formatPeso(item.spent)}, $planned',
      onTap: () => _pick(index),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _barGap,
        children: [
          // A month without a saved budget has only the spending bar.
          if (budget != null) bar(budget, colors.planned),
          bar(item.spent, item.isOver ? colors.overBudget : colors.spent),
        ],
      ),
    );
  }

  /// The amounts above the bars of the picked month. With room for it, each
  /// bar has its own. In a narrow month they share one box.
  List<Widget> _barLabels(
    int index,
    double top,
    double width,
    double plotWidth,
  ) {
    final item = widget.months[index];
    final colors = context.colors;
    final budget = item.budget;
    final center = (index + 0.5) * width;

    double above(double amount) =>
        _labelHeight + _plotHeight * amount / top + 3;

    Widget text(double amount, [Color? key]) => Container(
          color: colors.card,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              if (key != null) Container(width: 7, height: 7, color: key),
              Text(
                compactPeso(amount),
                style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        );

    Widget place(
      double left,
      double boxWidth,
      double bottom,
      Alignment alignment,
      Widget child,
    ) =>
        Positioned(
          left: left,
          width: boxWidth,
          bottom: bottom,
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: child,
            ),
          ),
        );

    // One box in the middle of the month, kept inside the graph.
    Widget centered(double bottom, Widget child) => place(
          (center - 30).clamp(0.0, max(plotWidth - 60, 0.0)),
          60,
          bottom,
          Alignment.bottomCenter,
          child,
        );

    if (budget == null) {
      return [centered(above(item.spent), text(item.spent))];
    }

    if (width >= 72) {
      // Each label grows away from the middle, so the two never overlap.
      final half = width / 2 - 1;
      return [
        place(center - 1 - half, half, above(budget), Alignment.bottomRight,
            text(budget)),
        place(center + 1, half, above(item.spent), Alignment.bottomLeft,
            text(item.spent)),
      ];
    }

    return [
      centered(
        above(max(budget, item.spent)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            text(budget, colors.planned),
            text(item.spent, item.isOver ? colors.overBudget : colors.spent),
          ],
        ),
      ),
    ];
  }

  Widget _plot(int picked, double top, int count, TextStyle style) {
    final months = widget.months;
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: _headroom + _plotHeight + _labelHeight,
      child: LayoutBuilder(
        builder: (context, size) {
          final width = size.maxWidth / months.length;
          // With many months, only some names fit. The last one is shown.
          final every = (36 / width).ceil();
          final labelWidth = min(width * every, 56.0);
          bool isLabeled(int i) => (months.length - 1 - i) % every == 0;
          // The year is written under the first name of each year.
          bool hasYear(int i) =>
              i < every || months[i].month.year != months[i - every].month.year;
          int at(Offset point) =>
              (point.dx / width).floor().clamp(0, months.length - 1);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true, // each month has its own
            onTapUp: (details) => _pick(at(details.localPosition)),
            onHorizontalDragUpdate: (details) =>
                _pick(at(details.localPosition)),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: picked * width,
                  width: width,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                for (var i = 0; i <= count; i++)
                  Positioned(
                    left: 0,
                    right: 0,
                    height: 1,
                    bottom: _labelHeight + _plotHeight * i / count,
                    child: ColoredBox(color: scheme.outlineVariant),
                  ),
                for (var i = 0; i < months.length; i++)
                  Positioned(
                    key: ValueKey(months[i].month),
                    left: i * width,
                    width: width,
                    bottom: _labelHeight,
                    height: _plotHeight,
                    child: _month(i, top, width, picked: i == picked),
                  ),
                ..._barLabels(picked, top, width, size.maxWidth),
                for (var i = 0; i < months.length; i++)
                  if (isLabeled(i))
                    Positioned(
                      left: (i + 0.5) * width - labelWidth / 2,
                      width: labelWidth,
                      bottom: 0,
                      height: _labelHeight - 4,
                      child: ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: Text(
                            hasYear(i)
                                ? months[i].name.replaceFirst(' ', '\n')
                                : _monthNames[months[i].month.month - 1],
                            textAlign: TextAlign.center,
                            style: style,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Text(label),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final highest = months.fold<double>(
      0,
      (top, m) => max(top, max(m.spent, m.budget ?? 0)),
    );

    if (highest == 0) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: SizedBox(
            width: double.infinity,
            child: Text('Your spending and budget will show here.'),
          ),
        ),
      );
    }

    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 12,
      height: 1.2,
      color: scheme.onSurfaceVariant,
    );
    final (:step, :count) = chartScale(highest);

    var picked = months.indexWhere((m) => m.month == _picked);
    if (picked < 0) picked = months.length - 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _details(months[picked], isCurrent: picked == months.length - 1),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: _headroom),
                  child: _scale(step, count, style),
                ),
                const SizedBox(width: 8),
                Expanded(child: _plot(picked, step * count, count, style)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _legend(colors.planned, 'Planned'),
                _legend(colors.spent, 'Actual'),
                _legend(colors.overBudget, 'Over budget'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
