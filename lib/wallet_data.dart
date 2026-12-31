import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'expense.dart';
import 'safe_file.dart';

/// The last wallet check.
class WalletCheck {
  const WalletCheck({
    required this.cash,
    required this.date,
    this.lastId = 0,
    this.ignored = const {},
  });

  final double cash;
  final DateTime date;

  /// The newest expense at the check. Later ones have a higher ID.
  final int lastId;

  /// Expenses from before the check that a restore added after it.
  final Set<int> ignored;

  /// What was recorded after the check.
  double recordedSince(Iterable<Expense> expenses) => expenses
      .where((e) => e.id! > lastId && !ignored.contains(e.id))
      .fold(0, (sum, e) => sum + e.amount);

  Map<String, Object> toMap() => {
        'cash': cash,
        'date': date.toIso8601String(),
        'lastId': lastId,
        'ignored': ignored.toList(),
      };

  /// Checks made before version 4.2 have no date, so [savedOn] is used.
  factory WalletCheck.fromMap(
    Map<String, dynamic> map, {
    required DateTime savedOn,
  }) {
    final date = map['date'] as String?;
    return WalletCheck(
      cash: (map['cash'] as num).toDouble(),
      date: date == null ? savedOn : DateTime.parse(date),
      lastId: map['lastId'] as int? ?? 0,
      ignored: (map['ignored'] as List? ?? []).cast<int>().toSet(),
    );
  }
}

/// The cash of a new check next to what it should be.
class WalletResult {
  const WalletResult({
    required this.start,
    required this.added,
    required this.spent,
    required this.actual,
  });

  /// The cash at the last check.
  final double start;
  final double added;
  final double spent;
  final double actual;

  double get expected => start + added - spent;

  /// The cash that is not in the records, in whole centavos. Negative when
  /// there is more cash than expected.
  double get missing => ((expected - actual) * 100).round() / 100;
}

/// The wallet check to save after a restore, or null to leave it as it is.
///
/// Restored expenses get new IDs, so without this, old ones would count as
/// new spending. The check on this phone wins over the one in the backup.
WalletCheck? walletAfterRestore({
  required WalletCheck? current,
  required WalletCheck? backup,
  required List<Expense> before,
  required List<Expense> after,
}) {
  final check = current ?? backup;
  if (check == null) return null;

  // The IDs in a backup belong to another database, so a check from a backup
  // sorts every expense by its date.
  final known = current == null ? <int>{} : {for (final e in before) e.id!};
  final old = {
    for (final e in after)
      if (!known.contains(e.id) && !e.date.isAfter(check.date)) e.id!,
  };
  if (current != null && old.isEmpty) return null;

  return WalletCheck(
    cash: check.cash,
    date: check.date,
    lastId: current?.lastId ?? 0,
    ignored: {...?current?.ignored, ...old},
  );
}

Future<File> get _file async =>
    File(p.join(await getDatabasesPath(), 'wallet.json'));

/// Returns null before the first check.
Future<WalletCheck?> loadWallet() async {
  final file = await _file;
  if (!await file.exists()) return null;
  try {
    return WalletCheck.fromMap(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      savedOn: await file.lastModified(),
    );
  } on FormatException catch (error) {
    // A damaged file cannot be repaired, so start again.
    debugPrint('Wallet file is damaged: $error');
    await keepDamaged(file);
    return null;
  }
}

Future<void> saveWallet(WalletCheck check) async {
  await writeSafely(await _file, jsonEncode(check.toMap()));
}
