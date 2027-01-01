import 'package:material_ui/material_ui.dart';

import 'friend_page.dart' show shortDate;
import 'repeat.dart';
import 'theme.dart';

/// What is picked for "Ulitin?" on Add expense. The date of the expense is
/// not part of it, because it can still change.
class RepeatChoice {
  const RepeatChoice({
    this.kind,
    this.every = 1,
    this.unit = RepeatUnit.week,
    this.weekdays = const {},
  });

  /// Null means one time.
  final RepeatKind? kind;

  // Only used by Custom.
  final int every;
  final RepeatUnit unit;

  /// Empty means the weekday of the expense.
  final Set<int> weekdays;

  RepeatChoice copyWith({int? every, RepeatUnit? unit, Set<int>? weekdays}) =>
      RepeatChoice(
        kind: kind,
        every: every ?? this.every,
        unit: unit ?? this.unit,
        weekdays: weekdays ?? this.weekdays,
      );

  /// Another kind. The Custom settings are kept.
  RepeatChoice withKind(RepeatKind? kind) => RepeatChoice(
        kind: kind,
        every: every,
        unit: unit,
        weekdays: weekdays,
      );

  /// The rule for an expense on [date]. Null when it does not repeat.
  Repeat? from(DateTime date) => switch (kind) {
        null => null,
        RepeatKind.daily => Repeat(start: date, unit: RepeatUnit.day),
        RepeatKind.weekly => Repeat(start: date, unit: RepeatUnit.week),
        RepeatKind.monthly => Repeat(start: date, unit: RepeatUnit.month),
        RepeatKind.custom => Repeat(
            start: date,
            unit: unit,
            every: every,
            weekdays: weekdays,
          ),
      };
}

const _fullWeekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday',
  'Friday', 'Saturday', 'Sunday',
];

/// Such as 1st, 2nd or 11th.
String ordinal(int n) {
  final teen = n % 100 >= 11 && n % 100 <= 13;
  return switch (n % 10) {
    1 when !teen => '${n}st',
    2 when !teen => '${n}nd',
    3 when !teen => '${n}rd',
    _ => '${n}th',
  };
}

/// Opens the choices. Every tap is passed on right away, so closing the
/// sheet in any way keeps what is highlighted.
Future<void> pickRepeat(
  BuildContext context, {
  required DateTime date,
  required RepeatChoice choice,
  required ValueChanged<RepeatChoice> onChanged,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => RepeatSheet(
        date: date,
        choice: choice,
        onChanged: onChanged,
      ),
    );

class RepeatSheet extends StatefulWidget {
  const RepeatSheet({
    super.key,
    required this.date,
    required this.choice,
    required this.onChanged,
  });

  /// The date of the expense.
  final DateTime date;
  final RepeatChoice choice;
  final ValueChanged<RepeatChoice> onChanged;

  @override
  State<RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<RepeatSheet> {
  late RepeatChoice _choice = widget.choice;

  void _set(RepeatChoice value) {
    setState(() => _choice = value);
    widget.onChanged(value);
  }

  Set<int> get _weekdays =>
      _choice.weekdays.isEmpty ? {widget.date.weekday} : _choice.weekdays;

  void _toggle(int weekday) {
    final days = {..._weekdays};
    if (!days.remove(weekday)) days.add(weekday);
    // At least one day stays on.
    if (days.isNotEmpty) _set(_choice.copyWith(weekdays: days));
  }

  String get _note {
    final next = _choice.from(widget.date)?.next(widget.date);
    if (next == null) return 'Ise-save lang ito ngayon, gaya ng dati.';
    return 'Susunod: ${weekdayNames[next.weekday - 1]}, '
        '${shortDate(next, DateTime.now())}. '
        'Tatanungin muna kita bago i-record.';
  }

  Widget _kind(RepeatKind? kind, String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _Option(
        label,
        hint: hint,
        selected: _choice.kind == kind,
        color: context.colors.card,
        onTap: () => _set(_choice.withKind(kind)),
      ),
    );
  }

  Widget _custom() {
    final colors = context.colors;
    final every = _choice.every;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Every',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Bawasan',
                icon: const Icon(Icons.remove),
                onPressed: every > 1
                    ? () => _set(_choice.copyWith(every: every - 1))
                    : null,
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '$every',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Dagdagan',
                icon: const Icon(Icons.add),
                onPressed: every < maxEvery
                    ? () => _set(_choice.copyWith(every: every + 1))
                    : null,
              ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              for (final (unit, label) in const [
                (RepeatUnit.day, 'Days'),
                (RepeatUnit.week, 'Weeks'),
                (RepeatUnit.month, 'Months'),
              ])
                Expanded(
                  child: _Option(
                    label,
                    selected: _choice.unit == unit,
                    color: colors.key,
                    onTap: () => _set(_choice.copyWith(unit: unit)),
                  ),
                ),
            ],
          ),
          if (_choice.unit == RepeatUnit.week)
            Row(
              spacing: 3,
              children: [
                for (var day = 1; day <= 7; day++)
                  Expanded(
                    child: _Option(
                      weekdayNames[day - 1],
                      selected: _weekdays.contains(day),
                      color: colors.key,
                      onTap: () => _toggle(day),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final date = widget.date;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ulitin ba ito?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const Text('Gaano kadalas mo ito binabayaran?'),
            const SizedBox(height: 14),
            _kind(null, 'One time', 'Hindi uulitin'),
            _kind(RepeatKind.daily, 'Daily', 'Araw-araw'),
            _kind(
              RepeatKind.weekly,
              'Weekly',
              'Tuwing ${_fullWeekdays[date.weekday - 1]}',
            ),
            _kind(
              RepeatKind.monthly,
              'Monthly',
              'Tuwing ${ordinal(date.day)}',
            ),
            _kind(RepeatKind.custom, 'Custom', 'Ikaw ang pipili'),
            if (_choice.kind == RepeatKind.custom) _custom(),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.save.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _note,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: colors.save,
                foregroundColor: colors.onSave,
              ),
              child: const Text(
                'Done',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One choice. With a [hint] the label moves to the left.
class _Option extends StatelessWidget {
  const _Option(
    this.label, {
    this.hint,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String? hint;
  final bool selected;

  /// The background when it is not selected.
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text =
        selected ? colors.onMain : Theme.of(context).colorScheme.onSurface;
    final radius = BorderRadius.circular(18);
    final hint = this.hint;

    final name = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        style: TextStyle(
          fontSize: hint == null ? 14 : 16,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.main : color,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: EdgeInsets.symmetric(
              horizontal: hint == null ? 4 : 18,
              vertical: 6,
            ),
            child: hint == null
                ? Center(child: name)
                : Row(
                    children: [
                      name,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          hint,
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 14, color: text),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
