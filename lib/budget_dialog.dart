import 'package:material_ui/material_ui.dart';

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
