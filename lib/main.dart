import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_theme.dart';
import 'package:dompetku/providers/auth_provider.dart';
import 'package:dompetku/providers/budget_provider.dart';
import 'package:dompetku/providers/home_provider.dart';
import 'package:dompetku/providers/profile_provider.dart';
import 'package:dompetku/providers/reports_provider.dart';
import 'package:dompetku/providers/theme_provider.dart';
import 'package:dompetku/providers/transaction_provider.dart';
import 'package:dompetku/screens/auth/onboarding_screen.dart';
import 'package:dompetku/screens/main/main_screen.dart';
import 'package:dompetku/screens/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DompetKuApp());
}

class DompetKuApp extends StatefulWidget {
  const DompetKuApp({super.key});

  @override
  State<DompetKuApp> createState() => _DompetKuAppState();
}

class _DompetKuAppState extends State<DompetKuApp> {
  late final ThemeProvider _themeProvider;
  late final HomeProvider _homeProvider;
  late final ReportsProvider _reportsProvider;
  late final TransactionProvider _transactionProvider;
  late final BudgetProvider _budgetProvider;
  late final ProfileProvider _profileProvider;
  late final AuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _themeProvider = ThemeProvider()..loadTheme();
    _homeProvider = HomeProvider();
    _reportsProvider = ReportsProvider();
    _transactionProvider = TransactionProvider(onDataChanged: _refreshAll);
    _budgetProvider = BudgetProvider(onDataChanged: _refreshAll);
    _profileProvider = ProfileProvider(onDataChanged: _refreshAll);
    _authProvider = AuthProvider(onDataChanged: _refreshAll);
  }

  void _refreshAll() {
    _homeProvider.loadDashboard();
    _budgetProvider.loadBudget();
    _transactionProvider.loadTransactions();
    _reportsProvider.loadReports();
    _profileProvider.loadProfile();
  }

  @override
  void dispose() {
    _themeProvider.dispose();
    _homeProvider.dispose();
    _reportsProvider.dispose();
    _transactionProvider.dispose();
    _budgetProvider.dispose();
    _profileProvider.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _themeProvider),
        ChangeNotifierProvider.value(value: _homeProvider),
        ChangeNotifierProvider.value(value: _reportsProvider),
        ChangeNotifierProvider.value(value: _transactionProvider),
        ChangeNotifierProvider.value(value: _budgetProvider),
        ChangeNotifierProvider.value(value: _profileProvider),
        ChangeNotifierProvider.value(value: _authProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'DompetKu',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeProvider.themeMode,
            initialRoute: '/',
            routes: {
              '/': (_) => const SplashScreen(),
              '/onboarding': (_) => const OnboardingScreen(),
              '/main': (_) => const MainScreen(),
            },
          );
        },
      ),
    );
  }
}
