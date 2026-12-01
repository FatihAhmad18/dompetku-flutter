import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/data/models/monthly_budget_model.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

class TransactionProvider extends ChangeNotifier {
  TransactionProvider({
    FintechRepository? repository,
    this.onDataChanged,
  }) : _repository = repository ?? FintechRepository();

  final FintechRepository _repository;
  VoidCallback? onDataChanged;

  List<TransactionModel> _allTransactions = const [];
  List<CategoryModel> _categories = const [];
  bool _isFamilyMode = false;

  String _searchQuery = '';
  String _selectedFilterType = 'All'; // All | Income | Expense
  int _selectedCategoryId = -1; // -1 = Semua
  String _selectedDateRange = 'THIS_MONTH'; // ALL | THIS_MONTH | LAST_7_DAYS | LAST_30_DAYS
  String _selectedMemberFilter = 'Semua';

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  List<TransactionModel> get allTransactions => _allTransactions;
  List<CategoryModel> get categories => _categories;
  bool get isFamilyMode => _isFamilyMode;
  String get searchQuery => _searchQuery;
  String get selectedFilterType => _selectedFilterType;
  int get selectedCategoryId => _selectedCategoryId;
  String get selectedDateRange => _selectedDateRange;
  String get selectedMemberFilter => _selectedMemberFilter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  List<TransactionModel> get filteredTransactions {
    final now = DateTime.now().millisecondsSinceEpoch;
    final currentMonthKey = AppDateUtils.getCurrentMonthYearKey();
    final queryLower = _searchQuery.trim().toLowerCase();

    return _allTransactions.where((tx) {
      final matchesQuery = queryLower.isEmpty ||
          tx.title.toLowerCase().contains(queryLower) ||
          tx.notes.toLowerCase().contains(queryLower) ||
          tx.categoryName.toLowerCase().contains(queryLower);

      final matchesType = _selectedFilterType == 'All' ||
          tx.type.toLowerCase() == _selectedFilterType.toLowerCase();

      final matchesCategory =
          _selectedCategoryId == -1 || tx.categoryId == _selectedCategoryId;

      final matchesDate = switch (_selectedDateRange) {
        'THIS_MONTH' => tx.monthYearKey == currentMonthKey,
        'LAST_7_DAYS' => tx.dateMillis >= (now - 7 * 86400000),
        'LAST_30_DAYS' => tx.dateMillis >= (now - 30 * 86400000),
        _ => true,
      };

      final effectiveMember = tx.notes.trim().isEmpty ? 'Bersama' : tx.notes;
      final matchesMember = !_isFamilyMode ||
          _selectedMemberFilter == 'Semua' ||
          effectiveMember.toLowerCase() == _selectedMemberFilter.toLowerCase();

      return matchesQuery &&
          matchesType &&
          matchesCategory &&
          matchesDate &&
          matchesMember;
    }).toList();
  }

  int get totalIncome => filteredTransactions
      .where((t) => t.isIncome)
      .fold(0, (sum, t) => sum + t.amount);

  int get totalExpenses => filteredTransactions
      .where((t) => t.isExpense)
      .fold(0, (sum, t) => sum + t.amount);

  int get netBalance {
    final net = totalIncome - totalExpenses;
    return net < 0 ? 0 : net;
  }

  TransactionModel? findById(int id) {
    for (final tx in _allTransactions) {
      if (tx.id == id) return tx;
    }
    return null;
  }

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      _allTransactions = await _repository.getAllTransactions();
      _categories = await _repository.getAllCategories();
      final user = await _repository.getUser();
      _isFamilyMode = user?.isFamilyMode ?? false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterType(String type) {
    _selectedFilterType = type;
    notifyListeners();
  }

  void setCategoryFilter(int categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setDateRangeFilter(String range) {
    _selectedDateRange = range;
    notifyListeners();
  }

  void setMemberFilter(String member) {
    _selectedMemberFilter = member;
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> saveTransaction({
    int id = 0,
    required String title,
    required int amount,
    required String type,
    required int categoryId,
    required String categoryName,
    required int dateMillis,
    String notes = '',
  }) async {
    if (amount <= 0) {
      _errorMessage = 'Nominal transaksi harus lebih besar dari Rp 0';
      notifyListeners();
      return false;
    }
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final resolvedTitle = title.trim().isNotEmpty
          ? title.trim()
          : (categoryName.trim().isNotEmpty
              ? categoryName.trim()
              : (type == 'Income' ? 'Pemasukan' : 'Pengeluaran'));

      final existingTx = id > 0 ? await _repository.getTransactionById(id) : null;
      final monthKey = AppDateUtils.getMonthYearKeyFromMillis(dateMillis);

      final tx = TransactionModel(
        id: id,
        title: resolvedTitle,
        amount: amount,
        type: type,
        categoryId: categoryId,
        categoryName: categoryName,
        dateMillis: dateMillis,
        monthYearKey: monthKey,
        notes: notes.trim(),
      );

      if (id > 0) {
        await _repository.updateTransaction(tx);
        _successMessage = 'Transaksi berhasil diperbarui';
      } else {
        await _repository.insertTransaction(tx);
        _successMessage = 'Transaksi berhasil disimpan';
      }

      if (type == 'Income' || existingTx?.type == 'Income') {
        await _syncBudgetWithMonthIncome(monthKey);
        if (existingTx != null && existingTx.monthYearKey != monthKey) {
          await _syncBudgetWithMonthIncome(existingTx.monthYearKey);
        }
      }

      await loadTransactions();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan transaksi: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTransaction(TransactionModel tx) async {
    try {
      await _repository.deleteTransaction(tx.id);
      if (tx.isIncome) {
        await _syncBudgetWithMonthIncome(tx.monthYearKey);
      }
      _successMessage = 'Transaksi berhasil dihapus';
      await loadTransactions();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menghapus transaksi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> _syncBudgetWithMonthIncome(String monthKey) async {
    final monthTx = await _repository.getTransactionsForMonth(monthKey);
    final newTotalIncome =
        monthTx.where((t) => t.isIncome).fold<int>(0, (s, t) => s + t.amount);
    if (newTotalIncome <= 0) return;

    final existingBudget = await _repository.getMonthlyBudget(monthKey);
    await _repository.saveMonthlyBudget(
      MonthlyBudgetModel(
        monthYearKey: monthKey,
        totalIncome: newTotalIncome,
        isDynamicDailyLimit: existingBudget?.isDynamicDailyLimit ?? true,
        fixedDailyLimit: existingBudget?.fixedDailyLimit ?? (newTotalIncome ~/ 30),
      ),
    );

    final user = await _repository.getUser();
    if (monthKey == AppDateUtils.getCurrentMonthYearKey() && user != null) {
      await _repository.updateUser(user.copyWith(monthlyIncome: newTotalIncome));
    }

    final existingAllocations = await _repository.getAllocationsForMonth(monthKey);
    final allCats = await _repository.getAllCategories();
    if (allCats.isNotEmpty) {
      final updatedAllocations = FinancialAllocationEngine.allocateActiveCategories(
        allCategories: allCats,
        existingAllocations: existingAllocations,
        totalAmount: newTotalIncome,
        profileMode: user?.profileMode,
        monthYearKey: monthKey,
      );
      await _repository.saveAllocations(updatedAllocations);
    }
  }
}
