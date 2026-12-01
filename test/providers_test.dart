import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/data/local/database_helper.dart';
import 'package:dompetku/data/models/user_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';
import 'package:dompetku/providers/budget_provider.dart';
import 'package:dompetku/providers/profile_provider.dart';
import 'package:dompetku/providers/reports_provider.dart';
import 'package:dompetku/providers/transaction_provider.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<FintechRepository> createSeededRepo({String profileMode = 'Family'}) async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: DatabaseHelper.createTables,
        singleInstance: false,
      ),
    );
    final repo = FintechRepository(dbHelper: DatabaseHelper.forTest(db));
    await repo.seedSampleDataIfEmpty();
    await repo.insertUser(
      UserModel(
        fullName: 'Fatih',
        email: 'fatih@dompetku.local',
        profileMode: profileMode,
        monthlyIncome: 10000000,
        isCompletedOnboarding: true,
      ),
    );
    await repo.ensureCurrentMonthBudgetRollover();
    return repo;
  }

  group('TransactionProvider', () {
    test('menolak nominal <= 0 dan mengisi judul otomatis saat nama kosong', () async {
      final repo = await createSeededRepo();
      final provider = TransactionProvider(repository: repo);
      await provider.loadTransactions();

      final fail = await provider.saveTransaction(
        title: '',
        amount: 0,
        type: 'Expense',
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        dateMillis: DateTime.now().millisecondsSinceEpoch,
      );
      expect(fail, isFalse);
      expect(provider.errorMessage, isNotNull);

      final ok = await provider.saveTransaction(
        title: '',
        amount: 75000,
        type: 'Expense',
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        dateMillis: DateTime.now().millisecondsSinceEpoch,
        notes: 'Suami',
      );
      expect(ok, isTrue);
      expect(provider.allTransactions.first.title, 'Makanan & Minuman');
      expect(provider.totalExpenses, 75000);
    });

    test('memfilter berdasarkan pencarian, jenis transaksi, dan anggota keluarga', () async {
      final repo = await createSeededRepo();
      final provider = TransactionProvider(repository: repo);
      final now = DateTime.now().millisecondsSinceEpoch;

      await provider.saveTransaction(
        title: 'Gaji Bulan Ini',
        amount: 10000000,
        type: 'Income',
        categoryId: 0,
        categoryName: 'Gaji',
        dateMillis: now,
        notes: 'Bersama',
      );
      await provider.saveTransaction(
        title: 'Beli Buku',
        amount: 120000,
        type: 'Expense',
        categoryId: 6,
        categoryName: 'Pendidikan',
        dateMillis: now,
        notes: 'Anak',
      );

      provider.setFilterType('Expense');
      expect(provider.filteredTransactions.length, 1);
      expect(provider.filteredTransactions.first.title, 'Beli Buku');

      provider.setMemberFilter('Suami');
      expect(provider.filteredTransactions, isEmpty);

      provider.setMemberFilter('Anak');
      provider.setSearchQuery('buku');
      expect(provider.filteredTransactions.length, 1);

      await provider.deleteTransaction(provider.filteredTransactions.first);
      expect(provider.filteredTransactions, isEmpty);
    });
  });

  group('BudgetProvider', () {
    test('menerapkan alokasi cerdas, menambah kategori kustom, dan mengatur limit harian tetap', () async {
      final repo = await createSeededRepo(profileMode: 'Personal');
      final provider = BudgetProvider(repository: repo);
      await provider.loadBudget();

      expect(provider.totalAllocated, 10000000);

      final added = await provider.addCustomCategory(
        name: 'Sedekah',
        priority: 'Essential',
        budgetAmount: 500000,
      );
      expect(added, isTrue);
      expect(provider.items.any((i) => i.category.name == 'Sedekah'), isTrue);

      await provider.toggleDailyLimitMode(false);
      await provider.setFixedDailyLimit(150000);
      expect(provider.isDynamicDailyLimit, isFalse);
      expect(provider.dailyLimit, 150000);

      final smartOk = await provider.applySmartAllocation();
      expect(smartOk, isTrue);
    });

    test('navigasi bulan berpindah key bulan sebelumnya dan kembali ke bulan ini', () async {
      final repo = await createSeededRepo();
      final provider = BudgetProvider(repository: repo);
      final currentKey = AppDateUtils.getCurrentMonthYearKey();

      await provider.selectPreviousMonth();
      expect(
        provider.selectedMonthKey,
        AppDateUtils.getPreviousMonthKey(currentKey),
      );
      expect(provider.isPastMonth, isTrue);

      await provider.selectCurrentMonth();
      expect(provider.selectedMonthKey, currentKey);
      expect(provider.isCurrentMonth, isTrue);
    });
  });

  group('ReportsProvider', () {
    test('menghitung arus kas bersih, breakdown anggota keluarga, dan ekspor CSV', () async {
      final repo = await createSeededRepo(profileMode: 'Family');
      final txProvider = TransactionProvider(repository: repo);
      final now = DateTime.now().millisecondsSinceEpoch;

      await txProvider.saveTransaction(
        title: 'Gaji',
        amount: 10000000,
        type: 'Income',
        categoryId: 0,
        categoryName: 'Gaji',
        dateMillis: now,
        notes: 'Bersama',
      );
      await txProvider.saveTransaction(
        title: 'Makan Malam',
        amount: 250000,
        type: 'Expense',
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        dateMillis: now,
        notes: 'Istri',
      );

      final reports = ReportsProvider(repository: repo);
      await reports.loadReports();

      expect(reports.totalIncome, 10000000);
      expect(reports.totalExpenses, 250000);
      expect(reports.netSavings, 9750000);
      expect(reports.familyMemberBreakdown.length, 1);
      expect(reports.familyMemberBreakdown.first.memberName, 'Istri');

      final csv = reports.buildCsvContent();
      expect(csv, contains('Tanggal,Judul,Kategori,Jenis,Nominal,Catatan'));
      expect(csv, contains('Makan Malam'));
    });
  });

  group('ProfileProvider', () {
    test('mengelola mode Pribadi/Keluarga, saving goals, dan reset semua data', () async {
      final repo = await createSeededRepo(profileMode: 'Personal');
      final profile = ProfileProvider(repository: repo);
      await profile.loadProfile();

      expect(profile.isFamilyMode, isFalse);

      await profile.setProfileMode(true);
      expect(profile.isFamilyMode, isTrue);

      await profile.addSavingGoal(
        title: 'Dana Darurat',
        targetAmount: 5000000,
        currentAmount: 1000000,
        targetDate: '2026-12-31',
      );
      expect(profile.savingGoals.length, 1);

      await profile.topUpSavingGoal(profile.savingGoals.first, 500000);
      expect(profile.savingGoals.first.currentAmount, 1500000);

      await profile.deleteSavingGoal(profile.savingGoals.first);
      expect(profile.savingGoals, isEmpty);

      await profile.resetAllData();
      expect(profile.user, isNull);
    });
  });
}
