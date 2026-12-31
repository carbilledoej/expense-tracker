import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'shapes.dart';
import 'theme.dart';

/// The drawing behind the character, in the colors of the season.
class SeasonScene extends StatelessWidget {
  const SeasonScene({
    super.key,
    this.sky = true,
    this.trim = true,
    this.land,
    this.ground = 0.5,
  });

  /// Something of the season in the top right corner, such as the sun.
  final bool sky;

  /// Something thin along the top, such as lights.
  final bool trim;

  /// Where a wide, pale land starts, from 0 (top) to 1 (bottom).
  final double? land;

  /// Where the ground starts, from 0 (top) to 1 (bottom).
  final double ground;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
        child: CustomPaint(
          size: Size.infinite,
          painter: _ScenePainter(
            colors: context.colors,
            dark: Theme.of(context).brightness == Brightness.dark,
            sky: sky,
            trim: trim,
            land: land,
            ground: ground,
          ),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({
    required this.colors,
    required this.dark,
    required this.sky,
    required this.trim,
    required this.land,
    required this.ground,
  });

  final AppColors colors;
  final bool dark;
  final bool sky;
  final bool trim;
  final double? land;
  final double ground;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.header);

    final land = this.land;
    if (land != null) {
      _wave(canvas, size, size.height * land, 360, 12, colors.key);
    }

    final top = size.height * ground;
    switch (colors.season) {
      case Season.tagInit:
        _wave(canvas, size, top, 100, 9, colors.ground);
        _wave(canvas, size, top + 18, 100, 9, colors.groundFront);
      case Season.tagUlan:
        _wave(canvas, size, top + 8, 160, 5, colors.ground);
      case Season.pasko || Season.amihan:
        _wave(canvas, size, top, 300, 18, colors.ground);
    }
    if (trim) {
      switch (colors.season) {
        case Season.tagInit:
          break; // a clear sky
        case Season.tagUlan:
          _drops(canvas, size);
        case Season.pasko:
          _lights(canvas, size);
        case Season.amihan:
          _wind(canvas, size);
      }
    }
    if (sky) {
      switch (colors.season) {
        case Season.tagInit:
          _sun(canvas, size);
        case Season.tagUlan:
          _cloud(canvas, size);
        case Season.pasko:
          _parol(canvas, size);
        case Season.amihan:
          _kite(canvas, size);
      }
    }
  }

  /// Fills everything below a line of waves, each [length] wide.
  void _wave(
    Canvas canvas,
    Size size,
    double y,
    double length,
    double height,
    Color color,
  ) {
    final path = Path()..moveTo(0, y);
    for (double x = 0; x < size.width; x += length) {
      path
        ..quadraticBezierTo(x + length / 4, y - height, x + length / 2, y)
        ..quadraticBezierTo(x + length * 3 / 4, y + height, x + length, y);
    }
    path
      ..lineTo(size.width + length, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _sun(Canvas canvas, Size size) {
    drawOval(canvas, size.width - 56, 38, 27, 27,
        dark ? const Color(0xFFE0B040) : const Color(0xFFFFF0B0));
  }

  Color get _drop => dark ? const Color(0xFF6FA6DE) : const Color(0xFF3F7FC1);

  void _drops(Canvas canvas, Size size) {
    for (final x in const [0.05, 0.3, 0.42, 0.58]) {
      canvas.save();
      canvas.translate(size.width * x, x == 0.42 ? 3 : 9);
      drawStroke(canvas, 'M 0 0 L -4 10', _drop, 4);
      canvas.restore();
    }
  }

  void _cloud(Canvas canvas, Size size) {
    final cloud = dark ? const Color(0xFF7F9CBC) : const Color(0xFFFFFFFF);

    canvas.save();
    canvas.translate(size.width - 60, 26);
    drawOval(canvas, -20, 6, 16, 14, cloud);
    drawOval(canvas, 0, -4, 20, 19, cloud);
    drawOval(canvas, 20, 6, 16, 14, cloud);
    drawOval(canvas, 0, 11, 30, 9, cloud);
    drawStroke(canvas, 'M -16 28 L -20 38 M 2 28 L -2 38 M 20 28 L 16 38',
        _drop, 4);
    canvas.restore();
  }

  void _lights(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(0, 2)
        ..quadraticBezierTo(w * 0.25, 22, w * 0.5, 6)
        ..quadraticBezierTo(w * 0.75, -8, w, 4),
      Paint()
        ..color = dark ? const Color(0xFFD98A80) : const Color(0xFF7A1220)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    const lights = [
      (0.08, 9.0, Color(0xFFFFD43B)),
      (0.24, 14.0, Color(0xFF2F9E63)),
      (0.40, 11.0, Color(0xFFFFFFFF)),
      (0.56, 5.0, Color(0xFFFFD43B)),
    ];
    for (final (x, y, color) in lights) {
      drawOval(canvas, w * x, y, 5, 5, color);
    }
  }

  /// A star lantern with two tails.
  void _parol(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width - 56, 38);
    drawStroke(canvas, 'M -15 22 L -20 36 M 15 22 L 20 36',
        const Color(0xFF2F9E63), 4);
    const star = 'M 0 -28 L 8 -9 L 28 -8 L 12 5 L 18 25 L 0 14 '
        'L -18 25 L -12 5 L -28 -8 L -8 -9 Z';
    fillShape(canvas, star, const Color(0xFFFFD43B));
    drawStroke(canvas, star, const Color(0xFFC8242F), 4);
    drawOval(canvas, 0, 0, 6, 6, const Color(0xFF2F9E63));
    canvas.restore();
  }

  void _wind(Canvas canvas, Size size) {
    final wind = dark ? const Color(0xFF5E9C80) : const Color(0xFFFFFFFF);

    canvas.save();
    canvas.translate(size.width * 0.42, -4);
    drawStroke(
      canvas,
      'M 0 18 L 62 18 Q 76 18 74 9 Q 70 5 64 8 M 22 28 L 86 28',
      wind,
      4,
    );
    canvas.restore();
  }

  void _kite(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width - 56, 34);
    drawStroke(canvas, 'M 0 28 Q -14 44 4 58',
        dark ? const Color(0xFFFFFFFF) : const Color(0xFF23263B), 2);
    fillShape(canvas, 'M 0 -28 L 22 -4 L 0 28 L -22 -4 Z',
        const Color(0xFFF2502E));
    drawStroke(canvas, 'M -22 -4 L 22 -4 M 0 -28 L 0 28',
        const Color(0xFFFFFFFF), 3);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.colors != colors ||
      old.dark != dark ||
      old.sky != sky ||
      old.trim != trim ||
      old.land != land ||
      old.ground != ground;
}
