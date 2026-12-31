import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'shapes.dart';

// Friends from Philippine folklore. All of them are friendly here.

const _ink = Color(0xFF2B1A12);
const _white = Color(0xFFFFFFFF);
const _red = Color(0xFFB8323F);
const _blush = Color(0xB3FF8A73);

/// Jumping and celebrating friends put their arms (or tail) up.
bool _cheers(Mood mood) => mood == Mood.jump || mood == Mood.celebrate;

/// Celebrating eyes curve up and sleepy eyes curve down. The others are open.
bool _eyesClosed(Mood mood) => mood == Mood.celebrate || mood == Mood.sleepy;

void _eyes(Canvas canvas, Mood mood, List<double> xs, double y, double r) {
  if (_eyesClosed(mood)) {
    final bend = y + (mood == Mood.celebrate ? -r * 1.5 : r * 1.2);
    for (final x in xs) {
      drawStroke(
        canvas,
        'M ${x - r} $y Q $x $bend ${x + r} $y',
        _ink,
        5,
      );
    }
    return;
  }

  // Worried looks up, sad looks down.
  double look = 0;
  if (mood == Mood.worried) look = -r * 0.25;
  if (mood == Mood.sad) look = r * 0.3;
  for (final x in xs) {
    drawOval(canvas, x, y + look, r, r, _ink);
    drawOval(canvas, x - r * 0.35, y + look - r * 0.35, r * 0.38, r * 0.38,
        _white);
  }
}

/// Raised in the middle, for worried and sad.
void _brows(Canvas canvas, Mood mood, List<double> xs, double y) {
  if (mood != Mood.worried && mood != Mood.sad) return;
  drawStroke(
    canvas,
    'M ${xs[0] - 11} ${y + 4} L ${xs[0] + 9} ${y - 4} '
    'M ${xs[1] + 11} ${y + 4} L ${xs[1] - 9} ${y - 4}',
    _ink,
    5,
  );
}

void _mouth(Canvas canvas, Mood mood, double x, double y) {
  if (_cheers(mood)) {
    final open = 'M ${x - 16} $y Q $x ${y + 27} ${x + 16} $y Z';
    fillShape(canvas, open, _red);
    drawStroke(canvas, open, _ink, 4);
  } else if (mood == Mood.sleepy) {
    drawOval(canvas, x, y + 6, 7, 7, _ink);
    drawOval(canvas, x, y + 6, 3, 3, _red);
  } else {
    var line = 'M ${x - 15} $y Q $x ${y + 17} ${x + 15} $y';
    if (mood == Mood.worried) {
      line = 'M ${x - 14} ${y + 5} Q ${x - 7} ${y - 2} $x ${y + 5} '
          'Q ${x + 7} ${y + 12} ${x + 14} ${y + 5}';
    }
    if (mood == Mood.sad) {
      line = 'M ${x - 12} ${y + 10} Q $x ${y - 3} ${x + 12} ${y + 10}';
    }
    drawStroke(canvas, line, _ink, 5);
  }
}

void _tear(Canvas canvas, Mood mood, double x, double y) {
  if (mood != Mood.sad) return;
  fillShape(
    canvas,
    'M $x $y Q ${x - 8} ${y + 14} $x ${y + 18} '
    'Q ${x + 8} ${y + 14} $x $y Z',
    const Color(0xFF3DA9FC),
  );
}

/// A sea serpent. In the old stories it swallows the moon.
class Bakunawa extends Character {
  const Bakunawa();

  static const _skin = Color(0xFF2BB8B0);
  static const _body = Color(0xFF1E9E9A);
  static const _belly = Color(0xFF8FE0D6);
  static const _fin = Color(0xFFFF8A6B);

  @override
  String get name => 'Bakunawa';

  @override
  void paint(Canvas canvas, Mood mood) {
    // Body, with the tail up when it cheers.
    const coil = 'M 62 216 C 10 214 14 150 56 158 C 92 166 70 204 112 208 ';
    if (_cheers(mood)) {
      drawStroke(canvas, '${coil}C 180 216 220 192 208 158', _body, 30);
      fillShape(
        canvas,
        'M 199 162 L 178 118 L 207 134 L 236 112 L 219 162 Z',
        _fin,
      );
    } else {
      drawStroke(canvas, '${coil}C 170 214 214 190 196 152', _body, 30);
      fillShape(canvas, 'M 192 148 L 228 130 L 214 158 L 234 172 L 198 166 Z',
          _fin);
    }
    fillShape(
      canvas,
      'M 112 216 C 100 190 96 160 104 130 L 150 130 '
      'C 160 170 150 200 140 214 Z',
      _body,
    );
    fillShape(
      canvas,
      'M 118 208 C 112 188 112 162 118 144 L 138 144 '
      'C 144 168 140 192 132 206 Z',
      const Color(0xFFFFE7A8),
    );

    // Horns, side fins and head.
    fillShape(canvas, 'M 66 54 L 48 14 L 92 40 Z', const Color(0xFFFFC933));
    fillShape(canvas, 'M 174 54 L 192 14 L 148 40 Z', const Color(0xFFFFC933));
    fillShape(
        canvas, 'M 50 90 L 18 72 L 34 104 L 16 122 L 52 122 Z', _fin);
    fillShape(
        canvas, 'M 190 90 L 222 72 L 206 104 L 224 122 L 188 122 Z', _fin);
    drawOval(canvas, 120, 94, 76, 64, _skin);
    drawOval(canvas, 120, 124, 50, 30, _belly);

    if (!_eyesClosed(mood)) {
      drawOval(canvas, 90, 82, 21, 21, _white);
      drawOval(canvas, 150, 82, 21, 21, _white);
    }
    _eyes(canvas, mood, const [91, 149], 84, 13);
    _brows(canvas, mood, const [90, 150], 54);
    drawOval(canvas, 108, 110, 3.5, 3.5, _ink);
    drawOval(canvas, 132, 110, 3.5, 3.5, _ink);
    drawOval(canvas, 62, 112, 10, 7, _blush);
    drawOval(canvas, 178, 112, 10, 7, _blush);

    // A grin with two small fangs.
    if (mood == Mood.happy || _cheers(mood)) {
      final deep = _cheers(mood) ? 166 : 154;
      final grin = 'M 96 125 Q 120 $deep 144 125 Z';
      fillShape(canvas, grin, _red);
      fillShape(canvas,
          'M 104 126 L 110 136 L 116 126 Z M 124 126 L 130 136 L 136 126 Z',
          _white);
      drawStroke(canvas, grin, _ink, 4);
    } else {
      _mouth(canvas, mood, 120, 126);
    }
    drawCoin(canvas, 128, 184, 0.8);
    _tear(canvas, mood, 84, 106);
    if (mood == Mood.sleepy) drawSleep(canvas, 0);
  }
}

/// A tiny helper with a big hat, who lives in a small hill.
class Duwende extends Character {
  const Duwende();

  static const _skin = Color(0xFFF7C79B);
  static const _green = Color(0xFF2F9E63);
  static const _brown = Color(0xFF5B3018);
  static const _hat = Color(0xFFE4483A);

  @override
  String get name => 'Duwende';

  @override
  void paint(Canvas canvas, Mood mood) {
    // Hill, shoes and clothes.
    fillShape(canvas, 'M 30 232 Q 120 176 210 232 Z', const Color(0xFF8A5A36));
    drawOval(canvas, 96, 212, 22, 11, _brown);
    drawOval(canvas, 144, 212, 22, 11, _brown);
    fillShape(canvas, 'M 82 208 Q 84 150 120 146 Q 156 150 158 208 Z', _green);
    drawStroke(canvas, 'M 85 182 L 155 182', _brown, 9);

    // Ears, head and hat.
    fillShape(canvas, 'M 76 100 L 22 90 Q 36 124 72 138 Z',
        const Color(0xFFF2B98A));
    fillShape(canvas, 'M 164 100 L 218 90 Q 204 124 168 138 Z',
        const Color(0xFFF2B98A));
    drawOval(canvas, 120, 116, 56, 56, _skin);
    fillShape(
      canvas,
      'M 62 92 Q 84 30 150 10 Q 188 4 196 34 Q 172 28 166 46 '
      'Q 182 70 178 92 Q 120 66 62 92 Z',
      _hat,
    );
    drawStroke(canvas, 'M 62 92 Q 120 66 178 92', const Color(0xFFFFC933), 10);
    drawOval(canvas, 194, 36, 10, 10, const Color(0xFFFFC933));

    _eyes(canvas, mood, const [99, 141], 118, 11);
    _brows(canvas, mood, const [99, 141], 98);
    drawOval(canvas, 120, 131, 8, 6, const Color(0xFFE59A73));
    drawOval(canvas, 80, 138, 10, 7, _blush);
    drawOval(canvas, 160, 138, 10, 7, _blush);
    _mouth(canvas, mood, 120, 144);
    drawCoin(canvas, 120, 190, 0.95);

    // Arms. A happy one waves.
    if (_cheers(mood)) {
      drawStroke(canvas, 'M 90 172 C 68 174 50 166 42 154', _green, 15);
      drawOval(canvas, 38, 147, 10, 10, _skin);
    } else {
      drawOval(canvas, 95, 191, 10, 10, _skin);
    }
    if (_cheers(mood) || mood == Mood.happy) {
      drawStroke(canvas, 'M 150 172 C 172 174 190 166 198 154', _green, 15);
      drawOval(canvas, 202, 147, 10, 10, _skin);
    } else {
      drawOval(canvas, 145, 191, 10, 10, _skin);
    }
    _tear(canvas, mood, 86, 128);
    if (mood == Mood.sleepy) drawSleep(canvas, 50);
  }
}

/// A mermaid with a star in her hair.
class Sirena extends Character {
  const Sirena();

  static const _skin = Color(0xFFE9AE7E);
  static const _hair = Color(0xFF2B2140);
  static const _tail = Color(0xFF22A895);

  @override
  String get name => 'Sirena';

  @override
  void paint(Canvas canvas, Mood mood) {
    // Long hair, then the tail and her top.
    fillShape(
      canvas,
      'M 58 100 C 30 140 46 176 22 190 C 60 204 84 180 88 150 Z '
      'M 182 100 C 210 140 194 176 218 190 C 180 204 156 180 152 150 Z',
      _hair,
    );
    fillShape(
      canvas,
      'M 92 164 Q 90 214 138 220 Q 166 222 182 206 Q 150 196 148 164 Z',
      _tail,
    );
    fillShape(
      canvas,
      'M 176 208 Q 200 176 228 184 Q 212 196 214 206 Q 224 214 232 230 '
      'Q 198 236 176 208 Z',
      const Color(0xFF8A63E8),
    );
    drawStroke(
      canvas,
      'M 106 196 Q 114 204 122 196 M 126 198 Q 134 206 142 198',
      const Color(0xFFA9EBDD),
      3,
    );
    fillShape(canvas, 'M 90 174 Q 90 134 120 134 Q 150 134 150 174 Z',
        const Color(0xFFFF7F96));

    // Head, fringe and star.
    drawOval(canvas, 120, 92, 66, 66, _hair);
    drawOval(canvas, 120, 100, 50, 48, _skin);
    fillShape(
      canvas,
      'M 70 92 Q 76 44 124 44 Q 166 46 172 94 Q 140 88 124 66 '
      'Q 108 90 70 92 Z',
      _hair,
    );
    fillShape(
      canvas,
      'M 164 40 L 172 54 L 188 56 L 176 67 L 179 83 L 164 75 L 149 83 '
      'L 152 67 L 140 56 L 156 54 Z',
      const Color(0xFFFFC933),
    );

    _eyes(canvas, mood, const [99, 141], 104, 10);
    _brows(canvas, mood, const [101, 139], 88);
    drawOval(canvas, 86, 120, 9, 6, _blush);
    drawOval(canvas, 154, 120, 9, 6, _blush);
    _mouth(canvas, mood, 120, 122);
    drawCoin(canvas, 120, 174, 0.85);

    // Arms. A happy one waves.
    if (_cheers(mood)) {
      drawStroke(canvas, 'M 95 160 C 76 160 60 150 52 134', _skin, 13);
      drawOval(canvas, 50, 128, 9, 9, _skin);
    } else {
      drawOval(canvas, 98, 176, 9, 9, _skin);
    }
    if (_cheers(mood) || mood == Mood.happy) {
      drawStroke(canvas, 'M 145 160 C 164 160 180 150 188 134', _skin, 13);
      drawOval(canvas, 190, 128, 9, 9, _skin);
    } else {
      drawOval(canvas, 142, 176, 9, 9, _skin);
    }
    _tear(canvas, mood, 86, 112);
    if (mood == Mood.sleepy) drawSleep(canvas, 0);
  }
}
