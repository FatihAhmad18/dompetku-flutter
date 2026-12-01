import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:dompetku/core/theme/app_theme.dart';
import 'package:dompetku/data/local/database_helper.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';
import 'package:dompetku/providers/auth_provider.dart';
import 'package:dompetku/providers/budget_provider.dart';
import 'package:dompetku/providers/home_provider.dart';
import 'package:dompetku/providers/profile_provider.dart';
import 'package:dompetku/providers/reports_provider.dart';
import 'package:dompetku/providers/theme_provider.dart';
import 'package:dompetku/providers/transaction_provider.dart';
import 'package:dompetku/screens/auth/onboarding_screen.dart';
import 'package:dompetku/screens/budget/budget_screen.dart';
import 'package:dompetku/screens/home/home_screen.dart';
import 'package:dompetku/screens/profile/profile_screen.dart';
import 'package:dompetku/screens/reports/reports_screen.dart';
import 'package:dompetku/screens/transaction/add_edit_transaction_screen.dart';
import 'package:dompetku/screens/transaction/transaction_screen.dart';
import 'package:dompetku/widgets/transaction_item_card.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<FintechRepository> createRepo() async {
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
    return repo;
  }

  testWidgets(
    'OnboardingScreen beralih mode Pribadi ke Keluarga dan memvalidasi nominal > 0',
    (tester) async {
      late AuthProvider authProvider;
      late HomeProvider homeProvider;

      await tester.runAsync(() async {
        final repo = await createRepo();
        authProvider = AuthProvider(repository: repo);
        await authProvider.initialize();
        homeProvider = HomeProvider(repository: repo);
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: homeProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat Datang di DompetKu'), findsOneWidget);
      expect(find.text('Pribadi 50/30/20'), findsOneWidget);

      await tester.tap(find.text('Keluarga'));
      await tester.pumpAndSettle();
      expect(find.text('Keluarga 60/20/20'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('MULAI ATUR KEUANGAN SEKARANG'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('MULAI ATUR KEUANGAN SEKARANG'));
      await tester.pumpAndSettle();

      expect(
        find.text('Masukkan nominal pendapatan lebih dari Rp 0'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HomeScreen menampilkan saldo, batas harian, dan menyembunyikan saldo saat ikon ditekan',
    (tester) async {
      late AuthProvider authProvider;
      late HomeProvider homeProvider;

      await tester.runAsync(() async {
        final repo = await createRepo();
        authProvider = AuthProvider(repository: repo);
        await authProvider.initialize();
        await authProvider.saveInitialSetup(
          name: 'Fatih',
          income: 10000000,
          selectedCategoryIds: authProvider.categories.map((c) => c.id).toSet(),
          isAutomaticAllocation: true,
          isFamilyMode: true,
        );
        homeProvider = HomeProvider(repository: repo);
        await homeProvider.loadDashboard();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: homeProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: HomeScreen(
                onNavigateToAddTransaction: () {},
                onNavigateToTransactions: () {},
                onNavigateToBudget: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Fatih!'), findsOneWidget);
      expect(find.text('Rp 10.000.000'), findsWidgets);

      await tester.tap(find.byTooltip('Toggle Balance'));
      await tester.pumpAndSettle();

      expect(find.text('Rp •••••••'), findsWidgets);
    },
  );

  testWidgets(
    'TransactionItemCard menyembunyikan kategori duplikat dan menampilkan pill anggota',
    (tester) async {
      final tx = TransactionModel(
        id: 1,
        title: 'Makanan & Minuman',
        amount: 250000,
        type: 'Expense',
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        dateMillis: DateTime(2026, 11, 27).millisecondsSinceEpoch,
        monthYearKey: '2026-11',
        notes: 'Suami',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TransactionItemCard(
              transaction: tx,
              onTap: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('27 Nov'), findsOneWidget);
      expect(find.text('Suami'), findsOneWidget);
      expect(find.text('- Rp 250.000'), findsOneWidget);
      expect(find.byTooltip('Hapus Transaksi'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionScreen & AddEditTransactionScreen menampilkan filter, kategori terurut, dan validasi nominal',
    (tester) async {
      late TransactionProvider txProvider;

      await tester.runAsync(() async {
        final repo = await createRepo();
        final authProvider = AuthProvider(repository: repo);
        await authProvider.initialize();
        await authProvider.saveInitialSetup(
          name: 'Fatih',
          income: 5000000,
          selectedCategoryIds: authProvider.categories.map((c) => c.id).toSet(),
          isAutomaticAllocation: true,
          isFamilyMode: true,
        );
        txProvider = TransactionProvider(repository: repo);
        await txProvider.loadTransactions();
      });

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: txProvider,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: TransactionScreen(
              onNavigateToAddTransaction: () {},
              onNavigateToEditTransaction: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Semua'), findsWidgets);
      expect(find.text('Pendapatan Bulanan'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: txProvider,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AddEditTransactionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah Transaksi Baru'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('Anggota Keluarga'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('SIMPAN TRANSAKSI'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('SIMPAN TRANSAKSI'));
      await tester.pumpAndSettle();

      expect(
        find.text('Nominal transaksi harus lebih besar dari Rp 0'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'BudgetScreen, ReportsScreen, dan ProfileScreen merender ringkasan tanpa error',
    (tester) async {
      late BudgetProvider budgetProvider;
      late ReportsProvider reportsProvider;
      late ProfileProvider profileProvider;
      late AuthProvider authProvider;
      late ThemeProvider themeProvider;

      await tester.runAsync(() async {
        final repo = await createRepo();
        authProvider = AuthProvider(repository: repo);
        await authProvider.initialize();
        await authProvider.saveInitialSetup(
          name: 'Fatih',
          income: 8000000,
          selectedCategoryIds: authProvider.categories.map((c) => c.id).toSet(),
          isAutomaticAllocation: true,
          isFamilyMode: false,
        );
        budgetProvider = BudgetProvider(repository: repo);
        await budgetProvider.loadBudget();
        reportsProvider = ReportsProvider(repository: repo);
        await reportsProvider.loadReports();
        profileProvider = ProfileProvider(repository: repo);
        await profileProvider.loadProfile();
        themeProvider = ThemeProvider();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: budgetProvider),
            ChangeNotifierProvider.value(value: reportsProvider),
            ChangeNotifierProvider.value(value: profileProvider),
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: themeProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: BudgetScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Manajemen Anggaran'), findsOneWidget);
      expect(find.text('Alokasi Otomatis'), findsOneWidget);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: reportsProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: ReportsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Laporan & Analisis'), findsOneWidget);
      expect(find.text('Tabungan Bersih'), findsOneWidget);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: profileProvider),
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: themeProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: ProfileScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Profil & Pengaturan'), findsOneWidget);
      expect(find.text('Fatih'), findsOneWidget);
      expect(find.text('Mode Pribadi • Rumus 50/30/20'), findsOneWidget);
    },
  );
}
