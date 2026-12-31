import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'expense.dart';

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
      version: 2,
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
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createTemplates(db);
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
