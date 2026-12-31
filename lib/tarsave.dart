import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'mascot.dart';

const _fur = Color(0xFFB87545);
const _face = Color(0xFFCF8A53);
const _limb = Color(0xFF9C5F36);
const _paw = Color(0xFF7A4526);
const _cream = Color(0xFFFBE0B8);
const _line = Color(0xFF5B3018);
const _red = Color(0xFFE4483A);

/// Tarsave the tarsier, holding his coin.
class Tarsave extends Character {
  const Tarsave();

  @override
  String get name => 'Tarsave';

  @override
  void paint(Canvas canvas, Mood mood) {
    // Tail and feet.
    _stroke(canvas, 'M 92 206 C 40 218 14 186 30 158', _limb, 8);
    _oval(canvas, 31, 154, 9, 14, _paw);
    _oval(canvas, 96, 223, 20, 9, _limb);
    _oval(canvas, 144, 223, 20, 9, _limb);

    // Body and ears.
    _oval(canvas, 120, 182, 43, 43, _fur);
    _oval(canvas, 120, 190, 28, 30, _cream);
    _oval(canvas, 44, 58, 27, 35, _fur, -32);
    _oval(canvas, 46, 61, 16, 23, const Color(0xFFFF9E8A), -32);
    _oval(canvas, 196, 58, 27, 35, _fur, 32);
    _oval(canvas, 194, 61, 16, 23, const Color(0xFFFF9E8A), 32);

    // Head and hair.
    _oval(canvas, 120, 98, 82, 65, _face);
    _fill(canvas, 'M 110 36 Q 114 20 122 24 Q 118 28 126 36 Z', _limb);

    _eyes(canvas, mood);

    // Cheeks, muzzle and nose.
    _oval(canvas, 50, 128, 11, 7, const Color(0xB3FF8A73));
    _oval(canvas, 190, 128, 11, 7, const Color(0xB3FF8A73));
    _oval(canvas, 120, 136, 25, 17, _cream);
    _oval(canvas, 120, 126, 7, 5, _line);

    _mouth(canvas, mood);
    _coin(canvas);
    _arms(canvas, mood);

    if (mood == Mood.sad) {
      _fill(
        canvas,
        'M 56 128 Q 48 142 56 146 Q 64 142 56 128 Z',
        const Color(0xFF3DA9FC),
      );
    }
    if (mood == Mood.sleepy) {
      const zzz = 'M 200 22 L 216 22 L 200 40 L 216 40 '
          'M 222 0 L 233 0 L 222 13 L 233 13';
      // The white edge keeps it readable in dark mode.
      _stroke(canvas, zzz, const Color(0xFFFFFFFF), 9);
      _stroke(canvas, zzz, const Color(0xFF4B4E9E), 5);
    }
  }

  void _eyes(Canvas canvas, Mood mood) {
    if (mood == Mood.celebrate || mood == Mood.sleepy) {
      _stroke(
        canvas,
        mood == Mood.celebrate
            ? 'M 62 102 Q 83 76 104 102 M 136 102 Q 157 76 178 102'
            : 'M 62 96 Q 83 116 104 96 M 136 96 Q 157 116 178 96',
        _line,
        6,
      );
      return;
    }

    // Worried looks up, sad looks down.
    final double look = switch (mood) {
      Mood.worried => -4,
      Mood.sad => 6,
      _ => 0,
    };

    for (final double x in const [83, 157]) {
      _oval(canvas, x, 96, 34, 34, const Color(0xFFFFF6E3));
      _oval(canvas, x, 96, 29, 29, const Color(0xFFFFB020));
    }
    for (final double x in const [84, 156]) {
      _oval(canvas, x, 96 + look, 20, 20, const Color(0xFF2B1A12));
      _oval(canvas, x - 7, 88 + look, 7.5, 7.5, const Color(0xFFFFFFFF));
      _oval(canvas, x + 7, 103 + look, 3.5, 3.5, const Color(0xFFFFFFFF));
    }

    if (mood == Mood.worried) {
      _stroke(
        canvas,
        'M 58 56 Q 74 44 94 46 M 182 56 Q 166 44 146 46',
        _paw,
        6,
      );
    } else if (mood == Mood.sad) {
      _stroke(
        canvas,
        'M 54 62 Q 72 52 92 44 M 186 62 Q 168 52 148 44',
        _paw,
        6,
      );
    }
  }

  void _mouth(Canvas canvas, Mood mood) {
    switch (mood) {
      case Mood.happy:
        _stroke(canvas, 'M 109 135 Q 120 148 131 135', _line, 4);
      case Mood.worried:
        _stroke(
          canvas,
          'M 108 141 Q 114 135 120 141 Q 126 147 132 141',
          _line,
          4,
        );
      case Mood.sad:
        _stroke(canvas, 'M 110 144 Q 120 134 130 144', _line, 4);
      case Mood.jump || Mood.celebrate:
        const open = 'M 107 134 Q 120 156 133 134 Z';
        _fill(canvas, open, _red);
        _stroke(canvas, open, _line, 4);
      case Mood.sleepy:
        _oval(canvas, 120, 142, 7, 7, _line);
        _oval(canvas, 120, 142, 3, 3, _red);
    }
  }

  void _coin(Canvas canvas) {
    _oval(canvas, 120, 194, 23, 23, const Color(0xFFD99400));
    _oval(canvas, 120, 194, 19, 19, const Color(0xFFFFD43B));
    // The peso sign.
    _stroke(
      canvas,
      'M 115 205 L 115 183 L 121 183 C 129 183 129 195 121 195 L 115 195 '
      'M 109 187 L 132 187 M 109 191 L 132 191',
      const Color(0xFF9A6500),
      3,
    );
  }

  void _arms(Canvas canvas, Mood mood) {
    final bothUp = mood == Mood.jump || mood == Mood.celebrate;
    final rightUp = bothUp || mood == Mood.happy; // happy waves

    if (bothUp) {
      _stroke(canvas, 'M 82 172 C 54 172 40 160 32 140', _limb, 12);
      _fingers(canvas, const [Offset(23, 134), Offset(31, 129), Offset(40, 132)]);
    } else {
      _stroke(canvas, 'M 84 170 C 74 186 84 198 98 196', _limb, 12);
      _fingers(canvas, const [Offset(101, 190), Offset(103, 198)]);
    }

    if (rightUp) {
      _stroke(canvas, 'M 158 172 C 186 172 200 160 208 140', _limb, 12);
      _fingers(
        canvas,
        const [Offset(200, 132), Offset(209, 129), Offset(217, 134)],
      );
    } else {
      _stroke(canvas, 'M 156 170 C 166 186 156 198 142 196', _limb, 12);
      _fingers(canvas, const [Offset(139, 190), Offset(137, 198)]);
    }
  }

  void _fingers(Canvas canvas, List<Offset> tips) {
    for (final tip in tips) {
      _oval(canvas, tip.dx, tip.dy, 5, 5, _paw);
    }
  }
}

/// An oval from its center and radii, turned by [degrees].
void _oval(
  Canvas canvas,
  double x,
  double y,
  double rx,
  double ry,
  Color color, [
  double degrees = 0,
]) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(degrees * pi / 180);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
    Paint()..color = color,
  );
  canvas.restore();
}

void _fill(Canvas canvas, String shape, Color color) {
  canvas.drawPath(_path(shape), Paint()..color = color);
}

void _stroke(Canvas canvas, String shape, Color color, double width) {
  canvas.drawPath(
    _path(shape),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

/// Reads a shape written like an SVG path, with a space between all parts.
/// Knows M (move), L (line), Q and C (curves) and Z (close).
Path _path(String shape) {
  final path = Path();
  final parts = shape.split(' ');
  var i = 0;
  double next() => double.parse(parts[i++]);

  while (i < parts.length) {
    switch (parts[i++]) {
      case 'M':
        path.moveTo(next(), next());
      case 'L':
        path.lineTo(next(), next());
      case 'Q':
        path.quadraticBezierTo(next(), next(), next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Z':
        path.close();
    }
  }
  return path;
}
