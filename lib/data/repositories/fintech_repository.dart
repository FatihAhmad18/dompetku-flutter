import 'package:sqflite/sqflite.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/local/database_helper.dart';
import 'package:dompetku/data/models/budget_allocation_model.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/data/models/monthly_budget_model.dart';
import 'package:dompetku/data/models/notification_preference_model.dart';
import 'package:dompetku/data/models/saving_goal_model.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/models/user_model.dart';

/// Repository tunggal untuk seluruh operasi data SQLite DompetKu.
class FintechRepository {
  FintechRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<Database> get _db => _dbHelper.database;

  // ---------------- User Operations ----------------

  Future<UserModel?> getUser() async {
    final db = await _db;
    final rows = await db.query('users', orderBy: 'id DESC', limit: 1);
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<int> insertUser(UserModel user) async {
    final db = await _db;
    return db.insert('users', user.toMap());
  }

  Future<void> updateUser(UserModel user) async {
    final db = await _db;
    await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // ---------------- Category Operations ----------------

  Future<List<CategoryModel>> getAllCategories() async {
    final db = await _db;
    final rows = await db.query('categories', orderBy: 'name ASC');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await _db;
    return db.insert('categories', category.toMap());
  }

  Future<void> updateCategory(CategoryModel category) async {
    final db = await _db;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await _db;
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
  }

  // ---------------- Budget Operations ----------------

  Future<MonthlyBudgetModel?> getMonthlyBudget(String monthYearKey) async {
    final db = await _db;
    final rows = await db.query(
      'monthly_budgets',
      where: 'monthYearKey = ?',
      whereArgs: [monthYearKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MonthlyBudgetModel.fromMap(rows.first);
  }

  Future<void> saveMonthlyBudget(MonthlyBudgetModel budget) async {
    final db = await _db;
    await db.insert(
      'monthly_budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BudgetAllocationModel>> getAllocationsForMonth(
    String monthYearKey,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'budget_allocations',
      where: 'monthYearKey = ?',
      whereArgs: [monthYearKey],
    );
    return rows.map(BudgetAllocationModel.fromMap).toList();
  }

  Future<void> saveAllocations(List<BudgetAllocationModel> allocations) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final allocation in allocations) {
        await txn.insert(
          'budget_allocations',
          allocation.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> saveAllocation(BudgetAllocationModel allocation) async {
    final db = await _db;
    await db.insert(
      'budget_allocations',
      allocation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteAllocation(String monthYearKey, int categoryId) async {
    final db = await _db;
    await db.delete(
      'budget_allocations',
      where: 'monthYearKey = ? AND categoryId = ?',
      whereArgs: [monthYearKey, categoryId],
    );
  }

  // ---------------- Transaction Operations ----------------

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      orderBy: 'dateMillis DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsForMonth(
    String monthYearKey,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'monthYearKey = ?',
      whereArgs: [monthYearKey],
      orderBy: 'dateMillis DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsBetweenDates(
    int startMillis,
    int endMillis,
  ) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'dateMillis >= ? AND dateMillis <= ?',
      whereArgs: [startMillis, endMillis],
      orderBy: 'dateMillis DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<TransactionModel?> getTransactionById(int id) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  Future<int> getTotalIncomeForMonth(String monthYearKey) async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE monthYearKey = ? AND type = 'Income'",
      [monthYearKey],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> getTotalExpensesForMonth(String monthYearKey) async {
    final db = await _db;
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE monthYearKey = ? AND type = 'Expense'",
      [monthYearKey],
    );
    return (result.first['total'] as int?) ?? 0;
  }

  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await _db;
    return db.insert('transactions', transaction.toMap());
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    final db = await _db;
    await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<void> deleteTransaction(int id) async {
    final db = await _db;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Saving Goals Operations ----------------

  Future<List<SavingGoalModel>> getAllGoals() async {
    final db = await _db;
    final rows = await db.query('saving_goals', orderBy: 'id DESC');
    return rows.map(SavingGoalModel.fromMap).toList();
  }

  Future<int> insertGoal(SavingGoalModel goal) async {
    final db = await _db;
    return db.insert('saving_goals', goal.toMap());
  }

  Future<void> updateGoal(SavingGoalModel goal) async {
    final db = await _db;
    await db.update(
      'saving_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<void> deleteGoal(int id) async {
    final db = await _db;
    await db.delete('saving_goals', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Notification Preferences ----------------

  Future<NotificationPreferenceModel?> getNotificationPreferences() async {
    final db = await _db;
    final rows = await db.query('notification_preferences', limit: 1);
    if (rows.isEmpty) return null;
    return NotificationPreferenceModel.fromMap(rows.first);
  }

  Future<void> saveNotificationPreferences(
    NotificationPreferenceModel prefs,
  ) async {
    final db = await _db;
    await db.insert(
      'notification_preferences',
      prefs.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------- Seed, Wipe & Rollover ----------------

  Future<void> seedSampleDataIfEmpty() async {
    final existingCats = await getAllCategories();
    if (existingCats.isEmpty) {
      const defaults = [
        CategoryModel(name: 'Makanan & Minuman', iconName: 'Restaurant', priority: 'Essential', defaultBudgetAmount: 2500000),
        CategoryModel(name: 'Transportasi', iconName: 'DirectionsCar', priority: 'Essential', defaultBudgetAmount: 800000),
        CategoryModel(name: 'Bensin & BBM', iconName: 'LocalGasStation', priority: 'Essential', defaultBudgetAmount: 500000),
        CategoryModel(name: 'Listrik & Air', iconName: 'Bolt', priority: 'Essential', defaultBudgetAmount: 450000),
        CategoryModel(name: 'Internet & Pulsa', iconName: 'Wifi', priority: 'Essential', defaultBudgetAmount: 300000),
        CategoryModel(name: 'Pendidikan', iconName: 'School', priority: 'Essential', defaultBudgetAmount: 1000000),
        CategoryModel(name: 'Kesehatan', iconName: 'MedicalServices', priority: 'Essential', defaultBudgetAmount: 500000),
        CategoryModel(name: 'Hiburan & Gaya Hidup', iconName: 'Movie', priority: 'Discretionary', defaultBudgetAmount: 600000),
        CategoryModel(name: 'Tabungan & Investasi', iconName: 'Savings', priority: 'Essential', defaultBudgetAmount: 2000000),
        CategoryModel(name: 'Lainnya', iconName: 'Category', priority: 'Secondary', defaultBudgetAmount: 350000),
      ];
      final db = await _db;
      await db.transaction((txn) async {
        for (final cat in defaults) {
          await txn.insert('categories', cat.toMap());
        }
      });
    }

    final existingPrefs = await getNotificationPreferences();
    if (existingPrefs == null) {
      await saveNotificationPreferences(const NotificationPreferenceModel());
    }
  }

  Future<void> wipeAllData() async {
    await _dbHelper.clearAllTables();
    await seedSampleDataIfEmpty();
  }

  Future<void> ensureCurrentMonthBudgetRollover() async {
    final user = await getUser();
    if (user == null || !user.isCompletedOnboarding || user.monthlyIncome <= 0) {
      return;
    }

    final currentMonthKey = AppDateUtils.getCurrentMonthYearKey();
    final existingAllocations = await getAllocationsForMonth(currentMonthKey);
    if (existingAllocations.isNotEmpty) return;

    final cats = await getAllCategories();
    if (cats.isEmpty) return;

    await saveMonthlyBudget(
      MonthlyBudgetModel(
        monthYearKey: currentMonthKey,
        totalIncome: user.monthlyIncome,
        isDynamicDailyLimit: true,
        fixedDailyLimit: user.monthlyIncome ~/ 30,
      ),
    );

    final plan = FinancialAllocationEngine.generatePlan(
      totalIncome: user.monthlyIncome,
      categories: cats,
      strategy: FinancialAllocationEngine.strategyForProfileMode(user.profileMode),
    );
    await saveAllocations(
      FinancialAllocationEngine.toAllocations(plan, currentMonthKey),
    );
  }
}
