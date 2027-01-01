import 'package:material_ui/material_ui.dart';

import 'database.dart';
import 'expense.dart';
import 'friend_page.dart';
import 'theme.dart';
import 'wallet_data.dart';
import 'wallet_demo.dart';

/// One question of the check. [none] is the button for "nothing", which the
/// first question does not have.
typedef _Question = ({
  TextEditingController answer,
  String say,
  String question,
  String help,
  String example,
  String? none,
});

/// Compares the cash in your wallet with what the records say it should be.
/// Asks one question at a time.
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
  final _cash = TextEditingController();
  final _added = TextEditingController();
  final _other = TextEditingController();

  int _step = 0;
  String? _error;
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

  List<_Question> _questions() {
    final last = widget.last;
    final since = last == null ? '' : shortDate(last.date, DateTime.now());
    return [
      (
        answer: _cash,
        say: last == null
            ? 'Unang check mo! Dito tayo magsisimula.'
            : 'Kunin ang wallet mo, bilangin natin!',
        question: 'Magkano ang cash mo ngayon?',
        help: 'Bilangin ang lahat ng bills at coins sa wallet mo.',
        example: 'May ₱1,000, apat na ₱100 at ₱30 na coins? '
            'I-type ang 1430.',
        none: null,
      ),
      if (last != null)
        (
          answer: _added,
          say: 'May nadagdag ba sa wallet mo?',
          question: 'May natanggap ka bang cash mula $since?',
          help: 'Sahod na cash, withdraw sa ATM, o bigay sa iyo.',
          example: 'Nag-withdraw ka ng ₱1,000? I-type ang 1000.',
          none: 'Wala akong natanggap',
        ),
      // Without records there is nothing that was not paid in cash.
      if (_recorded > 0)
        (
          answer: _other,
          say: 'Huling tanong na lang!',
          question: 'May binayaran ka bang hindi cash?',
          help: 'Sa ${widget.formatPeso(_recorded)} na na-record mo mula '
              '$since, magkano ang binayaran sa GCash o card?',
          example: 'Nag-GCash ka ng ₱400 sa grocery? I-type ang 400.',
          none: 'Wala, puro cash',
        ),
    ];
  }

  /// What is wrong with the typed amount, or null.
  String? _problem(_Question q) {
    final none = q.none;
    if (q.answer.text.trim().isEmpty) {
      return none == null
          ? 'I-type muna ang amount.'
          : 'I-type ang amount, o i-tap ang "$none".';
    }
    final n = _read(q.answer);
    if (n == null || !n.isFinite || n < 0) return 'Numero lang, 0 o higit pa.';
    // Half a centavo of room for rounding.
    if (q.answer == _other && n > _recorded + 0.005) {
      return 'Hindi puwedeng higit sa ${widget.formatPeso(_recorded)}.';
    }
    return null;
  }

  void _answer(_Question q, {required bool last, bool none = false}) {
    if (_busy) return;
    if (none) q.answer.clear(); // read as 0
    final problem = none ? null : _problem(q);
    setState(() {
      _error = problem;
      if (problem == null && !last) _step++;
    });
    if (problem == null && last) _check();
  }

  Future<void> _check() async {
    if (_busy) return;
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

  Future<void> _showDemo() => Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const WalletDemo()),
      );

  @override
  Widget build(BuildContext context) {
    final questions = _questions();
    final q = questions[_step];
    final last = _step == questions.length - 1;
    final none = q.none;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (popped || _busy) return;
        setState(() {
          _step--;
          _error = null;
        });
      },
      child: FriendPage(
        key: ValueKey(_step),
        title: 'Wallet check',
        message: q.say,
        corner: CornerButton('Paano ito?', onPressed: _showDemo),
        actions: [
          MainAction(
            !last
                ? 'Next'
                : widget.last == null
                    ? 'Save'
                    : 'Tingnan ang result',
            onPressed: () => _answer(q, last: last),
          ),
        ],
        children: [
          if (questions.length > 1)
            Text(
              'Tanong ${_step + 1} of ${questions.length}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          Text(
            q.question,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(q.help, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 12),
          TextField(
            controller: q.answer,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _answer(q, last: last),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              prefixText: '₱ ',
              hintText: '0',
              errorText: _error,
              errorMaxLines: 3,
              filled: true,
              fillColor: context.colors.key,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (none != null) ...[
            const SizedBox(height: 10),
            OtherAction(
              none,
              onPressed: () => _answer(q, last: last, none: true),
            ),
          ],
          const SizedBox(height: 14),
          LinesCard(
            children: [
              const Text(
                'Halimbawa',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(q.example),
            ],
          ),
        ],
      ),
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
            ValueLine('Dapat na laman', formatPeso(result.expected), bold: true),
            ValueLine('Binilang mo', formatPeso(result.actual), bold: true),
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
