import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'money_moments.dart';
import 'theme.dart';

/// The week as a path from Monday to the alkansya. The friend stands on
/// today.
class GoalPath extends StatelessWidget {
  const GoalPath({
    super.key,
    required this.recorded,
    required this.today,
    required this.mood,
    this.drops = 0,
  });

  /// Monday to Sunday.
  final List<bool> recorded;

  /// 0 for Monday.
  final int today;
  final Mood mood;

  /// A coin drops into the alkansya each time this grows.
  final int drops;

  static const _height = 330.0;
  static const _friend = 78.0;
  static const _mark = 42.0;

  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
    'Sunday',
  ];

  // Across as a part of the width, and down in pixels.
  static const _stops = [
    Offset(0.14, 292), Offset(0.48, 276), Offset(0.84, 254), //
    Offset(0.60, 192), Offset(0.32, 194), //
    Offset(0.14, 116), Offset(0.42, 92),
  ];
  static const _end = Offset(0.78, 66);

  Widget _dayMark(BuildContext context, int day) {
    final colors = context.colors;
    final done = recorded[day];
    return Semantics(
      container: true,
      label: '${_days[day]}${day == today ? ', today' : ''}, '
          '${done ? 'recorded' : 'not recorded'}',
      child: ExcludeSemantics(
        child: Container(
          width: _mark,
          height: _mark,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done ? const Color(0xFFFFD43B) : colors.background,
            shape: BoxShape.circle,
            border: Border.all(
              color: done
                  ? const Color(0xFFD99400)
                  : colors.onHeader.withValues(alpha: 0.35),
              width: 3,
            ),
          ),
          child: Text(
            _days[day][0],
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: done ? const Color(0xFF23263B) : colors.onHeader,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          Offset place(Offset stop) => Offset(stop.dx * width, stop.dy);
          final stops = _stops.map(place).toList();
          final end = place(_end);
          final now = stops[today];

          return Stack(
            // A friend that hops on Sunday goes a little above the path.
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter(
                    [...stops, end],
                    context.colors.onHeader.withValues(alpha: 0.25),
                  ),
                ),
              ),
              Positioned(
                left: end.dx - 52,
                top: end.dy - 58,
                child: SavingAlkansya(size: 104, drops: drops),
              ),
              for (var i = 0; i < 7; i++)
                Positioned(
                  left: stops[i].dx - _mark / 2,
                  top: stops[i].dy - _mark / 2,
                  child: _dayMark(context, i),
                ),
              Positioned(
                left: (now.dx - _friend / 2).clamp(0.0, width - _friend),
                top: now.dy - 14 - _friend,
                child: Mascot(mood, size: _friend, bob: true),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A dotted line that bends softly through every stop.
class _PathPainter extends CustomPainter {
  const _PathPainter(this.stops, this.color);

  final List<Offset> stops;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(stops.first.dx, stops.first.dy);
    for (var i = 0; i < stops.length - 1; i++) {
      final before = stops[i == 0 ? 0 : i - 1];
      final from = stops[i];
      final to = stops[i + 1];
      final after = stops[i + 2 < stops.length ? i + 2 : i + 1];
      final a = from + (to - before) / 6;
      final b = to - (after - from) / 6;
      path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
    }

    final paint = Paint()..color = color;
    for (final part in path.computeMetrics()) {
      for (double d = 0; d < part.length; d += 17) {
        final dot = part.getTangentForOffset(d);
        if (dot != null) canvas.drawCircle(dot.position, 4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.color != color || old.stops.last != stops.last;
}
