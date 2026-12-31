import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'shapes.dart';

const _gold = Color(0xFFFFD43B);
const _edge = Color(0xFFD99400);

/// The most coins [CoinPiles] can show.
const maxCoins = 9;

/// How many coins stand for [left] of [budget]. Any money left is at least
/// one coin.
int coinsFor(double left, double budget) => left <= 0 || budget <= 0
    ? 0
    : (left / budget * maxCoins).ceil().clamp(1, maxCoins);

/// Up to [maxCoins] coins that drop one by one onto two piles. The right
/// one fills first.
class CoinPiles extends StatefulWidget {
  const CoinPiles(this.count, {super.key});

  final int count;

  @override
  State<CoinPiles> createState() => _CoinPilesState();
}

class _CoinPilesState extends State<CoinPiles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value == 0) _play();
  }

  @override
  void didUpdateWidget(CoinPiles old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) _play();
  }

  void _play() {
    if (reducedMotion(context)) {
      _controller.value = 1;
      return;
    }
    _controller.duration = Duration(milliseconds: _Piles.time(widget.count));
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size(126, 80),
        painter: _Piles(widget.count, _controller),
      ),
    );
  }
}

class _Piles extends CustomPainter {
  const _Piles(this.count, this.progress) : super(repaint: progress);

  final int count;
  final Animation<double> progress;

  // In milliseconds. The first coin waits for the screen to open.
  static const _wait = 300;
  static const _drop = 300;
  static const _next = 130;

  static int time(int count) => _wait + _drop + _next * max(count - 1, 0);

  @override
  void paint(Canvas canvas, Size size) {
    final now = progress.value * time(count);
    for (var i = 0; i < count; i++) {
      final t = ((now - _wait - i * _next) / _drop).clamp(0.0, 1.0);
      if (t == 0) continue;
      final right = i < 6;
      final row = right ? i : i - 6;
      final above = (1 - Curves.easeIn.transform(t)) * 110;
      _coin(
        canvas,
        Offset(right ? 67.5 : 1.5, size.height - 17.5 - row * 12 - above),
      );
    }
  }

  void _coin(Canvas canvas, Offset corner) {
    final coin = RRect.fromRectAndRadius(
      corner & const Size(57, 15),
      const Radius.circular(7.5),
    );
    canvas.drawRRect(coin, Paint()..color = _gold);
    canvas.drawRRect(
      coin,
      Paint()
        ..color = _edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_Piles old) =>
      old.count != count || old.progress != progress;
}

/// A place for one coin, empty until it is earned.
class CoinSlot extends StatelessWidget {
  const CoinSlot({super.key, required this.filled, this.size = 30});

  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outline;
    return CustomPaint(
      size: Size.square(size),
      painter: _Slot(filled, line),
    );
  }
}

class _Slot extends CustomPainter {
  const _Slot(this.filled, this.line);

  final bool filled;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    if (filled) {
      drawCoin(canvas, middle, middle, middle / 23);
    } else {
      canvas.drawCircle(
        Offset(middle, middle),
        middle - 1,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Slot old) => old.filled != filled || old.line != line;
}
