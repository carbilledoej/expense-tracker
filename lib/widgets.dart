import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';

class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 44});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = categoryStyle(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: style.color,
        borderRadius: BorderRadius.circular(size * 0.36),
      ),
      child: Icon(style.icon, color: Colors.white, size: size * 0.55),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// A scrolling screen with room for the + button. Everything stays built, so
/// scrolling back up does not repeat the animations.
class ScrollPage extends StatelessWidget {
  const ScrollPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Two screens exist together while one fades into the other.
      primary: false,
      padding: const EdgeInsets.only(bottom: 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// A colored area that continues the app bar, with [child] overlapping it.
class HeaderArea extends StatelessWidget {
  const HeaderArea({
    super.key,
    required this.color,
    required this.child,
    this.top,
  });

  final Color color;

  /// Shown on the color, above [child].
  final Widget? top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final area = Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 100,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(36),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: child,
        ),
      ],
    );
    if (top == null) return area;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: color,
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
          child: top,
        ),
        area,
      ],
    );
  }
}

/// The big card with the month's total and the budget bar.
class SpendingCard extends StatelessWidget {
  const SpendingCard({
    super.key,
    required this.label,
    required this.total,
    required this.budget,
    required this.detail,
    required this.formatPeso,
    this.hint,
    this.onTap,
  });

  /// Opens the budget.
  final VoidCallback? onTap;

  final String label;
  final double total;
  final double? budget;
  final String detail;

  /// A quieter line under [detail].
  final String? hint;
  final String Function(double) formatPeso;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final limit = budget;

    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: colors.onMain,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: CountUp(
                total,
                format: formatPeso,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (limit != null) ...[
              const SizedBox(height: 8),
              FillBar(
                (total / limit).clamp(0.0, 1.0),
                minHeight: 16,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: colors.track,
                color: total > limit ? colors.warning : colors.bar,
              ),
            ],
            const SizedBox(height: 8),
            Text(detail),
            if (hint != null) ...[
              const SizedBox(height: 2),
              Text(
                hint!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: colors.onMain.withValues(alpha: 0.8),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final radius = BorderRadius.circular(28);
    return Material(
      color: colors.main,
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: content),
    );
  }
}
