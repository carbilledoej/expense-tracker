import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// Every color a theme can change. A season needs a light and a dark one.
/// What a season does not set is the same in all of them.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.season,
    required this.card,
    required this.header,
    required this.ground,
    required this.groundFront,
    required this.main,
    required this.track,
    required this.key,
    required this.keyEdge,
    required this.keyRadius,
    this.background = const Color(0xFFFFFFFF),
    this.onHeader = const Color(0xFF23263B),
    this.spent = const Color(0xFF008F78),
    this.streak = const Color(0xFFFFDCD3),
    this.onMain = const Color(0xFFFFFFFF),
    this.bar = const Color(0xFFFFC933),
    this.planned = const Color(0xFF8A63E8),
    this.overBudget = const Color(0xFFF2502E),
    this.accent = const Color(0xFFF2502E),
    this.onAccent = const Color(0xFFFFFFFF),
    this.save = const Color(0xFFFFC933),
    this.onSave = const Color(0xFF23263B),
  });

  const AppColors.dark({
    required this.season,
    required this.header,
    required this.ground,
    required this.groundFront,
    required this.main,
    required this.track,
    required this.key,
    required this.keyEdge,
    required this.keyRadius,
    this.card = const Color(0xFF242633),
    this.background = const Color(0xFF15161F),
    this.onHeader = const Color(0xFFFFFFFF),
    this.spent = const Color(0xFF1FA593),
    this.streak = const Color(0xFF4D251C),
    this.onMain = const Color(0xFFFFFFFF),
    this.bar = const Color(0xFFFFC933),
    this.planned = const Color(0xFF8A63E8),
    this.overBudget = const Color(0xFFF2502E),
    this.accent = const Color(0xFFF2502E),
    this.onAccent = const Color(0xFFFFFFFF),
    this.save = const Color(0xFFFFC933),
    this.onSave = const Color(0xFF23263B),
  });

  factory AppColors.of(Season season, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (season) {
      Season.tagInit => dark ? _tagInitDark : _tagInit,
      Season.tagUlan => dark ? _tagUlanDark : _tagUlan,
      Season.pasko => dark ? _paskoDark : _pasko,
      Season.amihan => dark ? _amihanDark : _amihan,
    };
  }

  final Season season;
  final Color background;
  final Color card;

  // The colored area at the top of each screen, and its scene.
  final Color header;
  final Color onHeader;
  final Color ground;
  final Color groundFront;

  // The spending card and its progress bar.
  final Color main;
  final Color onMain;
  final Color track;
  final Color bar;

  // The bars of the budget graph. Checked for color blindness on [card].
  final Color planned;
  final Color spent;
  final Color overBudget;

  // The + button and the Save button.
  final Color accent;
  final Color onAccent;
  final Color save;
  final Color onSave;

  final Color streak;

  // Number pad. The edge is the darker line under a key.
  final Color key;
  final Color keyEdge;
  final BorderRadius keyRadius;

  static const _tagInit = AppColors(
    season: Season.tagInit,
    card: Color(0xFFFFF8E1),
    header: Color(0xFFFFC933),
    ground: Color(0xFF58C4DD),
    groundFront: Color(0xFF2FA5C4),
    main: Color(0xFF00796B),
    track: Color(0xFF005A50),
    key: Color(0xFFFFF1C7),
    keyEdge: Color(0xFFF0CE66),
    keyRadius: BorderRadius.all(Radius.circular(22)),
  );

  static const _tagInitDark = AppColors.dark(
    season: Season.tagInit,
    header: Color(0xFF4A3A00),
    ground: Color(0xFF14506B),
    groundFront: Color(0xFF0E3F57),
    main: Color(0xFF00796B),
    track: Color(0xFF004D44),
    key: Color(0xFF3A3420),
    keyEdge: Color(0xFF221E12),
    keyRadius: BorderRadius.all(Radius.circular(22)),
  );

  static const _tagUlan = AppColors(
    season: Season.tagUlan,
    card: Color(0xFFEEF5FD),
    header: Color(0xFF9CC8F5),
    ground: Color(0xFF6FA6DE),
    groundFront: Color(0xFF6FA6DE),
    main: Color(0xFF1F5C99),
    track: Color(0xFF133F6B),
    key: Color(0xFFE3EFFC),
    keyEdge: Color(0xFFB5D2F0),
    keyRadius: BorderRadius.only(
      topLeft: Radius.circular(22),
      topRight: Radius.circular(22),
      bottomRight: Radius.circular(22),
      bottomLeft: Radius.circular(8),
    ),
  );

  static const _tagUlanDark = AppColors.dark(
    season: Season.tagUlan,
    header: Color(0xFF173A5E),
    ground: Color(0xFF214E7C),
    groundFront: Color(0xFF214E7C),
    main: Color(0xFF1F5C99),
    track: Color(0xFF133F6B),
    key: Color(0xFF22344A),
    keyEdge: Color(0xFF121E2C),
    keyRadius: BorderRadius.only(
      topLeft: Radius.circular(22),
      topRight: Radius.circular(22),
      bottomRight: Radius.circular(22),
      bottomLeft: Radius.circular(8),
    ),
  );

  static const _pasko = AppColors(
    season: Season.pasko,
    card: Color(0xFFFFF3F0),
    header: Color(0xFFFF9E8F),
    ground: Color(0xFFF4806F),
    groundFront: Color(0xFFF4806F),
    main: Color(0xFF7A1220),
    track: Color(0xFF4F0A14),
    key: Color(0xFFFFE6E0),
    keyEdge: Color(0xFFF5BDB2),
    keyRadius: BorderRadius.all(Radius.circular(14)),
  );

  static const _paskoDark = AppColors.dark(
    season: Season.pasko,
    header: Color(0xFF5E1F22),
    ground: Color(0xFF78292B),
    groundFront: Color(0xFF78292B),
    main: Color(0xFF7A1220),
    track: Color(0xFF4F0A14),
    key: Color(0xFF42282A),
    keyEdge: Color(0xFF251517),
    keyRadius: BorderRadius.all(Radius.circular(14)),
  );

  static const _amihan = AppColors(
    season: Season.amihan,
    card: Color(0xFFF0FAF5),
    header: Color(0xFFA5E5C8),
    ground: Color(0xFF6CC79C),
    groundFront: Color(0xFF6CC79C),
    main: Color(0xFF1E6B52),
    track: Color(0xFF124635),
    key: Color(0xFFE0F6EB),
    keyEdge: Color(0xFFB0DFC9),
    keyRadius: BorderRadius.only(
      topLeft: Radius.circular(8),
      topRight: Radius.circular(22),
      bottomRight: Radius.circular(8),
      bottomLeft: Radius.circular(22),
    ),
  );

  static const _amihanDark = AppColors.dark(
    season: Season.amihan,
    header: Color(0xFF1B4A38),
    ground: Color(0xFF266349),
    groundFront: Color(0xFF266349),
    main: Color(0xFF1E6B52),
    track: Color(0xFF124635),
    key: Color(0xFF22392F),
    keyEdge: Color(0xFF111F19),
    keyRadius: BorderRadius.only(
      topLeft: Radius.circular(8),
      topRight: Radius.circular(22),
      bottomRight: Radius.circular(8),
      bottomLeft: Radius.circular(22),
    ),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ??
      AppColors.of(Season.tagInit, Theme.of(this).brightness);
}

ThemeData buildTheme(Season season, Brightness brightness) {
  final colors = AppColors.of(season, brightness);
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
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.key,
      indicatorColor: colors.header,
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
