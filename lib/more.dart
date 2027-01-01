import 'package:material_ui/material_ui.dart';

import 'backup.dart';
import 'bill_reminder.dart';
import 'bill_reminder_screen.dart';
import 'expense.dart';
import 'friend_page.dart';
import 'help.dart';
import 'mascot.dart';
import 'quick_add.dart';
import 'records_screens.dart';
import 'reminder.dart';
import 'theme.dart';
import 'wallet.dart';
import 'wallet_data.dart';
import 'wallet_demo.dart';
import 'widgets.dart';

/// The same as in pubspec.yaml. A test compares them.
const appVersion = '4.2.0';

/// What the rows of the More page tell.
typedef MoreStatus = ({
  DateTime? lastCheck,
  TimeOfDay? reminder,
  BillReminder? bills,
  DateTime? lastBackup,
});

Future<MoreStatus> loadMoreStatus() async {
  // One damaged file must not hide the others.
  Future<T?> read<T>(Future<T?> Function() load) async {
    try {
      return await load();
    } catch (error) {
      debugPrint('More loading error: $error');
      return null;
    }
  }

  return (
    lastCheck: (await read(loadWallet))?.date,
    reminder: await read(savedReminder),
    bills: await read(loadBillReminder),
    lastBackup: await read(lastBackupDate),
  );
}

/// The tools behind the three dots. Returns true to start the tour.
class MoreScreen extends StatefulWidget {
  const MoreScreen({
    super.key,
    required this.expenses,
    required this.formatPeso,
    required this.onBackUp,
    required this.onChanged,
    required this.onRestored,
    this.loadStatus = loadMoreStatus,
  });

  /// The current expenses, or null when they could not be loaded.
  final List<Expense>? Function() expenses;
  final String Function(double) formatPeso;

  /// Returns false when the user cancels.
  final Future<bool> Function() onBackUp;

  /// Called when an expense may have been added.
  final Future<void> Function() onChanged;

  /// Called with the budget of the backup.
  final Future<void> Function(double? budget) onRestored;

  // Replaced in tests.
  final Future<MoreStatus> Function() loadStatus;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  // Null until it is loaded.
  MoreStatus? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await widget.loadStatus();
    if (mounted) setState(() => _status = status);
  }

  /// Runs one tool at a time, shows its message and updates the rows.
  Future<void> _run(
    Future<String?> Function() tool, {
    String failed = 'That did not work. Try again.',
  }) async {
    if (_busy) return;
    _busy = true;
    String? message;
    try {
      message = await tool();
    } catch (error) {
      debugPrint('More error: $error');
      message = failed;
    }
    _busy = false;
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
    await _load();
  }

  Future<T?> _open<T>(Widget screen) => Navigator.push<T>(
        context,
        MaterialPageRoute(builder: (_) => screen),
      );

  Future<String?> _wallet() async {
    final last = await loadWallet();
    final expenses = widget.expenses();
    if (!mounted || expenses == null) return null;
    if (last == null) {
      // Before the first check, explain what it is for.
      final go = await _open<bool>(const WalletDemo());
      if (go != true || !mounted) return null;
    }
    final message = await _open<String>(
      WalletScreen(
        last: last,
        expenses: expenses,
        formatPeso: widget.formatPeso,
      ),
    );
    if (message != null) await widget.onChanged();
    return message;
  }

  Future<String?> _setReminder(TimeOfDay time) async {
    if (!await setReminder(time)) return _notAllowed;
    return mounted ? 'Reminder set for ${time.format(context)}.' : null;
  }

  Future<String?> _changeTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _status?.reminder ?? defaultReminder,
    );
    return time == null ? null : _setReminder(time);
  }

  Future<String?> _switchReminder(bool on) async {
    if (on) return _setReminder(defaultReminder);
    await turnOffReminder();
    return 'Reminder turned off.';
  }

  static const _notAllowed = 'Allow notifications in your phone settings.';

  Future<String?> _switchBills(bool on) async {
    final value = (_status?.bills ?? const BillReminder()).turned(on: on);
    if (!await setBillReminder(value)) return _notAllowed;
    return on ? 'Bill reminders are on.' : 'Bill reminders turned off.';
  }

  Future<String?> _changeBills() async {
    final templates = await getTemplates();
    if (!mounted) return null;
    final value = await _open<BillReminder>(
      BillReminderScreen(
        current: _status?.bills ?? const BillReminder(),
        templates: templates,
      ),
    );
    if (value == null) return null;
    return await setBillReminder(value)
        ? 'Bill reminders are on.'
        : _notAllowed;
  }

  Future<String?> _backUp() async {
    if (!await widget.onBackUp() || !mounted) return null;
    await _open<void>(
      BackupDoneScreen(count: widget.expenses()?.length ?? 0),
    );
    return null;
  }

  Future<String?> _restore() async {
    final preview = await pickBackup();
    if (preview == null || !mounted) return null;
    final sure = await _open<bool>(RestoreScreen(preview: preview));
    if (sure != true) return null;

    final result = await applyBackup(preview.data);
    await widget.onRestored(result.budget);
    return result.added > 0
        ? 'Restored ${countExpenses(result.added)}.'
        : 'Restored. There were no new expenses.';
  }

  Future<String?> _export() async {
    final expenses = widget.expenses();
    if (expenses == null) return null;
    return _open<String>(ExportScreen(expenses: expenses));
  }

  Future<void> _help() async {
    // Help returns true for "Show me around", which starts on the tabs.
    final tour = await _open<bool>(const HelpScreen());
    if (tour == true && mounted) Navigator.pop(context, true);
  }

  static String _billText(BuildContext context, BillReminder? bills) {
    if (bills == null || !bills.on) return 'Off';
    final days = switch (bills.daysBefore) {
      0 => 'On the due day',
      1 => '1 day before',
      final n => '$n days before',
    };
    return '$days, ${bills.time.format(context)}';
  }

  /// The switch at the end of a reminder row.
  Widget _switch(
    String label,
    bool value,
    Future<String?> Function(bool) onChanged,
  ) {
    return Semantics(
      label: label,
      child: Switch(
        value: value,
        onChanged:
            _status == null ? null : (on) => _run(() => onChanged(on)),
      ),
    );
  }

  Widget _row(
    IconData icon,
    String title,
    String detail,
    VoidCallback? onTap, {
    Widget trailing = const Icon(Icons.chevron_right),
  }) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          enabled: onTap != null,
          onTap: onTap,
          contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.main,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: colors.onMain),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(detail),
          trailing: trailing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = _status;
    final check = status?.lastCheck;
    final reminder = status?.reminder;
    final backup = status?.lastBackup;
    final loaded = widget.expenses() != null;

    /// Empty while loading, so no row says something wrong.
    String tell(String text) => status == null ? '' : text;

    return FriendPage(
      title: 'More',
      mood: loaded ? Mood.happy : Mood.worried,
      message: loaded
          ? 'Tara, i-keep nating safe ang records mo!'
          : 'Hindi mabuksan ang expenses ngayon. I-close ang app at '
              'buksan ulit.',
      children: [
        const SectionTitle('Pera'),
        _row(
          Icons.account_balance_wallet,
          'Wallet check',
          tell(
            check == null
                ? 'Hanapin ang nakalimutang gastos'
                : 'Last check: ${shortDate(check, now)}',
          ),
          loaded ? () => _run(_wallet) : null,
        ),
        const SectionTitle('Paalala'),
        _row(
          Icons.notifications,
          'Daily reminder',
          tell(
            reminder == null
                ? 'Off'
                : '${reminder.format(context)}, tap to change',
          ),
          status == null ? null : () => _run(_changeTime),
          trailing: _switch(
            'Daily reminder',
            reminder != null,
            _switchReminder,
          ),
        ),
        _row(
          Icons.receipt_long,
          'Bill reminders',
          tell(_billText(context, status?.bills)),
          status == null ? null : () => _run(_changeBills),
          trailing: _switch(
            'Bill reminders',
            status?.bills?.on ?? false,
            _switchBills,
          ),
        ),
        const SectionTitle('Records mo'),
        _row(
          Icons.save,
          'Back up',
          tell(
            backup == null
                ? 'No backup yet'
                : 'Last backup: ${daysAgo(backup, now)}',
          ),
          loaded
              ? () => _run(_backUp, failed: 'The backup was not saved.')
              : null,
        ),
        _row(
          Icons.restore,
          'Restore',
          'Adds missing records. Nothing is deleted.',
          () => _run(
            _restore,
            failed: 'That did not work. Choose a backup file, '
                'which ends in .json.',
          ),
        ),
        _row(
          Icons.table_chart,
          'Export CSV',
          "For Excel. Can't be restored.",
          loaded ? () => _run(_export) : null,
        ),
        const SectionTitle('Tungkol sa app'),
        _row(
          Icons.help,
          'Help',
          'Lahat ng button at icon, explained',
          _help,
        ),
        const SizedBox(height: 8),
        const Text('AlkanSaya $appVersion', textAlign: TextAlign.center),
      ],
    );
  }
}
