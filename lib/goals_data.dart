import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'safe_file.dart';

/// Everything the Goals tab saves. Kept in goals.json, not in the database.
class Goals {
  const Goals({
    this.noSpend = const {},
    this.limits = const {},
    this.target = 3,
  });

  final Set<String> noSpend; // days, such as 2026-12-31
  final Map<String, double> limits;
  final int target;

  Map<String, Object> toMap() => {
        'noSpend': noSpend.toList(),
        'limits': limits,
        'target': target,
      };

  factory Goals.fromMap(Map<String, dynamic> map) => Goals(
        noSpend: (map['noSpend'] as List).cast<String>().toSet(),
        limits: (map['limits'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        target: map['target'] as int,
      );

  /// Adds what is missing here from [backup]. Current settings win.
  Goals mergedWith(Goals backup) => Goals(
        noSpend: {...noSpend, ...backup.noSpend},
        limits: {...backup.limits, ...limits},
        target: target,
      );
}

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'goals.json'));

/// Returns null when no goals were saved yet.
Future<Goals?> loadGoals() async {
  final file = await _file;
  if (!await file.exists()) return null;
  return Goals.fromMap(
    jsonDecode(await file.readAsString()) as Map<String, dynamic>,
  );
}

Future<void> saveGoals(Goals goals) async {
  await writeSafely(await _file, jsonEncode(goals.toMap()));
}
