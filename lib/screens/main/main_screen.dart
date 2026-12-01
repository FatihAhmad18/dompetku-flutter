import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/providers/budget_provider.dart';
import 'package:dompetku/providers/home_provider.dart';
import 'package:dompetku/providers/profile_provider.dart';
import 'package:dompetku/providers/reports_provider.dart';
import 'package:dompetku/providers/transaction_provider.dart';
import 'package:dompetku/screens/budget/budget_screen.dart';
import 'package:dompetku/screens/home/home_screen.dart';
import 'package:dompetku/screens/profile/profile_screen.dart';
import 'package:dompetku/screens/reports/reports_screen.dart';
import 'package:dompetku/screens/transaction/add_edit_transaction_screen.dart';
import 'package:dompetku/screens/transaction/transaction_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HomeProvider>().loadDashboard();
      context.read<BudgetProvider>().loadBudget();
      context.read<TransactionProvider>().loadTransactions();
      context.read<ReportsProvider>().loadReports();
      context.read<ProfileProvider>().loadProfile();
    });
  }

  void _openTransactionForm([int transactionId = -1]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddEditTransactionScreen(transactionId: transactionId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;

    final pages = [
      HomeScreen(
        onNavigateToAddTransaction: () => _openTransactionForm(),
        onNavigateToTransactions: () => setState(() => _currentIndex = 2),
        onNavigateToBudget: () => setState(() => _currentIndex = 1),
      ),
      const BudgetScreen(),
      TransactionScreen(
        onNavigateToAddTransaction: () => _openTransactionForm(),
        onNavigateToEditTransaction: (id) => _openTransactionForm(id),
      ),
      const ReportsScreen(),
      const ProfileScreen(),
    ];

    final isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                  selected: _currentIndex == 0,
                  activeColor: colors.emeraldMint,
                  onTap: () => setState(() => _currentIndex = 0),
                ),
                _NavItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Anggaran',
                  selected: _currentIndex == 1,
                  activeColor: colors.emeraldMint,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _currentIndex = 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.navyHero,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Transaksi',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: _currentIndex == 2
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: _currentIndex == 2
                                ? colors.emeraldMint
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _NavItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Laporan',
                  selected: _currentIndex == 3,
                  activeColor: colors.emeraldMint,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
                _NavItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Profil',
                  selected: _currentIndex == 4,
                  activeColor: colors.emeraldMint,
                  onTap: () => setState(() => _currentIndex = 4),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? activeColor
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
