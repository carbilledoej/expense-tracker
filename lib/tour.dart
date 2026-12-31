import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'theme.dart';

/// The real buttons and cards a tour can point at.
enum TourSpot {
  // Home
  friend, spending, quickAdd, budget, recaps, look, tabs,
  // Expenses
  month, total, quickButton, categories, days, search,
  // Goals
  streak, week, noSpend, challenge, limits,
  // On more than one tab
  help, more, add,
}

typedef TourStep = ({TourSpot spot, String title, String text});

/// The tour of each tab, in the order it is shown.
enum TourTab {
  home('Home', 'Buong month mo at ang mga button sa taas', Icons.home, [
    (spot: TourSpot.friend, title: 'Your friend',
        text: 'I-tap ako para palitan ang season at friend.'),
    (spot: TourSpot.spending, title: 'Spending card',
        text: 'Dito ang nagastos at natitira. I-tap para mag-set ng budget.'),
    (spot: TourSpot.quickAdd, title: 'Quick Add',
        text: 'Lagi mong gastos? One tap lang.'),
    (spot: TourSpot.budget, title: 'Budget',
        text: 'Dito i-set ang monthly budget mo.'),
    (spot: TourSpot.recaps, title: 'Recaps',
        text: 'Tingnan ang past months mo.'),
    (spot: TourSpot.look, title: 'Season and friend',
        text: 'Palitan ang colors at ang guide mo.'),
    (spot: TourSpot.help, title: 'Help',
        text: 'Nalilito? I-tap lang ito anytime.'),
    (spot: TourSpot.more, title: 'More',
        text: 'Wallet check, reminder, back up, restore, CSV.'),
    (spot: TourSpot.tabs, title: 'Tabs',
        text: 'Lipat sa Home, Expenses o Goals.'),
    (spot: TourSpot.add, title: 'Add expense',
        text: "I-tap ang + pag may gastos. Kaya mo 'yan!"),
  ]),
  expenses('Expenses', 'Listahan ng gastos, day by day', Icons.list, [
    (spot: TourSpot.month, title: 'Month',
        text: 'Gamitin ang arrows para lumipat ng month.'),
    (spot: TourSpot.total, title: 'Total expenses',
        text: 'Total ng month na ito. I-tap para sa budget.'),
    (spot: TourSpot.quickButton, title: 'Quick Add',
        text: 'Mga favorite at monthly bill mo.'),
    (spot: TourSpot.categories, title: 'Categories',
        text: 'Tingnan kung saan napunta ang pera.'),
    (spot: TourSpot.days, title: 'Your expenses',
        text: 'Naka-group by day. I-tap ang expense para i-edit o i-delete.'),
    (spot: TourSpot.search, title: 'Search',
        text: 'Hanapin ang expense by title.'),
    (spot: TourSpot.more, title: 'More',
        text: 'Mga tool gaya ng Back up. Nandito rin ang Help.'),
    (spot: TourSpot.add, title: 'Add expense',
        text: 'I-tap ang + para mag-record ng gastos.'),
  ]),
  goals('Goals', 'Streak, no-spend days at limits', Icons.flag, [
    (spot: TourSpot.streak, title: 'Streak',
        text: 'Ilang araw kang sunod-sunod na may record.'),
    (spot: TourSpot.week, title: 'Your week',
        text: 'May coin ang araw na may record. Kasama mo ako sa today.'),
    (spot: TourSpot.noSpend, title: 'No spend today',
        text: 'Walang gastos today? I-mark dito. Pag may record na, '
            'nakasulat na "Today is recorded."'),
    (spot: TourSpot.challenge, title: 'No-spend challenge',
        text: 'Piliin kung ilang no-spend days ang target mo this week.'),
    (spot: TourSpot.limits, title: 'Monthly limits',
        text: 'Mag-set ng limit per category. Pencil: edit. Bin: remove.'),
    (spot: TourSpot.help, title: 'Help',
        text: 'Nalilito? I-tap lang ito anytime.'),
    (spot: TourSpot.more, title: 'More',
        text: 'Wallet check, reminder, back up, restore, CSV.'),
    (spot: TourSpot.add, title: 'Add expense',
        text: "May gastos? I-tap ang +. Kaya mo 'yan!"),
  ]);

  const TourTab(this.label, this.about, this.icon, this.steps);

  final String label;
  final String about;
  final IconData icon;
  final List<TourStep> steps;
}

/// Asks which tab to explain. Null when closed without a choice.
Future<TourTab?> pickTour(BuildContext context) => showModalBottomSheet<TourTab>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Text(
                'Alin ang gusto mong i-tour?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final tab in TourTab.values)
                ListTile(
                  leading: Icon(tab.icon),
                  title: Text(
                    tab.label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(tab.about),
                  onTap: () => Navigator.pop(sheet, tab),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );

/// Marks [child] as a place the tour can point at. It changes nothing on
/// screen. Unlike a GlobalKey, two can exist while one screen fades out.
class TourTarget extends StatefulWidget {
  const TourTarget(this.spot, {super.key, required this.child});

  final TourSpot spot;
  final Widget child;

  static final _found = <TourSpot, List<BuildContext>>{};

  /// The newest one on screen, or null.
  static BuildContext? find(TourSpot spot) => _found[spot]?.lastOrNull;

  @override
  State<TourTarget> createState() => _TourTargetState();
}

class _TourTargetState extends State<TourTarget> {
  @override
  void initState() {
    super.initState();
    TourTarget._found.putIfAbsent(widget.spot, () => []).add(context);
  }

  @override
  void dispose() {
    TourTarget._found[widget.spot]?.remove(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Dims the screen and points at one part of [tab] at a time.
Future<void> showTour(BuildContext context, TourTab tab) =>
    Navigator.push<void>(
      context,
      PageRouteBuilder<void>(
        opaque: false, // the real screen stays behind
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => _TourScreen(tab),
      ),
    );

class _TourScreen extends StatefulWidget {
  const _TourScreen(this.tab);

  final TourTab tab;

  @override
  State<_TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<_TourScreen> {
  // Only what is on the screen now.
  late final List<TourStep> _steps = [
    for (final step in widget.tab.steps)
      if (TourTarget.find(step.spot) != null) step,
  ];
  int _step = 0;

  /// Where the current spot is. Null while it is being found.
  Rect? _rect;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also runs again when the phone turns.
    MediaQuery.sizeOf(context);
    _point();
  }

  /// Scrolls to the current spot and measures it.
  Future<void> _point() async {
    if (_steps.isEmpty) return;
    final step = _step;
    // Scrolling is not allowed while the screen is still being built.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || step != _step) return;
    final target = TourTarget.find(_steps[step].spot);
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(target, alignment: 0.3);
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || step != _step || target == null || !target.mounted) return;

    final box = target.findRenderObject();
    final own = context.findRenderObject();
    if (box is! RenderBox || own is! RenderBox) return;
    setState(() {
      _rect = box.localToGlobal(Offset.zero) -
              own.localToGlobal(Offset.zero) &
          box.size;
    });
  }

  void _next() {
    if (_step >= _steps.length - 1) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _step++;
      _rect = null;
    });
    _point();
  }

  Widget _card(TourStep step) {
    final colors = context.colors;
    final last = _step == _steps.length - 1;

    return Material(
      color: colors.background,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const ExcludeSemantics(child: Mascot(Mood.happy, size: 60)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        step.text,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Stop'),
                ),
                Text(
                  '${_step + 1} of ${_steps.length}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.save,
                    foregroundColor: colors.onSave,
                  ),
                  child: Text(last ? 'Done' : 'Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final rect = _rect;
    // The card goes on the other half, so it does not cover the spot.
    final below = rect != null && rect.center.dy < size.height / 2;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Takes every tap, so nothing behind is pressed by mistake.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(painter: _Spotlight(rect)),
            ),
          ),
          if (rect != null)
            Positioned(
              left: 20,
              right: 20,
              // A tall spot must not push the card off the screen.
              top: below
                  ? (rect.bottom + 16)
                      .clamp(0, size.height - padding.bottom - 200)
                      .toDouble()
                  : null,
              bottom: below
                  ? null
                  : (size.height - rect.top + 16)
                      .clamp(padding.bottom + 8, size.height),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: _card(_steps[_step]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dark everywhere except around [spot], which gets a yellow line.
class _Spotlight extends CustomPainter {
  const _Spotlight(this.spot);

  final Rect? spot;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Paint()..color = const Color(0xB80A0A14);
    final screen = Path()..addRect(Offset.zero & size);
    final rect = spot;
    if (rect == null) {
      canvas.drawPath(screen, dim);
      return;
    }

    final hole = RRect.fromRectAndRadius(
      rect.inflate(4),
      const Radius.circular(20),
    );
    canvas.drawPath(
      Path.combine(PathOperation.difference, screen, Path()..addRRect(hole)),
      dim,
    );
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFFC933),
    );
  }

  @override
  bool shouldRepaint(_Spotlight old) => old.spot != spot;
}
