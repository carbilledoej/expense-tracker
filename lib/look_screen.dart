import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'mascot.dart';
import 'season_scene.dart';
import 'theme.dart';
import 'widgets.dart';

/// Chooses the season theme. A tap changes the whole app right away.
class LookScreen extends StatelessWidget {
  const LookScreen({super.key, this.save = saveLook});

  // Replaced in tests.
  final Future<void> Function(Look) save;

  Future<void> _change(BuildContext context, Season? season) async {
    final messenger = ScaffoldMessenger.of(context);
    final value = Look(season: season);
    look.value = value;
    try {
      await save(value);
    } catch (error) {
      debugPrint('Look saving error: $error');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to save the theme.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Season theme'),
        backgroundColor: colors.header,
        foregroundColor: colors.onHeader,
        scrolledUnderElevation: 0,
      ),
      body: ValueListenableBuilder(
        valueListenable: look,
        builder: (context, value, _) {
          final today = seasonOf(DateTime.now());
          final season = value.seasonOn(DateTime.now());
          final auto = value.season == null;

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Stack(
                children: [
                  const Positioned.fill(child: SeasonScene(ground: 0.75)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
                    child: MascotSpeech(
                      mood: Mood.happy,
                      message: '${season.label} looks good!',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                value: auto,
                onChanged: (on) => _change(context, on ? null : season),
                title: const Text(
                  'Follow the season',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  auto
                      ? 'Changes by itself. It is ${today.label} now.'
                      : '${season.label} stays until you change it.',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < Season.values.length; i += 2)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          spacing: 10,
                          children: [
                            for (final s in Season.values.skip(i).take(2))
                              Expanded(
                                child: _SeasonTile(
                                  s,
                                  selected: s == season,
                                  onTap: () => _change(context, s),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SectionTitle('Your number pad'),
                    // Only shows how the keys look.
                    ExcludeSemantics(
                      child: Row(
                        spacing: 6,
                        children: [
                          for (final key in const ['1', '2', '3'])
                            Expanded(
                              child: SizedBox(
                                height: 52,
                                child: PadKey(child: PadKey.label(key)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SeasonTile extends StatelessWidget {
  const _SeasonTile(this.season, {required this.selected, required this.onTap});

  final Season season;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The tile shows its own season, not the current one.
    final colors = AppColors.of(season, Theme.of(context).brightness);
    final radius = BorderRadius.circular(18);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: colors.key,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? BorderSide(
                  color: Theme.of(context).colorScheme.onSurface,
                  width: 3,
                )
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 36,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 2,
                          child: ColoredBox(color: colors.header),
                        ),
                        Expanded(child: ColoredBox(color: colors.main)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        season.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(season.months, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
