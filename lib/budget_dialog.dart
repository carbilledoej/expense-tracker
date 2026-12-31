import 'package:material_ui/material_ui.dart';

import 'alkansya.dart';
import 'mascot.dart';

class BudgetDialog extends StatefulWidget {
  const BudgetDialog({super.key, this.current});

  final double? current;

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: widget.current?.toStringAsFixed(2) ?? '',
  );

  String get _value => _controller.text.replaceAll(',', '').trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Monthly Budget'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            prefixText: '₱ ',
            helperText: 'Leave empty to remove the budget',
          ),
          validator: (_) {
            if (_value.isEmpty) return null;
            final amount = double.tryParse(_value);
            if (amount == null || !amount.isFinite || amount <= 0) {
              return 'Enter an amount greater than zero';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _value);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Asks once a month about the budget. It is a card on Home, so it never
/// stops the user from doing something else first.
class BudgetPrompt extends StatelessWidget {
  const BudgetPrompt({
    super.key,
    required this.month,
    required this.lastMonth,
    required this.lastSpent,
    required this.budget,
    required this.formatPeso,
    required this.onSet,
    required this.onDone,
  });

  final String month;
  final String lastMonth;
  final double lastSpent;
  final double? budget;
  final String Function(double) formatPeso;

  /// Opens the budget dialog.
  final VoidCallback onSet;

  /// Keeps the budget, or skips it, until next month.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final current = budget;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          children: [
            Row(
              children: [
                const Mascot(
                  Mood.happy,
                  size: 76,
                  character: Alkansya(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current == null
                            ? 'Set a budget for $month?'
                            : 'Keep ${formatPeso(current)} as your budget '
                                'for $month?',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lastSpent > 0
                            ? 'You spent ${formatPeso(lastSpent)} '
                                'in $lastMonth.'
                            : 'It shows how much you can still spend.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: current == null ? onDone : onSet,
                  child: Text(current == null ? 'Not now' : 'Change'),
                ),
                FilledButton(
                  onPressed: current == null ? onSet : onDone,
                  child: Text(current == null ? 'Set budget' : 'Keep'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
