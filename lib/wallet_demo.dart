import 'package:material_ui/material_ui.dart';

import 'friend_page.dart';
import 'mascot.dart';
import 'theme.dart';

const _bold = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);

// The sample. Nothing here touches the records.
const _start = 500;
const _spending = [
  (name: 'Lunch', price: 120, recorded: true, category: 'Food'),
  (name: 'Jeep', price: 30, recorded: true, category: 'Transportation'),
  (name: 'Fishball', price: 20, recorded: false, category: 'Food'),
];

/// Tells why and how to use Wallet check, with a small story to try out.
/// Returns true to go on to the real check.
class WalletDemo extends StatefulWidget {
  const WalletDemo({super.key});

  @override
  State<WalletDemo> createState() => _WalletDemoState();
}

class _WalletDemoState extends State<WalletDemo> {
  static const _pages = 4;
  int _page = 0;

  // What was tried.
  final _spent = <String>{};
  bool _fixed = false;

  void _show(int page) => setState(() => _page = page);

  void _finish() => Navigator.pop(context, true);

  int get _cash => _spending
      .where((s) => _spent.contains(s.name))
      .fold(_start, (left, s) => left - s.price);

  List<Widget> _spendPage() {
    final done = _spent.length == _spending.length;
    return [
      Row(
        children: [
          _Wallet('₱$_cash'),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Wallet mo', style: _bold),
                Text(
                  done
                      ? 'Tatlong gastos, pero dalawa lang ang na-record.'
                      : 'Nababawasan sa bawat gastos.',
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      const Text('I-tap ang bawat gastos', style: _bold),
      for (final s in _spending)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => setState(() => _spent.add(s.name)),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: categoryStyle(s.category).color,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _spent.contains(s.name)
                      ? Icons.check
                      : categoryStyle(s.category).icon,
                  color: Colors.white,
                ),
              ),
              title: Text(s.name, style: _bold),
              subtitle: Text(
                !_spent.contains(s.name)
                    ? 'Tap para gastusin'
                    : s.recorded
                        ? 'Na-record sa app'
                        : 'Naku, nakalimutang i-record!',
              ),
              trailing: Text('₱${s.price}', style: _bold),
            ),
          ),
        ),
    ];
  }

  Widget _side(String title, Widget picture, String amount, String detail) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
          child: Column(
            spacing: 6,
            children: [
              Text(title, textAlign: TextAlign.center, style: _bold),
              SizedBox(height: 80, child: FittedBox(child: picture)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(detail, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _comparePage() {
    final colors = context.colors;
    return [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _side(
              'Dapat na laman',
              Container(
                width: 60,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.main,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.notes, size: 42, color: colors.onMain),
              ),
              '₱350',
              '₱500 minus ₱150 na na-record',
            ),
            _side(
              'Binilang mo',
              const _Wallet(''),
              '₱330',
              'Ang totoong cash sa wallet',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      const BigNumber(
        label: 'Magkaiba ng',
        value: '₱20',
        note: 'Ito ang fishball na hindi na-record!',
      ),
      const SizedBox(height: 12),
      const Text(
        'Iyon lang ang trabaho ng Wallet check: hanapin ang gastos na '
        'nakalimutan mong i-record.',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ];
  }

  List<Widget> _fixPage() => [
        LinesCard(
          children: [
            const Text('Records mo', style: _bold),
            const ValueLine('Lunch', '₱120'),
            const ValueLine('Jeep', '₱30'),
            if (_fixed)
              ColoredBox(
                color: context.colors.save,
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: context.colors.onSave),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: ValueLine('Untracked', '₱20', bold: true),
                  ),
                ),
              ),
            const Divider(),
            ValueLine('Total na gastos', _fixed ? '₱170' : '₱150', bold: true),
          ],
        ),
        const SizedBox(height: 14),
        if (!_fixed) ...[
          const Text(
            'May ₱20 na kulang sa records. I-tap ito para isama:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          MainAction(
            'Save as Untracked',
            onPressed: () => setState(() => _fixed = true),
          ),
        ] else ...[
          const Text('Bakit ito maganda?', style: _bold),
          const _Step(1, 'Tama ang total ng gastos mo.'),
          const _Step(2, 'Alam mo kung magkano ang nakakalimutan mo.'),
        ],
        const SizedBox(height: 14),
        const Text(
          'Naalala mo kung saan napunta? Puwede mong i-edit ang "Untracked" '
          'sa Expenses at gawing "Fishball".',
        ),
      ];

  List<Widget> _howPage() => const [
        _Step(
          1,
          'Bilangin ang cash mo at i-type. Tapos na agad!',
          title: 'Unang beses',
        ),
        _Step(
          2,
          'Mag-record ng gastos gaya ng dati.',
          title: 'After ilang araw',
        ),
        _Step(
          3,
          'Sagutin ang ilang maikling tanong. App na ang magko-compute.',
          title: 'Bilangin ulit',
        ),
        SizedBox(height: 14),
        Text(
          'Cash lang ito. Hindi kasama ang laman ng GCash, bank o card mo.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ];

  Widget _dots() {
    final colors = context.colors;
    return Semantics(
      label: 'Page ${_page + 1} of $_pages',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          for (var i = 0; i < _pages; i++)
            Container(
              width: i == _page ? 26 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: i == _page ? colors.accent : colors.keyEdge,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (title, mood, message, children) = switch (_page) {
      0 => (
          'Para saan ito?',
          Mood.happy,
          'Sample lang ito: may ₱500 ka ngayong umaga.',
          _spendPage(),
        ),
      1 => (
          'I-compare natin',
          Mood.happy,
          'Dito papasok ang Wallet check!',
          _comparePage(),
        ),
      2 => (
          'Isang tap lang',
          _fixed ? Mood.celebrate : Mood.happy,
          _fixed
              ? 'Ayos! Tugma na ang wallet at records.'
              : 'Walang problema, madali lang ayusin!',
          _fixPage(),
        ),
      _ => (
          'Paano gamitin?',
          Mood.happy,
          'Kaya mo na! Once a week, sapat na.',
          _howPage(),
        ),
    };
    final last = _page == _pages - 1;

    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _show(_page - 1);
      },
      child: FriendPage(
        // A new page starts at the top again.
        key: ValueKey(_page),
        title: title,
        mood: mood,
        message: message,
        corner: last ? null : CornerButton('Skip', onPressed: _finish),
        actions: [
          _dots(),
          if (last)
            MainAction('Subukan sa wallet ko', onPressed: _finish)
          else if (_page == 2 && !_fixed)
            OtherAction('Next', onPressed: () => _show(_page + 1))
          else
            MainAction('Next', onPressed: () => _show(_page + 1)),
        ],
        children: children,
      ),
    );
  }
}

/// A number with a short text beside it.
class _Step extends StatelessWidget {
  const _Step(this.number, this.text, {this.title});

  final int number;
  final String text;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colors.main,
                foregroundColor: colors.onMain,
                child: Text(
                  '$number',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) Text(title!, style: _bold),
                    Text(text, style: const TextStyle(fontSize: 15)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A brown wallet with a bill in it and [amount] on the front.
class _Wallet extends StatelessWidget {
  const _Wallet(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 100,
      child: CustomPaint(
        painter: const _WalletPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 44, 14, 10),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drawn on an area of 132 x 100.
class _WalletPainter extends CustomPainter {
  const _WalletPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void box(double x, double y, double w, double h, double r, int color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = Color(color),
      );
    }

    box(24, 4, 84, 44, 6, 0xFF6CC79C);
    canvas.drawCircle(
      const Offset(66, 20),
      11,
      Paint()..color = const Color(0xFFD7F3E4),
    );
    box(4, 28, 124, 68, 14, 0xFF8A5524);
    box(4, 28, 124, 14, 7, 0xFFB9793A);
  }

  @override
  bool shouldRepaint(_WalletPainter old) => false;
}
