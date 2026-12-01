import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/models/budget_allocation_model.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/data/models/monthly_budget_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

class CategoryBudgetItem {
  const CategoryBudgetItem({
    required this.category,
    required this.allocatedAmount,
    required this.spentAmount,
  });

  final CategoryModel category;
  final int allocatedAmount;
  final int spentAmount;

  int get remainingAmount => allocatedAmount - spentAmount;

  double get percentage {
    if (allocatedAmount > 0) {
      return (spentAmount / allocatedAmount) * 100.0;
    }
    return spentAmount > 0 ? 100.0 : 0.0;
  }

  bool get isOverLimit => spentAmount > allocatedAmount && allocatedAmount > 0;
  bool get isNearLimit => percentage >= 80.0 && spentAmount <= allocatedAmount;
}

class BudgetProvider extends ChangeNotifier {
  BudgetProvider({
    FintechRepository? repository,
    this.onDataChanged,
  }) : _repository = repository ?? FintechRepository();

  final FintechRepository _repository;
  VoidCallback? onDataChanged;

  String _selectedMonthKey = AppDateUtils.getCurrentMonthYearKey();
  bool _isFamilyMode = false;
  int _totalIncome = 0;
  int _totalAllocated = 0;
  int _totalExpenses = 0;
  bool _isDynamicDailyLimit = true;
  int _fixedDailyLimit = 0;
  int _dailyLimit = 0;
  int _spentToday = 0;
  int _remainingDays = 1;
  bool _isBudgetConfigured = false;
  bool _isDailyLimitConfigured = false;
  List<CategoryBudgetItem> _items = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _message;
  String? _errorMessage;

  String get selectedMonthKey => _selectedMonthKey;
  String get monthName => AppDateUtils.formatMonthYearKey(_selectedMonthKey);
  bool get isCurrentMonth => AppDateUtils.isCurrentMonth(_selectedMonthKey);
  bool get isPastMonth => AppDateUtils.isPastMonth(_selectedMonthKey);
  bool get isFamilyMode => _isFamilyMode;
  int get totalIncome => _totalIncome;
  int get totalAllocated => _totalAllocated;
  int get totalExpenses => _totalExpenses;
  int get remainingBudget => _totalAllocated - _totalExpenses;
  double get percentageUsed =>
      _totalAllocated > 0 ? (_totalExpenses / _totalAllocated) * 100.0 : 0.0;
  bool get isOverBudget =>
      _totalExpenses > _totalAllocated && _totalAllocated > 0;
  bool get isNearLimit => percentageUsed >= 80.0 && !isOverBudget;
  bool get isDeficit => _totalAllocated > _totalIncome && _totalIncome > 0;
  bool get isDynamicDailyLimit => _isDynamicDailyLimit;
  int get fixedDailyLimit => _fixedDailyLimit;
  bool get isBudgetConfigured => _isBudgetConfigured;
  bool get isDailyLimitConfigured => _isDailyLimitConfigured;
  int get dailyLimit => _dailyLimit;
  int get spentToday => _spentToday;
  int get remainingDailyLimit => _dailyLimit - _spentToday;
  bool get isOverDailyLimit =>
      _isDailyLimitConfigured && _dailyLimit > 0 && _spentToday > _dailyLimit;
  int get remainingDays => _remainingDays;
  List<CategoryBudgetItem> get items => _items;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get message => _message;
  String? get errorMessage => _errorMessage;

  Future<void> loadBudget() async {
    _isLoading = true;
    notifyListeners();

    try {
      final monthlyBudget = await _repository.getMonthlyBudget(_selectedMonthKey);
      final categories = await _repository.getAllCategories();
      final allocations =
          await _repository.getAllocationsForMonth(_selectedMonthKey);
      final transactions =
          await _repository.getTransactionsForMonth(_selectedMonthKey);
      final user = await _repository.getUser();

      _isFamilyMode = user?.isFamilyMode ?? false;
      _totalIncome = (user?.monthlyIncome ?? 0) + (user?.additionalIncome ?? 0);

      final allocMap = {for (final a in allocations) a.categoryId: a};

      _items = categories.map((cat) {
        final alloc = allocMap[cat.id]?.allocatedAmount ?? 0;
        final spent = transactions
            .where((tx) => tx.isExpense && tx.categoryId == cat.id)
            .fold<int>(0, (sum, tx) => sum + tx.amount);
        return CategoryBudgetItem(
          category: cat,
          allocatedAmount: alloc,
          spentAmount: spent,
        );
      }).toList();

      _isBudgetConfigured =
          allocations.isNotEmpty && allocations.any((a) => a.allocatedAmount > 0);
      _totalAllocated =
          _items.fold<int>(0, (sum, item) => sum + item.allocatedAmount);
      _totalExpenses = transactions
          .where((tx) => tx.isExpense)
          .fold<int>(0, (sum, tx) => sum + tx.amount);

      _isDynamicDailyLimit = monthlyBudget?.isDynamicDailyLimit ?? true;
      _fixedDailyLimit = monthlyBudget?.fixedDailyLimit ?? 0;
      _remainingDays = AppDateUtils.getRemainingDaysForMonthKey(_selectedMonthKey);

      if (_isDynamicDailyLimit) {
        _isDailyLimitConfigured = _isBudgetConfigured && _totalAllocated > 0;
        if (isCurrentMonth && _totalAllocated > 0 && _remainingDays > 0) {
          final rem = remainingBudget < 0 ? 0 : remainingBudget;
          _dailyLimit = rem ~/ _remainingDays;
        } else {
          _dailyLimit = 0;
        }
      } else {
        _isDailyLimitConfigured = _fixedDailyLimit > 0;
        _dailyLimit = _fixedDailyLimit;
      }

      _spentToday = isCurrentMonth
          ? transactions
              .where((tx) => tx.isExpense && AppDateUtils.isDateToday(tx.dateMillis))
              .fold<int>(0, (sum, tx) => sum + tx.amount)
          : 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectPreviousMonth() async {
    _selectedMonthKey = AppDateUtils.getPreviousMonthKey(_selectedMonthKey);
    await loadBudget();
  }

  Future<void> selectNextMonth() async {
    _selectedMonthKey = AppDateUtils.getNextMonthKey(_selectedMonthKey);
    await loadBudget();
  }

  Future<void> selectCurrentMonth() async {
    _selectedMonthKey = AppDateUtils.getCurrentMonthYearKey();
    await loadBudget();
  }

  void clearMessages() {
    _message = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> createOrUpdateMonthlyBudget(int totalAmount) async {
    if (totalAmount <= 0) {
      _errorMessage = 'Total anggaran harus lebih besar dari Rp 0';
      notifyListeners();
      return false;
    }
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final existingBudget = await _repository.getMonthlyBudget(_selectedMonthKey);
      await _repository.saveMonthlyBudget(
        MonthlyBudgetModel(
          monthYearKey: _selectedMonthKey,
          totalIncome: totalAmount,
          isDynamicDailyLimit: existingBudget?.isDynamicDailyLimit ?? true,
          fixedDailyLimit: existingBudget?.fixedDailyLimit ?? 0,
        ),
      );

      final categories = await _repository.getAllCategories();
      if (categories.isNotEmpty) {
        final user = await _repository.getUser();
        final existingAllocations =
            await _repository.getAllocationsForMonth(_selectedMonthKey);
        final newAllocations = FinancialAllocationEngine.allocateActiveCategories(
          allCategories: categories,
          existingAllocations: existingAllocations,
          totalAmount: totalAmount,
          profileMode: user?.profileMode,
          monthYearKey: _selectedMonthKey,
        );
        await _repository.saveAllocations(newAllocations);
      }

      _message = 'Anggaran bulan $monthName berhasil disimpan';
      await loadBudget();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan anggaran: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> applySmartAllocation() async {
    final baseIncome = _totalAllocated > 0 ? _totalAllocated : _totalIncome;
    if (baseIncome <= 0) {
      _errorMessage = 'Atur nominal anggaran atau pendapatan terlebih dahulu';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _repository.getUser();
      final strategy =
          FinancialAllocationEngine.strategyForProfileMode(user?.profileMode);
      final categories = await _repository.getAllCategories();

      if (categories.isNotEmpty) {
        final existingAllocations =
            await _repository.getAllocationsForMonth(_selectedMonthKey);
        final newAllocations = FinancialAllocationEngine.allocateActiveCategories(
          allCategories: categories,
          existingAllocations: existingAllocations,
          totalAmount: baseIncome,
          profileMode: user?.profileMode,
          monthYearKey: _selectedMonthKey,
        );
        await _repository.saveAllocations(newAllocations);

        final existingBudget =
            await _repository.getMonthlyBudget(_selectedMonthKey);
        await _repository.saveMonthlyBudget(
          MonthlyBudgetModel(
            monthYearKey: _selectedMonthKey,
            totalIncome: baseIncome,
            isDynamicDailyLimit: existingBudget?.isDynamicDailyLimit ?? true,
            fixedDailyLimit: existingBudget?.fixedDailyLimit ?? (baseIncome ~/ 30),
          ),
        );
      }

      _message = 'Rumus ekonomi (${strategy.title}) berhasil diterapkan!';
      await loadBudget();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menerapkan alokasi: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateCategoryAllocation({
    required int categoryId,
    required String categoryName,
    required int amount,
  }) async {
    if (amount < 0) {
      _errorMessage = 'Nominal alokasi anggaran tidak boleh negatif';
      notifyListeners();
      return false;
    }
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.saveAllocation(
        BudgetAllocationModel(
          monthYearKey: _selectedMonthKey,
          categoryId: categoryId,
          categoryName: categoryName,
          allocatedAmount: amount,
        ),
      );
      _message = 'Alokasi anggaran $categoryName berhasil diperbarui';
      await loadBudget();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memperbarui alokasi: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> toggleDailyLimitMode(bool isDynamic) async {
    final existing = await _repository.getMonthlyBudget(_selectedMonthKey);
    await _repository.saveMonthlyBudget(
      MonthlyBudgetModel(
        monthYearKey: _selectedMonthKey,
        totalIncome: existing?.totalIncome ?? 0,
        isDynamicDailyLimit: isDynamic,
        fixedDailyLimit: existing?.fixedDailyLimit ?? 0,
      ),
    );
    await loadBudget();
    onDataChanged?.call();
  }

  Future<bool> setFixedDailyLimit(int amount) async {
    if (amount <= 0) {
      _errorMessage = 'Limit harian harus lebih besar dari Rp 0';
      notifyListeners();
      return false;
    }

    final existing = await _repository.getMonthlyBudget(_selectedMonthKey);
    await _repository.saveMonthlyBudget(
      MonthlyBudgetModel(
        monthYearKey: _selectedMonthKey,
        totalIncome: existing?.totalIncome ?? 0,
        isDynamicDailyLimit: false,
        fixedDailyLimit: amount,
      ),
    );
    _message = 'Limit harian tetap berhasil diatur';
    await loadBudget();
    onDataChanged?.call();
    return true;
  }

  Future<bool> addCustomCategory({
    required String name,
    required String priority,
    required int budgetAmount,
  }) async {
    if (name.trim().isEmpty) {
      _errorMessage = 'Nama kategori tidak boleh kosong';
      notifyListeners();
      return false;
    }
    if (budgetAmount < 0) {
      _errorMessage = 'Anggaran kategori tidak boleh negatif';
      notifyListeners();
      return false;
    }

    try {
      final trimmed = name.trim();
      final catId = await _repository.insertCategory(
        CategoryModel(
          name: trimmed,
          iconName: 'Category',
          isCustom: true,
          priority: priority,
          defaultBudgetAmount: budgetAmount,
        ),
      );
      await _repository.saveAllocation(
        BudgetAllocationModel(
          monthYearKey: _selectedMonthKey,
          categoryId: catId,
          categoryName: trimmed,
          allocatedAmount: budgetAmount,
        ),
      );
      _message = "Kategori '$trimmed' berhasil ditambahkan";
      await loadBudget();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menambahkan kategori: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteCategory(CategoryModel category) async {
    await _repository.deleteCategory(category.id);
    await _repository.deleteAllocation(_selectedMonthKey, category.id);
    _message = "Kategori '${category.name}' berhasil dihapus";
    await loadBudget();
    onDataChanged?.call();
  }
}
