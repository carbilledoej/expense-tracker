import 'package:material_ui/material_ui.dart';

import 'tarsave.dart';

enum Mood { happy, worried, sad, jump, celebrate, sleepy }

/// A character the app can show. To add one, extend this class like
/// Tarsave does and draw every mood on a 240 x 240 area.
abstract class Character {
  const Character();

  String get name;

  void paint(Canvas canvas, Mood mood);
}

/// The budget share where the character starts to worry.
const closeToLimit = 0.8;

/// The mood on Home. The budget comes first, then today's record.
Mood homeMood({
  required double spent,
  required double? budget,
  required bool recordedToday,
}) {
  if (budget != null) {
    if (spent > budget) return Mood.sad;
    if (spent >= budget * closeToLimit) return Mood.worried;
  }
  return recordedToday ? Mood.happy : Mood.sleepy;
}

/// The mood on Goals. A finished challenge or a full week is celebrated.
Mood goalsMood({
  required int noSpendDays,
  required int target,
  required int streak,
  required bool recordedToday,
}) {
  final fullWeek = recordedToday && streak > 0 && streak % 7 == 0;
  if (noSpendDays >= target || fullWeek) return Mood.celebrate;
  return recordedToday ? Mood.happy : Mood.sleepy;
}

/// What the character says. It encourages and never scolds.
String moodMessage(Mood mood) {
  return switch (mood) {
    Mood.happy => 'You still have plenty left!',
    Mood.worried => "Let's slow down a little.",
    Mood.sad => "It happens. Let's recover next month!",
    Mood.jump => 'Got it!',
    Mood.celebrate => 'You did it!',
    Mood.sleepy => 'Any expenses today?',
  };
}

class Mascot extends StatelessWidget {
  const Mascot(
    this.mood, {
    super.key,
    required this.size,
    this.character = const Tarsave(),
  });

  final Mood mood;
  final double size;
  final Character character;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: character.name,
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _MascotPainter(character, mood),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter(this.character, this.mood);

  final Character character;
  final Mood mood;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240);
    character.paint(canvas, mood);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.mood != mood || old.character != character;
}

/// The character with a speech bubble beside it.
class MascotSpeech extends StatelessWidget {
  const MascotSpeech({super.key, required this.mood, required this.message});

  final Mood mood;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Mascot(mood, size: 130),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            margin: const EdgeInsets.only(top: 14, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              // The small corner points at the character.
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 17,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
