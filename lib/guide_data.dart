import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

// A small file of its own, so the expense database does not change.
Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'guide.txt'));

/// Whether the walkthrough was already finished or turned down on this phone.
Future<bool> guideSeen() async {
  try {
    return await (await _file).exists();
  } catch (error) {
    // Better to show no card than one that never goes away.
    debugPrint('Guide loading error: $error');
    return true;
  }
}

Future<void> markGuideSeen() async {
  try {
    await (await _file).create(recursive: true);
  } catch (error) {
    debugPrint('Guide saving error: $error');
  }
}
