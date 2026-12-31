import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'folklore.dart';
import 'look.dart';
import 'motion.dart';
import 'tarsave.dart';

enum Mood { happy, worried, sad, jump, celebrate, sleepy }

/// A character the app can show. To add one, extend this class like
/// Tarsave does and draw every mood on a 240 x 240 area.
abstract class Character {
  const Character();

  String get name;

  void paint(Canvas canvas, Mood mood);
}

Character characterOf(Friend friend) => switch (friend) {
      Friend.tarsave => const Tarsave(),
      Friend.bakunawa => const Bakunawa(),
      Friend.duwende => const Duwende(),
      Friend.sirena => const Sirena(),
    };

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

/// Draws the character. It hops when it jumps or celebrates, then rests.
class Mascot extends StatefulWidget {
  const Mascot(
    this.mood, {
    super.key,
    required this.size,
    this.bob = false,
    this.character,
  });

  final Mood mood;
  final double size;

  /// Moves gently up and down for a while in the other moods.
  final bool bob;
  /// Null shows the friend the user chose.
  final Character? character;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  static const _hops = 3;
  static const _bobs = 4;

  late final AnimationController _controller;

  bool get _hopping =>
      widget.mood == Mood.jump || widget.mood == Mood.celebrate;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _move();
  }

  @override
  void didUpdateWidget(Mascot old) {
    super.didUpdateWidget(old);
    if (widget.mood != old.mood || widget.bob != old.bob) _move();
  }

  void _move() {
    if (reducedMotion(context) || (!_hopping && !widget.bob)) {
      _controller.value = 0; // also stops a running move
      return;
    }
    _controller.duration = _hopping
        ? const Duration(milliseconds: 900) * _hops
        : const Duration(milliseconds: 2400) * _bobs;
    _controller.forward(from: 0);
  }

  /// How far up the character is now.
  double get _height {
    if (_hopping) {
      final t = _controller.value * _hops % 1;
      final up = t < 0.4 ? t / 0.4 : (1 - t) / 0.6;
      return Curves.easeInOut.transform(up) * widget.size * 0.07;
    }
    final t = _controller.value * _bobs % 1;
    return (1 - cos(t * 2 * pi)) / 2 * widget.size * 0.035;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: look,
      builder: (_, value, _) =>
          _build(widget.character ?? characterOf(value.friend)),
    );
  }

  Widget _build(Character character) {
    return Semantics(
      label: character.name,
      image: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -_height),
          child: child,
        ),
        // Drawn once, then only moved.
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: _MascotPainter(character, widget.mood),
          ),
        ),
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
  const MascotSpeech({
    super.key,
    required this.mood,
    required this.message,
    this.onTap,
  });

  final Mood mood;
  final String message;

  /// When the character is tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      // The bubble stays low, so the scene shows above it.
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          button: onTap != null,
          onTap: onTap,
          onTapHint: onTap == null ? null : 'change the season and friend',
          child: GestureDetector(
            onTap: onTap,
            excludeFromSemantics: true,
            child: Mascot(mood, size: 130, bob: true),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            margin: const EdgeInsets.only(top: 14, bottom: 10),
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
