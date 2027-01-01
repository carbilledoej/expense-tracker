import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'recap_data.dart';
import 'season_scene.dart';
import 'theme.dart';

/// A screen where the friend says something at the top. The [actions] stay
/// at the bottom while the rest scrolls.
class FriendPage extends StatelessWidget {
  const FriendPage({
    super.key,
    required this.title,
    this.mood = Mood.happy,
    required this.message,
    required this.children,
    this.actions = const [],
    this.corner,
  });

  final String title;
  final Mood mood;
  final String message;
  final List<Widget> children;
  final List<Widget> actions;

  /// Shown at the end of the top bar.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: colors.header,
        foregroundColor: colors.onHeader,
        scrolledUnderElevation: 0,
        actions: [?corner],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        const Positioned.fill(child: SeasonScene(ground: 0.75)),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
                          child: MascotSpeech(mood: mood, message: message),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A text button for the top bar. It shrinks when the text is large.
class CornerButton extends StatelessWidget {
  const CornerButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: context.colors.onHeader,
          ),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}

const _actionText = TextStyle(
  fontFamily: 'Nunito',
  fontSize: 18,
  fontWeight: FontWeight.w800,
);

/// The most likely choice, in the color of the Save button.
class MainAction extends StatelessWidget {
  const MainAction(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        backgroundColor: context.colors.save,
        foregroundColor: context.colors.onSave,
        textStyle: _actionText,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

class OtherAction extends StatelessWidget {
  const OtherAction(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        textStyle: _actionText,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// The colored card with the most important number of a screen.
class BigNumber extends StatelessWidget {
  const BigNumber({
    super.key,
    required this.label,
    required this.value,
    this.note,
  });

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
      decoration: BoxDecoration(
        color: colors.main,
        borderRadius: BorderRadius.circular(28),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: colors.onMain,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (note != null) Text(note!),
          ],
        ),
      ),
    );
  }
}

/// A name with its value at the end of the line.
class ValueLine extends StatelessWidget {
  const ValueLine(this.label, this.value, {super.key, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 16,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}

/// A card around some lines.
class LinesCard extends StatelessWidget {
  const LinesCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 11, 18, 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

String countExpenses(int n) => n == 1 ? '1 expense' : '$n expenses';

/// A date such as 28 Dec, with the year when it is not the year of [now].
String shortDate(DateTime d, DateTime now) {
  final day = '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';
  return d.year == now.year ? day : '$day ${d.year}';
}

/// Counts days on the calendar, so last night is yesterday.
String daysAgo(DateTime d, DateTime now) {
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(d.year, d.month, d.day))
      .inDays;
  if (days <= 0) return 'today';
  return days == 1 ? 'yesterday' : '$days days ago';
}
