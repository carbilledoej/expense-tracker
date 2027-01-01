import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'season_scene.dart';
import 'theme.dart';
import 'walkthrough.dart';
import 'widgets.dart';

/// One thing to explain. Without icons it is a "Paano ba...?" answer.
typedef _Tip = ({List<IconData> icons, String title, String text});

_Tip _tip(IconData icon, String title, String text) =>
    (icons: [icon], title: title, text: text);

/// The text is Taglish. Button names stay in English, as on the screens.
final _sections = <(String, List<_Tip>)>[
  (
    'Sa taas ng screen',
    [
      _tip(Icons.savings, 'Budget',
          'I-set kung magkano ang plano mong gastusin this month.'),
      _tip(Icons.insights, 'Monthly recaps',
          'Tingnan kung kumusta ang past months mo.'),
      _tip(Icons.palette, 'Season and friend',
          'Palitan ang colors at ang friend mo.'),
      _tip(Icons.help, 'Help', "Dito sa page na 'to. Nasa Home at Goals."),
      _tip(Icons.search, 'Search',
          'Sa Expenses: hanapin ang expense by title.'),
      _tip(Icons.clear, 'Clear', 'Sa Search: burahin ang tina-type mo.'),
      _tip(Icons.more_vert, 'More',
          'Iba pang tools. Nandito rin ang Help.'),
    ],
  ),
  (
    'Sa loob ng More',
    [
      _tip(Icons.account_balance_wallet, 'Wallet check',
          'Hanapin ang gastos na nakalimutan mong i-record.'),
      _tip(Icons.notifications, 'Daily reminder',
          'Switch: on o off. I-tap ang row para palitan ang oras.'),
      _tip(Icons.receipt_long, 'Bill reminders',
          'Paalala bago ang due date. Ikaw ang pipili ng araw at oras.'),
      _tip(Icons.save, 'Back up',
          'Mag-save ng copy ng records mo. Makikita kung kailan ang huli.'),
      _tip(Icons.restore, 'Restore',
          'Ibalik ang records. Ipapakita muna ang idadagdag.'),
      _tip(Icons.table_chart, 'Export CSV',
          'File para sa Excel: this month o everything.'),
    ],
  ),
  (
    'Sa baba ng screen',
    [
      _tip(Icons.home, 'Home', 'Buong month mo, isang tingin lang.'),
      _tip(Icons.list, 'Expenses', 'Lahat ng gastos, day by day.'),
      _tip(Icons.flag, 'Goals', 'No-spend days, streak at limits.'),
      _tip(Icons.add, 'Add expense', 'I-record ang nagastos mo.'),
    ],
  ),
  (
    'Sa Home',
    [
      _tip(Icons.touch_app, 'I-tap ang friend mo',
          'Para palitan ang season at friend.'),
      _tip(Icons.credit_card, 'Spending card',
          'I-tap para i-set o baguhin ang budget.'),
      _tip(Icons.more_horiz, 'Favorites, More o Set up',
          'One tap para sa lagi mong gastos.'),
      _tip(Icons.receipt_long, 'Due na',
          'Tingnan: i-record o i-skip ang due. Mamaya: itago muna '
              'hanggang bukas.'),
      _tip(Icons.bar_chart, 'Graph',
          'I-tap ang month para makita ang amounts. Pili ng 3 to 24 months.'),
      (
        icons: [Icons.visibility, Icons.close],
        title: 'Recap card',
        text: 'See para buksan. X para isara.',
      ),
    ],
  ),
  (
    'Pag-add at pag-edit',
    [
      _tip(Icons.dialpad, 'Number pad', 'I-type ang amount.'),
      _tip(Icons.backspace_outlined, 'Erase',
          'Tap: isang digit. Hold: burahin lahat.'),
      _tip(Icons.category, 'Category', 'Piliin kung saan napunta ang pera.'),
      _tip(Icons.calendar_today, 'Today, Yesterday, Pick date',
          'Kailan mo ginastos.'),
      _tip(Icons.repeat, 'Ulitin?',
          'Para sa gastos na umuulit. Tatanungin ka muna pag due na.'),
      _tip(Icons.delete, 'Delete',
          'Lalabas pag nag-e-edit. Magtatanong muna.'),
    ],
  ),
  (
    'Expenses at Quick Add',
    [
      (
        icons: [Icons.chevron_left, Icons.chevron_right],
        title: 'Month arrows',
        text: 'Lipat sa ibang month.',
      ),
      _tip(Icons.bolt, 'Quick Add', 'Mga favorite at monthly bill mo.'),
      _tip(Icons.pie_chart, 'Categories', 'Total ng bawat category.'),
      _tip(Icons.touch_app, 'I-tap ang expense', 'Para i-edit.'),
      (
        icons: [Icons.add, Icons.more_vert],
        title: 'Sa Quick Add screen',
        text: 'Plus: mag-save ng favorite o monthly bill. '
            'Three dots: i-edit o i-remove.',
      ),
    ],
  ),
  (
    'Goals at recap',
    [
      (
        icons: [Icons.check, Icons.undo],
        title: 'No spend today',
        text: 'I-mark ang araw na walang gastos. Undo kung nagkamali.',
      ),
      _tip(Icons.arrow_drop_down, 'Weekly target',
          'Ilang no-spend days ang gusto mo.'),
      (
        icons: [Icons.edit, Icons.delete],
        title: 'Category limits',
        text: 'I-edit o i-remove ang monthly limit.',
      ),
      _tip(Icons.payments, 'Actually saved',
          'Optional: ilagay ang totoong naipon sa recap.'),
    ],
  ),
  (
    'Sa Home screen ng phone',
    [
      _tip(Icons.widgets, 'Widget',
          'Makikita ang total mo. Plus: mag-add agad ng expense.'),
    ],
  ),
  (
    'Paano ba...?',
    [
      (
        icons: [],
        title: 'Mag-add ng expense?',
        text: 'I-tap ang + button, i-type ang amount, pumili ng category, '
            'tapos Save expense.',
      ),
      (
        icons: [],
        title: 'Mag-set ng budget?',
        text: 'I-tap ang piggy bank, i-type ang amount, tapos Save.',
      ),
      (
        icons: [],
        title: 'Gamitin ang Wallet check?',
        text: 'I-tap ang three dots, Wallet check, tapos "Paano ito?" para sa '
            'maikling demo.',
      ),
      (
        icons: [],
        title: 'I-keep safe ang records ko?',
        text: 'I-tap ang three dots, tapos Back up.',
      ),
    ],
  ),
];

/// Explains every button and icon.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Widget _row(BuildContext context, _Tip tip) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (tip.icons.isNotEmpty) ...[
                ExcludeSemantics(
                  child: Container(
                    width: 56,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final icon in tip.icons)
                          Icon(icon, size: tip.icons.length > 1 ? 22 : 26),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(tip.text),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help'),
        backgroundColor: colors.header,
        foregroundColor: colors.onHeader,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          // Room for the phone's navigation buttons.
          bottom: 24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Stack(
              children: [
                Positioned.fill(child: SeasonScene(ground: 0.75)),
                Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 20, 12),
                  child: MascotSpeech(
                    mood: Mood.happy,
                    message: "Tara! I'll show you. Easy lang 'to.",
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    // Home starts the tour when this screen closes.
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.save,
                      foregroundColor: colors.onSave,
                    ),
                    icon: const Icon(Icons.assistant_direction),
                    label: const Text('Show me around'),
                  ),
                  const SizedBox(height: 4),
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WalkthroughScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.replay),
                    label: const Text('Ulitin ang walkthrough'),
                  ),
                  for (final (title, tips) in _sections) ...[
                    SectionTitle(title),
                    for (final tip in tips) _row(context, tip),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
