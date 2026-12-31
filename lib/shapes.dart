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
