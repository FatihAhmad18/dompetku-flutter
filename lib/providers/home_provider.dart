import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/data/local/preferences_service.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/models/user_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

class CategoryExpenseItem {
  const CategoryExpenseItem({
    required this.categoryName,
    required this.amount,
    required this.iconType,
  });

  final String categoryName;
  final int amount;
  final String iconType;
}

class HomeProvider extends ChangeNotifier {
  HomeProvider({
    FintechRepository? repository,
    PreferencesService? prefsService,
  })  : _repository = repository ?? FintechRepository(),
        _prefsService = prefsService ?? PreferencesService();

  final FintechRepository _repository;
  final PreferencesService _prefsService;

  UserModel? _user;
  int _totalBalance = 0;
  int _totalIncome = 0;
  int _totalExpenses = 0;
  int _totalBudget = 0;
  int _remainingBudget = 0;
  int _dailyLimit = 0;
  int _remainingDays = 1;
  bool _isDynamicLimit = true;
  bool _isBalanceVisible = true;
  bool _isLoading = false;
  List<TransactionModel> _recentTransactions = const [];
  List<CategoryExpenseItem> _topCategoryExpenses = const [];

  UserModel? get user => _user;
  int get totalBalance => _totalBalance;
  int get totalIncome => _totalIncome;
  int get totalExpenses => _totalExpenses;
  int get totalBudget => _totalBudget;
  int get remainingBudget => _remainingBudget;
  int get dailyLimit => _dailyLimit;
  int get remainingDays => _remainingDays;
  bool get isDynamicLimit => _isDynamicLimit;
  bool get isBalanceVisible => _isBalanceVisible;
  bool get isLoading => _isLoading;
  List<TransactionModel> get recentTransactions => _recentTransactions;
  List<CategoryExpenseItem> get topCategoryExpenses => _topCategoryExpenses;

  Future<void> loadDashboard() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.ensureCurrentMonthBudgetRollover();

      final monthKey = AppDateUtils.getCurrentMonthYearKey();
      _user = await _repository.getUser();
      _totalIncome = await _repository.getTotalIncomeForMonth(monthKey);
      _totalExpenses = await _repository.getTotalExpensesForMonth(monthKey);
      final monthlyBudget = await _repository.getMonthlyBudget(monthKey);
      final allocations = await _repository.getAllocationsForMonth(monthKey);
      final transactions = await _repository.getTransactionsForMonth(monthKey);
      _isBalanceVisible = await _prefsService.getIsBalanceVisible();

      final totalAllocated =
          allocations.fold<int>(0, (sum, item) => sum + item.allocatedAmount);
      _totalBudget = totalAllocated;

      final remainingBudg = totalAllocated - _totalExpenses;
      _remainingBudget = remainingBudg < 0 ? 0 : remainingBudg;
      _remainingDays = AppDateUtils.getRemainingDaysInMonth();

      _isDynamicLimit = monthlyBudget?.isDynamicDailyLimit ?? true;
      if (totalAllocated > 0) {
        if (_isDynamicLimit) {
          _dailyLimit =
              _remainingDays > 0 ? _remainingBudget ~/ _remainingDays : 0;
        } else {
          _dailyLimit = monthlyBudget?.fixedDailyLimit ?? 0;
        }
      } else {
        _dailyLimit = 0;
      }

      final balance = _totalIncome - _totalExpenses;
      _totalBalance = balance < 0 ? 0 : balance;
      _recentTransactions = transactions.take(5).toList();
      _topCategoryExpenses = _computeTopExpenses(transactions);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleBalanceVisibility() async {
    _isBalanceVisible = !_isBalanceVisible;
    notifyListeners();
    await _prefsService.setBalanceVisible(_isBalanceVisible);
  }

  List<CategoryExpenseItem> _computeTopExpenses(
    List<TransactionModel> transactions,
  ) {
    final grouped = <String, int>{};
    for (final tx in transactions) {
      if (!tx.isExpense) continue;
      grouped[tx.categoryName] = (grouped[tx.categoryName] ?? 0) + tx.amount;
    }

    if (grouped.isEmpty) {
      return const [
        CategoryExpenseItem(categoryName: 'Makan', amount: 0, iconType: 'Food'),
        CategoryExpenseItem(
          categoryName: 'Rumah',
          amount: 0,
          iconType: 'Housing',
        ),
        CategoryExpenseItem(
          categoryName: 'Transportasi',
          amount: 0,
          iconType: 'Transport',
        ),
      ];
    }

    final items = grouped.entries.map((entry) {
      final lower = entry.key.toLowerCase();
      final String iconType;
      if (lower.contains('makan')) {
        iconType = 'Food';
      } else if (lower.contains('rumah') || lower.contains('listrik')) {
        iconType = 'Housing';
      } else if (lower.contains('trans') || lower.contains('bensin')) {
        iconType = 'Transport';
      } else if (lower.contains('tabung')) {
        iconType = 'Savings';
      } else {
        iconType = 'Other';
      }

      final String shortName;
      if (lower.contains('makan')) {
        shortName = 'Makan';
      } else if (lower.contains('listrik') || lower.contains('rumah')) {
        shortName = 'Rumah';
      } else if (lower.contains('trans') || lower.contains('bensin')) {
        shortName = 'Transportasi';
      } else {
        shortName = entry.key;
      }

      return CategoryExpenseItem(
        categoryName: shortName,
        amount: entry.value,
        iconType: iconType,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items.take(3).toList();
  }
}
