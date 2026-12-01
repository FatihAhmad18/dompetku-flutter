import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/data/local/database_helper.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/models/user_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<FintechRepository> createInMemoryRepo() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: DatabaseHelper.createTables,
        singleInstance: false,
      ),
    );
    return FintechRepository(dbHelper: DatabaseHelper.forTest(db));
  }

  group('FintechRepository SQLite', () {
    test('seedSampleDataIfEmpty mengisi 10 kategori bawaan tanpa membuat akun', () async {
      final repo = await createInMemoryRepo();
      await repo.seedSampleDataIfEmpty();

      final categories = await repo.getAllCategories();
      final user = await repo.getUser();
      final prefs = await repo.getNotificationPreferences();

      expect(categories.length, 10);
      expect(user, isNull);
      expect(prefs, isNotNull);
    });

    test('menyimpan transaksi dan menghitung total pemasukan serta pengeluaran bulan ini', () async {
      final repo = await createInMemoryRepo();
      final monthKey = AppDateUtils.getCurrentMonthYearKey();
      final now = DateTime.now().millisecondsSinceEpoch;

      await repo.insertTransaction(
        TransactionModel(
          title: 'Gaji Bulanan',
          amount: 8000000,
          type: 'Income',
          categoryId: 0,
          categoryName: 'Gaji',
          dateMillis: now,
          monthYearKey: monthKey,
        ),
      );
      await repo.insertTransaction(
        TransactionModel(
          title: 'Makan Siang',
          amount: 150000,
          type: 'Expense',
          categoryId: 1,
          categoryName: 'Makanan & Minuman',
          dateMillis: now,
          monthYearKey: monthKey,
          notes: 'Suami',
        ),
      );

      expect(await repo.getTotalIncomeForMonth(monthKey), 8000000);
      expect(await repo.getTotalExpensesForMonth(monthKey), 150000);
    });

    test('ensureCurrentMonthBudgetRollover membuat alokasi otomatis dari profil user', () async {
      final repo = await createInMemoryRepo();
      await repo.seedSampleDataIfEmpty();
      await repo.insertUser(
        const UserModel(
          fullName: 'Fatih',
          email: 'fatih@dompetku.local',
          profileMode: 'Family',
          monthlyIncome: 10000000,
          isCompletedOnboarding: true,
        ),
      );

      await repo.ensureCurrentMonthBudgetRollover();

      final monthKey = AppDateUtils.getCurrentMonthYearKey();
      final budget = await repo.getMonthlyBudget(monthKey);
      final allocations = await repo.getAllocationsForMonth(monthKey);

      expect(budget, isNotNull);
      expect(budget!.totalIncome, 10000000);
      expect(allocations.length, 10);
      expect(
        allocations.fold<int>(0, (s, e) => s + e.allocatedAmount),
        10000000,
      );
    });

    test('wipeAllData menghapus seluruh transaksi & user lalu mengisi ulang kategori bawaan', () async {
      final repo = await createInMemoryRepo();
      await repo.seedSampleDataIfEmpty();
      await repo.insertUser(
        const UserModel(
          fullName: 'Fatih',
          email: 'fatih@dompetku.local',
          monthlyIncome: 5000000,
          isCompletedOnboarding: true,
        ),
      );

      await repo.wipeAllData();

      expect(await repo.getUser(), isNull);
      expect((await repo.getAllCategories()).length, 10);
    });
  });
}
