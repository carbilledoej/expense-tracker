import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'mascot.dart';
import 'shapes.dart';

const _pink = Color(0xFFFF7F96);
const _darkPink = Color(0xFFD94A6A);
const _ink = Color(0xFF23263B);
const _straw = Color(0xFF8A5524);

/// The piggy bank from the app icon. It looks the same in every mood.
/// The numbers match design/app_icon.svg.
class Alkansya extends Character {
  const Alkansya();

  @override
  String get name => 'Alkansya';

  @override
  void paint(Canvas canvas, Mood mood) {
    canvas.save();
    // Fits the drawing from the icon in the 240 x 240 area.
    canvas.scale(240 / 356);
    canvas.translate(-80, -92);

    // Tail, legs and body.
    drawStroke(canvas, 'M 118 310 Q 84 306 92 272 Q 98 254 112 266',
        _darkPink, 13);
    _box(canvas, const Rect.fromLTWH(168, 360, 46, 62), 18, _darkPink);
    _box(canvas, const Rect.fromLTWH(286, 360, 46, 62), 18, _darkPink);
    drawOval(canvas, 246, 304, 136, 100, _pink);

    // Snout, eye and smile.
    _box(canvas, const Rect.fromLTWH(358, 282, 58, 72), 24,
        const Color(0xFFFFA9B8));
    drawOval(canvas, 379, 318, 6, 6, _ink);
    drawOval(canvas, 398, 318, 6, 6, _ink);
    drawOval(canvas, 332, 284, 12, 12, _ink);
    drawStroke(canvas, 'M 322 344 Q 338 360 354 346', _ink, 8);

    _salakot(canvas);
    _coin(canvas);

    canvas.restore();
  }

  void _salakot(Canvas canvas) {
    canvas.save();
    canvas.translate(320, 232);
    canvas.rotate(14 * pi / 180);
    canvas.translate(-320, -232);
    fillShape(
      canvas,
      'M 218 246 Q 262 168 320 146 Q 378 168 422 246 Q 320 274 218 246 Z',
      const Color(0xFFB9793A),
    );
    drawStroke(
      canvas,
      'M 320 146 L 276 256 M 320 146 L 364 256 M 320 146 L 320 260 '
      'M 246 206 Q 320 226 394 206',
      _straw,
      7,
    );
    drawStroke(canvas, 'M 218 246 Q 320 274 422 246', _straw, 11);
    drawOval(canvas, 320, 146, 11, 11, const Color(0xFFF2502E));
    canvas.restore();
  }

  /// The slot, with a peso coin halfway in.
  void _coin(Canvas canvas) {
    drawStroke(canvas, 'M 136 224 L 210 203', _ink, 15);
    canvas.save();
    canvas.clipPath(shapePath('M 0 0 L 512 0 L 512 118 L 0 263 Z'));
    canvas.translate(164, 172);
    canvas.scale(5 / 6);
    drawOval(canvas, 0, 0, 60, 60, const Color(0xFFD99400));
    drawOval(canvas, 0, 0, 49, 49, const Color(0xFFFFD43B));
    drawStroke(
      canvas,
      'M -12 32 L -12 -30 L 6 -30 C 29 -30 29 5 6 5 L -12 5 '
      'M -28 -19 L 32 -19 M -28 -6 L 32 -6',
      const Color(0xFF9A6500),
      9,
    );
    canvas.restore();
  }

  void _box(Canvas canvas, Rect rect, double radius, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );
  }
}
