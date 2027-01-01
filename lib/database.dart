import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'expense.dart';
import 'goals.dart' show dayKey;

/// Adds what repeating expenses need, since version 4.3. Nothing is removed.
/// Bills count as handled up to last month, or up to the end of this month
/// when they are already paid, so no old bill is suddenly due.
List<String> repeatUpgrade(DateTime now) {
  final lastMonth = dayKey(DateTime(now.year, now.month, 0));
  final thisMonth = dayKey(DateTime(now.year, now.month + 1, 0));
  return [
    'ALTER TABLE templates ADD COLUMN repeat_rule TEXT',
    'ALTER TABLE templates ADD COLUMN done_until TEXT',
    'ALTER TABLE templates ADD COLUMN paused INTEGER NOT NULL DEFAULT 0',
    "UPDATE templates SET done_until = CASE last_paid "
        "WHEN '${now.year}-${now.month}' THEN '$thisMonth' "
        "ELSE '$lastMonth' END WHERE due_day IS NOT NULL",
  ];
}

class ExpenseDatabase {
  ExpenseDatabase._();

  static final ExpenseDatabase instance = ExpenseDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final databasePath = await getDatabasesPath();

    final fullPath = p.join(
      databasePath,
      'expense_tracker.db',
    );

    _database = await openDatabase(
      fullPath,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL
          )
        ''');
        await _createTemplates(db);
        await _addRepeat(db);
      },
      // All of it is done, or none.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createTemplates(db);
        if (oldVersion < 3) await _addRepeat(db);
      },
    );

    return _database!;
  }

  Future<void> _createTemplates(Database db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT NOT NULL,
        due_day INTEGER,
        last_paid TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  Future<void> _addRepeat(Database db) async {
    for (final statement in repeatUpgrade(DateTime.now())) {
      await db.execute(statement);
    }
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;

    return db.insert(
      'expenses',
      expense.toMap(),
    );
  }

  Future<List<Expense>> getExpenses() async {
    final db = await database;

    final rows = await db.query(
      'expenses',
      orderBy: 'date DESC, id DESC',
    );

    return rows.map(Expense.fromMap).toList();
  }

  /// Returns the number of rows changed (0 if the ID was not found).
  Future<int> updateExpense(Expense expense) async {
    final db = await database;

    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  /// Returns the number of rows deleted.
  Future<int> deleteExpense(int id) async {
    final db = await database;

    return db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
