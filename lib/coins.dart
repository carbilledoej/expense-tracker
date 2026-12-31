import 'dart:math';

import 'package:material_ui/material_ui.dart';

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

/// Up to [maxCoins] coins lying on two piles. The right one fills first.
class CoinPiles extends StatelessWidget {
  const CoinPiles(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(126, 80), painter: _Piles(count));
  }
}

class _Piles extends CustomPainter {
  const _Piles(this.count);

  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final right = min(count, 6);
    _pile(canvas, size, 66, right);
    _pile(canvas, size, 0, count - right);
  }

  void _pile(Canvas canvas, Size size, double x, int coins) {
    for (var i = 0; i < coins; i++) {
      final coin = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 1.5, size.height - 17.5 - i * 12, 57, 15),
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
  }

  @override
  bool shouldRepaint(_Piles old) => old.count != count;
}

/// A place for one coin, empty until it is earned.
class CoinSlot extends StatelessWidget {
  const CoinSlot({super.key, required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outline;
    return CustomPaint(
      size: const Size.square(30),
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
