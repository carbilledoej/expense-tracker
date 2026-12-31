import 'package:material_ui/material_ui.dart';

import 'bill_reminder.dart';
import 'friend_page.dart';
import 'quick_add.dart';
import 'theme.dart';
import 'widgets.dart';

/// Chooses the days and the time. Returns the setting, turned on.
class BillReminderScreen extends StatefulWidget {
  const BillReminderScreen({
    super.key,
    required this.current,
    required this.templates,
  });

  final BillReminder current;

  /// Favorites and bills, for the example.
  final List<Template> templates;

  @override
  State<BillReminderScreen> createState() => _BillReminderScreenState();
}

class _BillReminderScreenState extends State<BillReminderScreen> {
  late int _days = widget.current.daysBefore;
  late TimeOfDay _time = widget.current.time;

  BillReminder get _value =>
      BillReminder(on: true, daysBefore: _days, time: _time);

  static String _label(int days) => switch (days) {
        0 => 'On the due day',
        1 => '1 day before',
        _ => '$days days before',
      };

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null && mounted) setState(() => _time = time);
  }

  Widget _choice(int days) {
    final colors = context.colors;
    final selected = days == _days;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: FilledButton(
          onPressed: () => setState(() => _days = days),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            backgroundColor: selected ? colors.main : colors.key,
            foregroundColor: selected
                ? colors.onMain
                : Theme.of(context).colorScheme.onSurface,
          ),
          child: Text(_label(days), textAlign: TextAlign.center),
        ),
      ),
    );
  }

  /// The next real reminder, or how to add a bill.
  String get _example {
    final now = DateTime.now();
    final alerts = billAlerts(widget.templates, _value, now);
    if (alerts.isEmpty) {
      return 'Wala ka pang monthly bill. Magdagdag sa Quick Add, tapos '
          'i-on ang "Monthly bill".';
    }
    final next = alerts.first;
    return 'Susunod: ${next.bill.title}, due ${shortDate(next.due, now)}. '
        'Ire-remind kita sa ${shortDate(next.at, now)}, '
        '${_time.format(context)}.';
  }

  @override
  Widget build(BuildContext context) {
    return FriendPage(
      title: 'Bill reminders',
      message: 'Kailan kita ire-remind bago ang due date?',
      actions: [
        MainAction('Save', onPressed: () => Navigator.pop(context, _value)),
      ],
      children: [
        const SectionTitle('How many days before?'),
        for (final (left, right) in const [(0, 1), (2, 3), (5, 7)])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              spacing: 10,
              children: [_choice(left), _choice(right)],
            ),
          ),
        const SectionTitle('What time?'),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: _pickTime,
            title: Text(
              _time.format(context),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Tap to change'),
            trailing: const Icon(Icons.schedule),
          ),
        ),
        const SizedBox(height: 14),
        Text(_example, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
