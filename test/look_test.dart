import 'package:expense_tracker/look.dart';
import 'package:expense_tracker/look_screen.dart';
import 'package:expense_tracker/mascot.dart';
import 'package:expense_tracker/season_scene.dart';
import 'package:expense_tracker/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() => look.value = const Look());

  test('Every month has its season', () {
    Season month(int m) => seasonOf(DateTime(2027, m));

    expect([for (var m = 1; m <= 12; m++) month(m)], [
      Season.amihan, Season.amihan, //
      Season.tagInit, Season.tagInit, Season.tagInit, //
      Season.tagUlan, Season.tagUlan, Season.tagUlan, //
      Season.pasko, Season.pasko, Season.pasko, Season.pasko,
    ]);
  });

  test('A chosen season wins over the date', () {
    final june = DateTime(2027, 6);
    expect(const Look().seasonOn(june), Season.tagUlan);
    expect(const Look(season: Season.pasko).seasonOn(june), Season.pasko);
  });

  test('A saved look is read back, and an unknown one follows the date', () {
    for (final season in [null, ...Season.values]) {
      expect(Look.fromMap(Look(season: season).toMap()).season, season);
    }
    expect(Look.fromMap({'season': 'snow'}).season, isNull);
    expect(Look.fromMap({}).season, isNull);

    for (final friend in Friend.values) {
      expect(Look.fromMap(Look(friend: friend).toMap()).friend, friend);
    }
    // Saved by step 1 of version 4.0, before there were friends.
    expect(Look.fromMap({'season': 'pasko'}).friend, Friend.tarsave);
  });

  testWidgets('Picking a season saves it, and the switch follows the date', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final saved = <Season?>[];
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: look,
        builder: (_, value, _) => MaterialApp(
          theme: buildTheme(value.seasonOn(DateTime.now()), Brightness.light),
          home: LookScreen(save: (value) async => saved.add(value.season)),
        ),
      ),
    );
    Season shown() =>
        tester.element(find.byType(SeasonScene)).colors.season;
    expect(shown(), seasonOf(DateTime.now()));

    for (final season in Season.values) {
      await tester.tap(find.text(season.label));
      await tester.pumpAndSettle();
      expect(shown(), season);
    }
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(saved, [...Season.values, null]);
    expect(shown(), seasonOf(DateTime.now()));

    // A new friend keeps the season, and shows everywhere at once.
    await tester.tap(find.text('Pasko'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Duwende'));
    await tester.tap(find.text('Duwende'));
    await tester.pumpAndSettle();
    expect(look.value.friend, Friend.duwende);
    expect(look.value.season, Season.pasko);
    expect(find.textContaining("I'm Duwende"), findsOneWidget);
  });

  testWidgets('Every friend can be drawn in every mood', (tester) async {
    for (final friend in Friend.values) {
      look.value = Look(friend: friend);
      for (final mood in Mood.values) {
        await tester.pumpWidget(
          MaterialApp(home: Center(child: Mascot(mood, size: 120))),
        );
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel(friend.label), findsOneWidget);
      }
    }
  });

  testWidgets('Every season can be drawn in light and dark', (tester) async {
    for (final season in Season.values) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(season, brightness),
            home: const SeasonScene(land: 0.3),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('Tapping the character opens the themes', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MascotSpeech(
            mood: Mood.happy,
            message: 'Hi',
            onTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Mascot));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });
}
