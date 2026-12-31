import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'season_scene.dart';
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

/// A colored area that continues the app bar. [child] hangs over its edge.
class HeaderArea extends StatelessWidget {
  const HeaderArea({
    super.key,
    required this.child,
    this.top,
    this.sky = false,
  });

  /// Shown on the color, above [child].
  final Widget? top;
  final Widget child;

  /// Also draws the season in the corner, when there is room for it.
  final bool sky;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 70,
          child: SeasonScene(
            sky: sky,
            trim: sky,
            ground: sky ? 0.5 : 0.7,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (top != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 20, 0),
                child: top,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: child,
            ),
          ],
        ),
      ],
    );
  }
}

/// One key of the number pad. Its color and shape follow the season.
class PadKey extends StatelessWidget {
  const PadKey({super.key, required this.child, this.onTap, this.onLongPress});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static Widget label(String text) => Text(
        text,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.keyEdge,
        borderRadius: colors.keyRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: colors.key,
          borderRadius: colors.keyRadius,
          child: InkWell(
            borderRadius: colors.keyRadius,
            onTap: onTap,
            onLongPress: onLongPress,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

/// The bar when over budget. The whole bar is the spending: yellow up to the
/// budget, a white mark, then the overspent part in red.
class _OverspentBar extends StatelessWidget {
  const _OverspentBar({required this.budgetShare});

  /// The budget as a part of the spending, between 0 and 1.
  final double budgetShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 16,
        child: LayoutBuilder(
          builder: (context, box) {
            // Wide enough to notice even when only a little over.
            final red = (box.maxWidth * (1 - budgetShare))
                .clamp(24.0, box.maxWidth * 0.9);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: ColoredBox(color: colors.bar)),
                const SizedBox(width: 4, child: ColoredBox(color: Colors.white)),
                SizedBox(
                  key: const Key('overspent'),
                  width: red,
                  child: ColoredBox(color: colors.overBudget),
                ),
              ],
            );
          },
        ),
      ),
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
              if (total > limit)
                _OverspentBar(budgetShare: limit / total)
              else
                FillBar(
                  total / limit,
                  minHeight: 16,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: colors.track,
                  color: colors.bar,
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
