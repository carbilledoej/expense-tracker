import 'package:material_ui/material_ui.dart';

import 'backup.dart';
import 'backup_data.dart';
import 'expense.dart';
import 'friend_page.dart';
import 'mascot.dart';
import 'recap_data.dart';

/// Shown after a backup was saved.
class BackupDoneScreen extends StatelessWidget {
  const BackupDoneScreen({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return FriendPage(
      title: 'Back up',
      mood: Mood.celebrate,
      message: 'Ayos! May bagong copy ka na.',
      actions: [
        MainAction('Done', onPressed: () => Navigator.pop(context)),
      ],
      children: [
        BigNumber(label: 'Backup saved', value: countExpenses(count)),
        const SizedBox(height: 14),
        LinesCard(
          children: [
            const Text(
              'Kasama rin sa file',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            for (final part in const [
              'Favorites and monthly bills',
              'Budget, goals and savings',
              'Last wallet check',
              'Season, friend and reminders',
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    const ExcludeSemantics(child: Icon(Icons.check, size: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(part, style: const TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Tip: magtabi ng copy sa Google Drive, para may backup ka kahit '
          'mawala ang phone.',
        ),
      ],
    );
  }
}

/// Shows what a backup would add. Returns true to go on.
class RestoreScreen extends StatelessWidget {
  const RestoreScreen({super.key, required this.preview});

  final RestorePreview preview;

  @override
  Widget build(BuildContext context) {
    final missing = preview.missing;
    final savedAt = preview.data.savedAt;

    return FriendPage(
      title: 'Restore',
      message: 'Check muna natin ang laman bago mag-restore.',
      actions: [
        MainAction(
          missing > 0
              ? 'Add ${countExpenses(missing)}'
              : 'Restore bills and settings',
          onPressed: () => Navigator.pop(context, true),
        ),
        OtherAction('Cancel', onPressed: () => Navigator.pop(context)),
      ],
      children: [
        BigNumber(
          label: 'Will be added',
          value: missing > 0 ? countExpenses(missing) : 'No new expenses',
          note: savedAt == null
              ? null
              : 'From your ${savedAt.day} '
                  '${monthNames[savedAt.month - 1]} ${savedAt.year} backup',
        ),
        const SizedBox(height: 14),
        LinesCard(
          children: [
            ValueLine('Expenses in the file', '${preview.inFile}'),
            ValueLine('Already on this phone', '${preview.inFile - missing}'),
            ValueLine('Missing, to be added', '$missing', bold: true),
            if (preview.newTemplates > 0)
              ValueLine(
                'New favorites and bills',
                '${preview.newTemplates}',
                bold: true,
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Walang mabubura o mapapalitan sa phone mo.',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        if (missing > 0)
          const Text(
            'Kung may expense kang dinelete pagkatapos ng backup, puwede '
            'itong bumalik.',
          ),
      ],
    );
  }
}

/// Chooses what goes into the CSV file. Returns a message after saving.
class ExportScreen extends StatefulWidget {
  const ExportScreen({
    super.key,
    required this.expenses,
    this.export = exportCsv,
  });

  final List<Expense> expenses;

  // Replaced in tests.
  final Future<bool> Function(List<Expense> expenses, String name) export;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  final _now = DateTime.now();
  bool _all = false;
  bool _busy = false;

  late final List<Expense> _month = widget.expenses
      .where((e) => e.date.year == _now.year && e.date.month == _now.month)
      .toList();

  Future<void> _export(List<Expense> chosen) async {
    if (_busy) return;
    _busy = true;
    final today = _now.toIso8601String().substring(0, 10);
    try {
      final saved = await widget.export(
        chosen,
        // The month alone, such as expenses_2026-12.csv.
        'expenses_${_all ? today : today.substring(0, 7)}.csv',
      );
      if (saved && mounted) Navigator.pop(context, 'File saved.');
    } catch (error) {
      debugPrint('Export error: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The file was not saved. Try again.')),
        );
      }
    }
    _busy = false;
  }

  Widget _choice(String title, String detail, {required bool all}) {
    final selected = _all == all;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: ListTile(
          onTap: () => setState(() => _all = all),
          leading: Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(detail),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _all ? widget.expenses : _month;

    return FriendPage(
      title: 'Export CSV',
      message: 'Alin ang gusto mong buksan sa Excel?',
      actions: [
        MainAction(
          'Export ${countExpenses(chosen.length)}',
          onPressed: chosen.isEmpty ? null : () => _export(chosen),
        ),
      ],
      children: [
        _choice(
          'This month',
          '${monthNames[_now.month - 1]} ${_now.year}, '
              '${countExpenses(_month.length)}',
          all: false,
        ),
        const SizedBox(height: 10),
        _choice(
          'Everything',
          'All months, ${countExpenses(widget.expenses.length)}',
          all: true,
        ),
        const SizedBox(height: 14),
        const Text(
          'Pang-view lang ang CSV. Para maibalik ang records mo, gamitin ang '
          'Back up.',
        ),
      ],
    );
  }
}
