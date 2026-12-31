import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'safe_file.dart';

/// The Philippine seasons. Each one has its own colors in theme.dart and
/// its own scene in season_scene.dart.
enum Season {
  tagInit('Tag-init', 'Mar to May'),
  tagUlan('Tag-ulan', 'Jun to Aug'),
  pasko('Pasko', 'Sep to Dec'),
  amihan('Amihan', 'Jan to Feb');

  const Season(this.label, this.months);

  final String label;
  final String months;
}

Season seasonOf(DateTime date) => switch (date.month) {
      <= 2 => Season.amihan,
      <= 5 => Season.tagInit,
      <= 8 => Season.tagUlan,
      _ => Season.pasko,
    };

/// The characters to choose from. They are drawn in tarsave.dart and
/// folklore.dart.
enum Friend {
  tarsave('Tarsave'),
  bakunawa('Bakunawa'),
  duwende('Duwende'),
  sirena('Sirena');

  const Friend(this.label);

  final String label;
}

/// How the user wants the app to look.
class Look {
  const Look({this.season, this.friend = Friend.tarsave});

  /// Null follows the date.
  final Season? season;
  final Friend friend;

  Season seasonOn(DateTime date) => season ?? seasonOf(date);

  Map<String, Object?> toMap() => {
        'season': season?.name,
        'friend': friend.name,
      };

  /// A season this version does not know follows the date, and an unknown
  /// friend is Tarsave.
  factory Look.fromMap(Map<String, dynamic> map) => Look(
        season: Season.values.asNameMap()[map['season']],
        friend: Friend.values.asNameMap()[map['friend']] ?? Friend.tarsave,
      );
}

/// The current look. The whole app changes with it.
final look = ValueNotifier(const Look());

// Kept in its own small file, so the expense database does not change.
Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'look.json'));

Future<Look> loadLook() async {
  try {
    final file = await _file;
    if (!await file.exists()) return const Look();
    return Look.fromMap(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
  } catch (error) {
    // Never keep the user away from the app because of its colors.
    debugPrint('Look loading error: $error');
    return const Look();
  }
}

/// Whether a season or friend was ever chosen on this phone.
Future<bool> lookSaved() async => (await _file).exists();

Future<void> saveLook(Look value) async {
  await writeSafely(await _file, jsonEncode(value.toMap()));
}
