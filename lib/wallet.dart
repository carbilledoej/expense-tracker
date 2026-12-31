import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database.dart';
import 'expense.dart';

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'wallet.json'));

Future<void> _saveCheck(double cash, int lastId) async {
  await (await _file)
      .writeAsString(jsonEncode({'cash': cash, 'lastId': lastId}));
}

/// Compares the cash in your wallet with what the records say it should be.
/// Returns a message to show, or null if cancelled.
Future<String?> checkWallet(
  BuildContext context,
  List<Expense> expenses,
) async {
  final file = await _file;
  final last = await file.exists()
      ? jsonDecode(await file.readAsString()) as Map<String, dynamic>
      : null;

  final lastId = last?['lastId'] as int? ?? 0;
  final newest = expenses.fold<int>(lastId, (m, e) => e.id! > m ? e.id! : m);
  // Everything recorded since the last check.
  final logged = expenses
      .where((e) => e.id! > lastId)
      .fold<double>(0, (sum, e) => sum + e.amount);

  if (!context.mounted) return null;
  final input = await showDialog<({double cash, double added, double other})>(
    context: context,
    builder: (_) => WalletDialog(logged: last == null ? null : logged),
  );
  if (input == null) return null;

  if (last == null) {
    await _saveCheck(input.cash, newest);
    return 'Starting cash saved. Check again in a few days.';
  }

  final expected = (last['cash'] as num).toDouble() +
      input.added -
      (logged - input.other);
  // Rounded to centavos.
  final missing = ((expected - input.cash) * 100).round() / 100;

  if (missing <= 0) {
    await _saveCheck(input.cash, newest);
    return missing == 0
        ? 'Your records match your cash.'
        : 'You have ₱${(-missing).toStringAsFixed(2)} more than expected. '
            'Check for cash you did not enter.';
  }

  if (!context.mounted) return null;
  final record = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Unrecorded spending'),
      content: Text(
        '₱${missing.toStringAsFixed(2)} is not in your records. '
        'Save it as "Untracked"?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('No'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  // Dismissing changes nothing, so the check can be repeated.
  if (record == null) return null;

  var id = newest;
  if (record) {
    id = await ExpenseDatabase.instance.insertExpense(
      Expense(
        title: 'Untracked',
        amount: missing,
        category: 'Others',
        date: DateTime.now(),
      ),
    );
  }
  await _saveCheck(input.cash, id);
  return 'Wallet check saved.';
}

class WalletDialog extends StatefulWidget {
  const WalletDialog({super.key, this.logged});

  /// Null on the first check.
  final double? logged;

  @override
  State<WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends State<WalletDialog> {
  final _formKey = GlobalKey<FormState>();
  final _cash = TextEditingController();
  final _added = TextEditingController();
  final _other = TextEditingController();

  @override
  void dispose() {
    _cash.dispose();
    _added.dispose();
    _other.dispose();
    super.dispose();
  }

  double? _read(TextEditingController c) {
    final text = c.text.replaceAll(',', '').trim();
    return double.tryParse(text.isEmpty ? '0' : text);
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, prefixText: '₱ '),
      validator: (text) {
        if (required && (text ?? '').trim().isEmpty) return 'Enter an amount';
        final n = _read(controller);
        return n == null || !n.isFinite || n < 0 ? 'Enter 0 or more' : null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final logged = widget.logged;
    return AlertDialog(
      title: const Text('Wallet Check'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          children: [
            _field(_cash, 'Cash you have now', required: true),
            if (logged != null) ...[
              _field(_added, 'Cash received or withdrawn'),
              const SizedBox(height: 12),
              Text('Recorded since last check: ₱${logged.toStringAsFixed(2)}'),
              _field(_other, 'Part not paid in cash'),
            ],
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
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, (
              cash: _read(_cash)!,
              added: _read(_added)!,
              other: _read(_other)!,
            ));
          },
          child: const Text('Check'),
        ),
      ],
    );
  }
}
