import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Pengelola database SQLite lokal (7 tabel sesuai ERD DompetKu).
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  DatabaseHelper.forTest(Database db) : _database = db;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'dompetku_flutter.db');
    return openDatabase(
      fullPath,
      version: 1,
      onCreate: createTables,
    );
  }

  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        email TEXT NOT NULL,
        passwordHash TEXT NOT NULL,
        profileMode TEXT NOT NULL DEFAULT 'Personal',
        dependentsCount INTEGER NOT NULL DEFAULT 0,
        monthlyIncome INTEGER NOT NULL DEFAULT 0,
        additionalIncome INTEGER NOT NULL DEFAULT 0,
        budgetPeriod TEXT NOT NULL DEFAULT 'Bulanan',
        isCompletedOnboarding INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        iconName TEXT NOT NULL,
        isCustom INTEGER NOT NULL DEFAULT 0,
        priority TEXT NOT NULL DEFAULT 'Essential',
        defaultBudgetAmount INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE monthly_budgets (
        monthYearKey TEXT PRIMARY KEY,
        totalIncome INTEGER NOT NULL DEFAULT 0,
        isDynamicDailyLimit INTEGER NOT NULL DEFAULT 1,
        fixedDailyLimit INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE budget_allocations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        monthYearKey TEXT NOT NULL,
        categoryId INTEGER NOT NULL,
        categoryName TEXT NOT NULL,
        allocatedAmount INTEGER NOT NULL,
        UNIQUE(monthYearKey, categoryId)
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount INTEGER NOT NULL,
        type TEXT NOT NULL,
        categoryId INTEGER NOT NULL,
        categoryName TEXT NOT NULL,
        dateMillis INTEGER NOT NULL,
        monthYearKey TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE saving_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        targetAmount INTEGER NOT NULL,
        currentAmount INTEGER NOT NULL DEFAULT 0,
        targetDate TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notification_preferences (
        id INTEGER PRIMARY KEY,
        budgetAlertEnabled INTEGER NOT NULL DEFAULT 1,
        overspendingAlertEnabled INTEGER NOT NULL DEFAULT 1,
        dailyReminderEnabled INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> clearAllTables() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budget_allocations');
      await txn.delete('monthly_budgets');
      await txn.delete('saving_goals');
      await txn.delete('notification_preferences');
      await txn.delete('categories');
      await txn.delete('users');
    });
  }
}
