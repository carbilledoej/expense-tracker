import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'alkansya.dart';
import 'coins.dart';
import 'mascot.dart';
import 'motion.dart';
import 'theme.dart';

/// The message after an expense is saved: a coin flies from the amount to
/// the friend, who jumps when it arrives.
class ExpenseSaved extends StatefulWidget {
  const ExpenseSaved(this.amount, {super.key});

  /// Such as ₱185.00
  final String amount;

  @override
  State<ExpenseSaved> createState() => _ExpenseSavedState();
}

class _ExpenseSavedState extends State<ExpenseSaved>
    with SingleTickerProviderStateMixin {
  // The coin waits until the message has come up, and flies until here.
  static const _flight = Interval(0.25, 1, curve: Curves.easeInOut);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value > 0) return;
    if (reducedMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _coin(double t) {
    // From the amount up in a curve, then down to the friend.
    return Align(
      alignment: Alignment(-0.6 + 1.44 * t, 0.2 - 1.2 * sin(pi * t)),
      child: Transform.scale(
        scale: 1 - 0.4 * t,
        child: const CoinSlot(filled: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onHeader;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _flight.transform(_controller.value);
        return Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.amount,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ),
                      Text(
                        '${moodMessage(Mood.jump)} Expense saved.',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Mascot(t < 1 ? Mood.happy : Mood.jump, size: 88),
              ],
            ),
            if (t > 0 && t < 1) Positioned.fill(child: _coin(t)),
          ],
        );
      },
    );
  }
}

/// The alkansya. A coin drops in, and it wiggles, each time [drops] grows.
class SavingAlkansya extends StatefulWidget {
  const SavingAlkansya({super.key, required this.size, this.drops = 0});

  final double size;
  final int drops;

  @override
  State<SavingAlkansya> createState() => _SavingAlkansyaState();
}

class _SavingAlkansyaState extends State<SavingAlkansya>
    with SingleTickerProviderStateMixin {
  /// The part of the time in which the coin falls.
  static const _fall = 0.45;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
  }

  @override
  void didUpdateWidget(SavingAlkansya old) {
    super.didUpdateWidget(old);
    if (widget.drops > old.drops && !reducedMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final coin = size * 0.28;

    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) {
        final t = _controller.value;
        final fall = Curves.easeIn.transform((t / _fall).clamp(0.0, 1.0));
        final after = ((t - _fall) / (1 - _fall)).clamp(0.0, 1.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.rotate(
              angle: sin(after * 4 * pi) * 0.1 * (1 - after),
              alignment: Alignment.bottomCenter,
              child: child,
            ),
            if (t > 0 && t < _fall)
              // Lands on the coin that is drawn in the slot.
              Positioned(
                left: size * 0.236 - coin / 2,
                top: size * 0.225 - coin / 2 - (1 - fall) * size * 0.7,
                child: CoinSlot(filled: true, size: coin),
              ),
          ],
        );
      },
      child: Mascot(Mood.happy, size: size, character: const Alkansya()),
    );
  }
}
