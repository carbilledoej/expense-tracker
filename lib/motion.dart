import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'shapes.dart';

/// How long a screen change takes.
const screenChange = Duration(milliseconds: 250);

/// How long numbers count and bars fill.
const _fillTime = Duration(milliseconds: 700);

/// True when animations are turned off in the phone's settings.
bool reducedMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// A number that counts from 0, and later from its old value to the new one.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, required this.format, this.style});

  final double value;
  final String Function(double) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: reducedMotion(context) ? Duration.zero : _fillTime,
      curve: Curves.easeOutCubic,
      builder: (_, shown, _) => Text(
        format(shown),
        style: style,
        // A screen reader reads the real number, not the counting.
        semanticsLabel: format(value),
      ),
    );
  }
}

/// A progress bar that fills up to [value], from 0 to 1.
class FillBar extends StatelessWidget {
  const FillBar(
    this.value, {
    super.key,
    this.minHeight,
    this.borderRadius,
    this.backgroundColor,
    this.color,
  });

  final double value;
  final double? minHeight;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: reducedMotion(context) ? Duration.zero : _fillTime,
      curve: Curves.easeOutCubic,
      builder: (_, shown, _) => LinearProgressIndicator(
        value: shown,
        minHeight: minHeight,
        borderRadius: borderRadius,
        backgroundColor: backgroundColor,
        color: color,
      ),
    );
  }
}

/// A bar that stands on the bottom and grows up to [value], from 0 to 1.
class RisingBar extends StatelessWidget {
  const RisingBar(
    this.value, {
    super.key,
    required this.width,
    required this.color,
  });

  final double value;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: reducedMotion(context) ? Duration.zero : _fillTime,
      curve: Curves.easeOutCubic,
      builder: (_, shown, child) => Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(heightFactor: shown, child: child),
      ),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
    );
  }
}

/// Fades from one screen to the next. Each screen needs its own key.
class ScreenFade extends StatelessWidget {
  const ScreenFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return SizedBox.expand(child: child);

    return AnimatedSwitcher(
      duration: screenChange,
      // The old screen stays solid underneath while the new one fades in.
      // The new one is on top, so it can be tapped right away.
      switchOutCurve: const Threshold(0),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, ?current],
      ),
      child: child,
    );
  }
}

/// Confetti that falls, with a fountain of coins, once each time [play] becomes true.
/// Taps go through it.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.play});

  final bool play;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play) _drop();
  }

  @override
  void didUpdateWidget(Confetti old) {
    super.didUpdateWidget(old);
    if (widget.play && !old.play) _drop();
  }

  void _drop() {
    if (!reducedMotion(context)) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_controller),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _colors = [
    Color(0xFFF2502E),
    Color(0xFFFFC933),
    Color(0xFF8A63E8),
    Color(0xFF2B8F62),
    Color(0xFFD6317F),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;

    _fountain(canvas, size, t);

    // The same seed gives every piece the same path in each frame.
    final random = Random(7);
    final fade = ((1 - t) / 0.3).clamp(0.0, 1.0);

    for (var i = 0; i < 60; i++) {
      final x = random.nextDouble();
      final delay = random.nextDouble() * 0.35;
      final distance = 0.5 + random.nextDouble() * 0.5;
      final phase = random.nextDouble() * 2 * pi;

      final fall = (t - delay) / (1 - delay);
      if (fall <= 0) continue;

      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: fade);

      canvas.save();
      canvas.translate(
        x * size.width + sin(phase + fall * 5) * 14,
        -20 + fall * distance * size.height,
      );
      canvas.rotate(phase + fall * 6);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -7, 8, 14),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  /// Coins that shoot up from the middle and fall off the bottom.
  void _fountain(Canvas canvas, Size size, double t) {
    const coins = 12;
    for (var i = 0; i < coins; i++) {
      final time = t * 1.3 - (i % 4) * 0.08;
      if (time <= 0) continue;
      final side = (i / (coins - 1) - 0.5) * 1.1;
      final up = 1.5 + (i % 3) * 0.2;
      final y = size.height * (0.6 - up * time + 2.2 * time * time);
      if (y > size.height + 20) continue;
      drawCoin(canvas, size.width * (0.5 + side * time), y, 0.65);
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
