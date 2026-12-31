import 'package:material_ui/material_ui.dart';

import 'database.dart';
import 'expense.dart';
import 'friend_page.dart';
import 'theme.dart';
import 'wallet_data.dart';

/// Compares the cash in your wallet with what the records say it should be.
/// Returns a message to show, or null when nothing was saved.
class WalletScreen extends StatefulWidget {
  const WalletScreen({
    super.key,
    required this.last,
    required this.expenses,
    required this.formatPeso,
    this.save = saveWallet,
    this.insert,
  });

  /// Null on the first check.
  final WalletCheck? last;
  final List<Expense> expenses;
  final String Function(double) formatPeso;

  // Replaced in tests.
  final Future<void> Function(WalletCheck) save;
  final Future<int> Function(Expense)? insert;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cash = TextEditingController();
  final _added = TextEditingController();
  final _other = TextEditingController();

  bool _busy = false;

  /// Everything recorded since the last check.
  late final double _recorded =
      widget.last?.recordedSince(widget.expenses) ?? 0;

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

  Future<void> _check() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    _busy = true;
    FocusScope.of(context).unfocus();
    try {
      final message = await _compare();
      if (message != null && mounted) Navigator.pop(context, message);
    } catch (error) {
      debugPrint('Wallet error: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save. Try again.')),
        );
      }
    }
    _busy = false;
  }

  /// Null when the user goes back, which changes nothing.
  Future<String?> _compare() async {
    final last = widget.last;
    final cash = _read(_cash)!;
    final newest = widget.expenses
        .fold<int>(last?.lastId ?? 0, (m, e) => e.id! > m ? e.id! : m);

    Future<void> save(int lastId) => widget.save(
          WalletCheck(cash: cash, lastId: lastId, date: DateTime.now()),
        );

    if (last == null) {
      await save(newest);
      return 'Starting cash saved. Check again in a few days.';
    }

    final result = WalletResult(
      start: last.cash,
      added: _read(_added)!,
      spent: _recorded - _read(_other)!,
      actual: cash,
    );
    // There is nothing to decide when no cash is missing.
    final decided = result.missing <= 0;
    if (decided) await save(newest);
    if (!mounted) return null;

    final record = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WalletResultScreen(
          result: result,
          since: last.date,
          formatPeso: widget.formatPeso,
        ),
      ),
    );
    if (decided) return 'Wallet check saved.';
    if (record == null) return null;

    var id = newest;
    if (record) {
      final insert = widget.insert ?? ExpenseDatabase.instance.insertExpense;
      id = await insert(
        Expense(
          title: 'Untracked',
          amount: result.missing,
          category: 'Others',
          date: DateTime.now(),
        ),
      );
    }
    await save(id);
    return 'Wallet check saved.';
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool required = false,
    double? max,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The field reads the label out itself.
          ExcludeSemantics(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          if (hint != null) Text(hint),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                prefixText: '₱ ',
                filled: true,
                fillColor: context.colors.key,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
              validator: (text) {
                if (required && (text ?? '').trim().isEmpty) {
                  return 'Enter an amount';
                }
                final n = _read(controller);
                if (n == null || !n.isFinite || n < 0) return 'Enter 0 or more';
                // Half a centavo of room for rounding.
                return max != null && n > max + 0.005
                    ? 'Not more than ${widget.formatPeso(max)}'
                    : null;
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.last;
    final since = last == null ? '' : shortDate(last.date, DateTime.now());

    return FriendPage(
      title: 'Wallet check',
      message: last == null
          ? 'Ilagay ang cash mo ngayon. Sa susunod, iko-compare natin.'
          : 'Bilangin natin ang cash mo, tapos i-compare sa records.',
      actions: [
        MainAction(last == null ? 'Save' : 'Check', onPressed: _check),
      ],
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_cash, 'Cash you have now', required: true),
              if (last != null) ...[
                _field(
                  _added,
                  'Cash received or withdrawn',
                  hint: 'Since $since, such as sahod o ATM',
                ),
                LinesCard(
                  children: [
                    ValueLine(
                      'Recorded since $since',
                      widget.formatPeso(_recorded),
                      bold: true,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _field(
                  _other,
                  'Part not paid in cash',
                  hint: 'Such as GCash o card',
                  max: _recorded,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Shows how the difference was worked out. Returns true to save it as an
/// expense, false to finish without that, and null when going back.
class WalletResultScreen extends StatelessWidget {
  const WalletResultScreen({
    super.key,
    required this.result,
    required this.since,
    required this.formatPeso,
  });

  final WalletResult result;
  final DateTime since;
  final String Function(double) formatPeso;

  @override
  Widget build(BuildContext context) {
    final missing = result.missing;
    final (label, message) = missing > 0
        ? (
            'Not in your records',
            "Okay lang 'yan! Baka may nakalimutan lang i-record.",
          )
        : missing < 0
            ? (
                'More cash than expected',
                'May sobra kang cash! Baka may natanggap kang hindi nailagay.',
              )
            : ('Difference', 'Ayos! Tugma ang cash at records mo.');

    return FriendPage(
      title: 'Wallet check',
      message: message,
      actions: [
        if (missing > 0) ...[
          MainAction(
            'Save as Untracked',
            onPressed: () => Navigator.pop(context, true),
          ),
          OtherAction(
            'Finish without saving it',
            onPressed: () => Navigator.pop(context, false),
          ),
        ] else
          MainAction('Done', onPressed: () => Navigator.pop(context, false)),
      ],
      children: [
        BigNumber(label: label, value: formatPeso(missing.abs())),
        const SizedBox(height: 14),
        LinesCard(
          children: [
            ValueLine(
              'Cash on ${shortDate(since, DateTime.now())}',
              formatPeso(result.start),
            ),
            ValueLine('Cash received', '+${formatPeso(result.added)}'),
            ValueLine('Cash spending recorded', '−${formatPeso(result.spent)}'),
            const Divider(),
            ValueLine('Expected cash', formatPeso(result.expected), bold: true),
            ValueLine('Actual cash', formatPeso(result.actual), bold: true),
          ],
        ),
        if (missing > 0) ...[
          const SizedBox(height: 14),
          Text(
            'Puwede mong i-save ang ${formatPeso(missing)} as "Untracked", '
            'o tapusin lang ang check.',
          ),
        ],
      ],
    );
  }
}
