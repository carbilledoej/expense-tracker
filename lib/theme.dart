import 'package:material_ui/material_ui.dart';

/// Every color a theme can change. To add a theme, add another light and
/// dark pair like the two below.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.card,
    required this.home,
    required this.expenses,
    required this.goals,
    required this.form,
    required this.onHeader,
    required this.main,
    required this.onMain,
    required this.track,
    required this.bar,
    required this.warning,
    required this.planned,
    required this.spent,
    required this.overBudget,
    required this.accent,
    required this.onAccent,
    required this.save,
    required this.onSave,
    required this.today,
    required this.streak,
    required this.key,
  });

  final Color background;
  final Color card;

  // The colored area at the top of each screen.
  final Color home;
  final Color expenses;
  final Color goals;
  final Color form;
  final Color onHeader;

  // The spending card and its progress bar.
  final Color main;
  final Color onMain;
  final Color track;
  final Color bar;
  final Color warning;

  // The bars of the budget graph. Checked for color blindness on [card].
  final Color planned;
  final Color spent;
  final Color overBudget;

  // The + button and the Save button.
  final Color accent;
  final Color onAccent;
  final Color save;
  final Color onSave;

  final Color today;
  final Color streak;
  final Color key; // number pad

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    card: Color(0xFFF3F4FA),
    home: Color(0xFFFFC933),
    expenses: Color(0xFFBBA6FF),
    goals: Color(0xFF7BD0FF),
    form: Color(0xFFFF8A6B),
    onHeader: Color(0xFF23263B),
    main: Color(0xFF00796B),
    onMain: Color(0xFFFFFFFF),
    track: Color(0xFF005A50),
    bar: Color(0xFFFFC933),
    warning: Color(0xFFFF8A6B),
    planned: Color(0xFF8A63E8),
    spent: Color(0xFF008F78),
    overBudget: Color(0xFFF2502E),
    accent: Color(0xFFF2502E),
    onAccent: Color(0xFFFFFFFF),
    save: Color(0xFFFFC933),
    onSave: Color(0xFF23263B),
    today: Color(0xFFD9F0FF),
    streak: Color(0xFFFFDCD3),
    key: Color(0xFFF3F4FA),
  );

  static const dark = AppColors(
    background: Color(0xFF15161F),
    card: Color(0xFF242633),
    home: Color(0xFF4A3A00),
    expenses: Color(0xFF3A2F66),
    goals: Color(0xFF123F5C),
    form: Color(0xFF6B2A1A),
    onHeader: Color(0xFFFFFFFF),
    main: Color(0xFF00796B),
    onMain: Color(0xFFFFFFFF),
    track: Color(0xFF004D44),
    bar: Color(0xFFFFC933),
    warning: Color(0xFFFF8A6B),
    planned: Color(0xFF8A63E8),
    spent: Color(0xFF1FA593),
    overBudget: Color(0xFFF2502E),
    accent: Color(0xFFF2502E),
    onAccent: Color(0xFFFFFFFF),
    save: Color(0xFFFFC933),
    onSave: Color(0xFF23263B),
    today: Color(0xFF17384D),
    streak: Color(0xFF4D251C),
    key: Color(0xFF2B2E3D),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

ThemeData buildTheme(AppColors colors, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: colors.main,
    brightness: brightness,
  ).copyWith(surface: colors.background);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
    // Falls back to the phone's font until the font file is added.
    fontFamily: 'Nunito',
    extensions: [colors],
    cardTheme: CardThemeData(
      color: colors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearMinHeight: 12,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

/// The icon and color of each category, used on every screen.
({IconData icon, Color color}) categoryStyle(String category) {
  return switch (category) {
    'Food' => (icon: Icons.restaurant, color: const Color(0xFFF2502E)),
    'Transportation' => (
        icon: Icons.directions_car,
        color: const Color(0xFF1E88E5),
      ),
    'Shopping' => (icon: Icons.shopping_bag, color: const Color(0xFF7E57C2)),
    'Bills' => (icon: Icons.bolt, color: const Color(0xFFD98200)),
    'Entertainment' => (icon: Icons.movie, color: const Color(0xFFD6317F)),
    _ => (icon: Icons.category, color: const Color(0xFF2B8F62)),
  };
}
