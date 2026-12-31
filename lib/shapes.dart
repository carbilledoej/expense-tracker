import 'dart:math';

import 'package:material_ui/material_ui.dart';

// Shared by every drawn character.

/// An oval from its center and radii, turned by [degrees].
void drawOval(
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

void fillShape(Canvas canvas, String shape, Color color) {
  canvas.drawPath(shapePath(shape), Paint()..color = color);
}

void drawStroke(Canvas canvas, String shape, Color color, double width) {
  canvas.drawPath(
    shapePath(shape),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

/// The peso coin every character holds. At [scale] 1 its radius is 23.
void drawCoin(Canvas canvas, double x, double y, [double scale = 1]) {
  canvas.save();
  canvas.translate(x, y);
  canvas.scale(scale);
  drawOval(canvas, 0, 0, 23, 23, const Color(0xFFD99400));
  drawOval(canvas, 0, 0, 19, 19, const Color(0xFFFFD43B));
  // The peso sign.
  drawStroke(
    canvas,
    'M -5 11 L -5 -11 L 1 -11 C 9 -11 9 1 1 1 L -5 1 '
    'M -11 -7 L 12 -7 M -11 -3 L 12 -3',
    const Color(0xFF9A6500),
    3,
  );
  canvas.restore();
}

/// The "zz" of a sleepy character, moved [down] from the top right corner.
void drawSleep(Canvas canvas, double down) {
  const zzz = 'M 200 22 L 216 22 L 200 40 L 216 40 '
      'M 222 0 L 233 0 L 222 13 L 233 13';
  canvas.save();
  canvas.translate(0, down);
  // The white edge keeps it readable in dark mode.
  drawStroke(canvas, zzz, const Color(0xFFFFFFFF), 9);
  drawStroke(canvas, zzz, const Color(0xFF4B4E9E), 5);
  canvas.restore();
}

/// Reads a shape written like an SVG path, with a space between all parts.
/// Knows M (move), L (line), Q and C (curves) and Z (close).
Path shapePath(String shape) {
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
