import 'package:material_ui/material_ui.dart';

import 'guide_data.dart';
import 'look.dart';
import 'mascot.dart';
import 'money_moments.dart';
import 'theme.dart';
import 'widgets.dart';

const _bold = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

const _pages = [
  (title: 'Add an expense', say: 'I-tap ang Save, try mo!'),
  (title: 'Set a budget', say: 'May budget? Kita mo agad ang natitira.'),
  (title: 'Favorites and bills', say: 'Sige, one tap lang!'),
  (title: 'Goals', say: 'Every small win counts!'),
  (title: 'Your friend', say: 'Sino ang guide mo?'),
];

// Only for the demos. Nothing here touches the records.
String _samplePeso(double amount) {
  final whole = amount.round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      );
  return '₱$whole.00';
}

/// Five short pages with demos, shown at the first installation and from Help.
class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({
    super.key,
    this.next,
    this.markSeen = markGuideSeen,
    this.saveChoice = saveLook,
  });

  /// Builds the screen that opens afterwards. Null goes back instead.
  final WidgetBuilder? next;

  // Replaced in tests.
  final Future<void> Function() markSeen;
  final Future<void> Function(Look) saveChoice;

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  int _page = 0;

  // What was tried in the demos.
  bool _saved = false;
  bool _noSpend = false;
  int _drops = 0;

  bool _closing = false;

  void _show(int page) => setState(() => _page = page);

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    // Saved before moving on, so Home does not offer the guide again.
    await widget.markSeen();
    if (!mounted) return;
    final next = widget.next;
    if (next == null) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: next));
    }
  }

  /// Unlike the demos, this really changes the friend.
  Future<void> _pick(Friend friend) async {
    final messenger = ScaffoldMessenger.of(context);
    final value = Look(season: look.value.season, friend: friend);
    setState(() => look.value = value);
    try {
      await widget.saveChoice(value);
    } catch (error) {
      debugPrint('Look saving error: $error');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to save your choice.')),
      );
    }
  }

  List<Widget> _addDemo(AppColors colors) {
    Widget category(String name, {bool picked = false}) => Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: categoryStyle(name).color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
            border: picked
                ? Border.all(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 3,
                  )
                : null,
          ),
          child: Column(
            children: [CategoryIcon(name, size: 40), Text(name)],
          ),
        );

    return [
      const Text(
        '₱120',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [category('Food', picked: true), category('Shopping')],
      ),
      FilledButton(
        onPressed: () => setState(() => _saved = true),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: colors.save,
          foregroundColor: colors.onSave,
          textStyle: _bold,
        ),
        child: const Text('Save expense'),
      ),
      Text(
        _saved ? 'Got it! ₱120 (sample)' : 'Sa app: + button muna.',
        textAlign: TextAlign.center,
        style: _bold,
      ),
    ];
  }

  List<Widget> _budgetDemo() => [
        const SpendingCard(
          label: 'Spent this month',
          total: 3250,
          budget: 5000,
          detail: '₱1,750.00 left of ₱5,000.00',
          formatPeso: _samplePeso,
        ),
        const Row(
          children: [
            Icon(Icons.savings, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Text('I-tap ang piggy bank para i-set ang budget mo.'),
            ),
          ],
        ),
      ];

  List<Widget> _quickDemo() {
    Widget shortcut(String category, String label) => Column(
          children: [
            CategoryIcon(category, size: 58),
            const SizedBox(height: 6),
            Text(label, style: _bold),
          ],
        );

    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          shortcut('Food', 'Lunch'),
          shortcut('Transportation', 'Jeep'),
          shortcut('Bills', 'Internet'),
        ],
      ),
      const Text(
        'Favorites: one tap sa lagi mong gastos. '
        'Monthly bills: lalabas sa Home pag due na.',
      ),
    ];
  }

  List<Widget> _goalsDemo() => [
        Center(child: SavingAlkansya(size: 110, drops: _drops)),
        FilledButton.icon(
          onPressed: () => setState(() {
            _noSpend = !_noSpend;
            if (_noSpend) _drops++;
          }),
          icon: Icon(_noSpend ? Icons.undo : Icons.check),
          label: Text(_noSpend ? 'Undo no spend today' : 'No spend today'),
        ),
        const Text(
          "Mag-record o mag-mark every day para humaba ang streak. "
          "Kaya mo 'yan!",
        ),
      ];

  List<Widget> _friendChoice(AppColors colors) {
    final radius = BorderRadius.circular(18);
    final chosen = look.value.friend;

    return [
      Row(
        spacing: 6,
        children: [
          for (final friend in Friend.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: friend == chosen,
                child: Material(
                  color: colors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: friend == chosen
                        ? BorderSide(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 3,
                          )
                        : BorderSide.none,
                  ),
                  child: InkWell(
                    borderRadius: radius,
                    onTap: () => _pick(friend),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        children: [
                          ExcludeSemantics(
                            child: Mascot(
                              Mood.happy,
                              size: 56,
                              character: characterOf(friend),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(friend.label),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      Text('${chosen.label} na ang guide mo.', style: _bold),
      const Text(
        'Sumusunod sa season ang colors. '
        'Pwedeng palitan anytime sa paint icon.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final page = _pages[_page];
    final last = _page == _pages.length - 1;
    final onHeader = TextStyle(
      color: colors.onHeader,
      fontWeight: FontWeight.w800,
    );
    final demo = switch (_page) {
      0 => _addDemo(colors),
      1 => _budgetDemo(),
      2 => _quickDemo(),
      3 => _goalsDemo(),
      _ => _friendChoice(colors),
    };

    return PopScope(
      // The phone's back button goes to the page before.
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _show(_page - 1);
      },
      child: Scaffold(
        backgroundColor: colors.header,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _close,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.onHeader,
                  ),
                  child: const Text('Skip'),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  // Each page starts at the top.
                  key: ValueKey(_page),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MascotSpeech(mood: Mood.happy, message: page.say),
                      const SizedBox(height: 8),
                      Text(
                        page.title,
                        textAlign: TextAlign.center,
                        style: onHeader.copyWith(fontSize: 28),
                      ),
                      // The friend page is a real choice, not a sample.
                      if (!last)
                        Text(
                          "Sample lang 'to. Walang mase-save.",
                          textAlign: TextAlign.center,
                          style: onHeader.copyWith(fontSize: 13),
                        ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colors.background,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 14,
                          children: demo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text('${_page + 1} of ${_pages.length}', style: onHeader),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  spacing: 12,
                  children: [
                    if (_page > 0)
                      FilledButton(
                        onPressed: () => _show(_page - 1),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(100, 56),
                          backgroundColor: colors.key,
                          foregroundColor:
                              Theme.of(context).colorScheme.onSurface,
                          textStyle: _bold,
                        ),
                        child: const Text('Back'),
                      ),
                    Expanded(
                      child: FilledButton(
                        onPressed: last ? _close : () => _show(_page + 1),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          backgroundColor: colors.save,
                          foregroundColor: colors.onSave,
                          textStyle: _bold,
                        ),
                        child: Text(last ? 'Start' : 'Next'),
                      ),
                    ),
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

/// Offers the guide once to people who already had the app.
class GuideCard extends StatelessWidget {
  const GuideCard({super.key, required this.onShow, required this.onDismiss});

  final VoidCallback onShow;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.colors.key,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          children: [
            const Row(
              children: [
                ExcludeSemantics(child: Mascot(Mood.happy, size: 64)),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bago: may quick guide na!', style: _bold),
                      Text('Gusto mo bang i-tour kita?'),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: onDismiss,
                  child: const Text('Not now'),
                ),
                FilledButton(onPressed: onShow, child: const Text('Show me')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
