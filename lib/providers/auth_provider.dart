import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/local/preferences_service.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/data/models/monthly_budget_model.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/models/user_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

enum AuthStatus { idle, loading, success, error }

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    FintechRepository? repository,
    PreferencesService? prefsService,
    this.onDataChanged,
  })  : _repository = repository ?? FintechRepository(),
        _prefsService = prefsService ?? PreferencesService();

  final FintechRepository _repository;
  final PreferencesService _prefsService;
  final VoidCallback? onDataChanged;

  AuthStatus _status = AuthStatus.idle;
  String? _errorMessage;
  UserModel? _currentUser;
  List<CategoryModel> _categories = const [];
  bool _isInitialized = false;

  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  UserModel? get currentUser => _currentUser;
  List<CategoryModel> get categories => _categories;
  bool get isInitialized => _isInitialized;
  bool get hasCompletedOnboarding =>
      _currentUser?.isCompletedOnboarding ?? false;

  Future<void> initialize() async {
    await _repository.seedSampleDataIfEmpty();
    await reload();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> reload() async {
    _currentUser = await _repository.getUser();
    _categories = await _repository.getAllCategories();
    notifyListeners();
  }

  Future<bool> saveInitialSetup({
    required String name,
    required int income,
    required Set<int> selectedCategoryIds,
    required bool isAutomaticAllocation,
    Map<int, int> customAllocations = const {},
    bool isFamilyMode = false,
  }) async {
    if (income <= 0) {
      _status = AuthStatus.error;
      _errorMessage = 'Masukkan nominal pendapatan lebih dari Rp 0';
      notifyListeners();
      return false;
    }

    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final trimmedName = name.trim().isEmpty ? 'Pengguna DompetKu' : name.trim();
      final profileMode = isFamilyMode ? 'Family' : 'Personal';

      final existingUser = await _repository.getUser();
      final userToSave = (existingUser ??
              UserModel(
                fullName: trimmedName,
                email: 'pengguna@dompetku.local',
              ))
          .copyWith(
        fullName: trimmedName,
        profileMode: profileMode,
        monthlyIncome: income,
        isCompletedOnboarding: true,
      );

      final userId = userToSave.id == 0
          ? await _repository.insertUser(userToSave)
          : await _updateAndReturnId(userToSave);

      await _prefsService.saveSession(
        userId: userId,
        name: trimmedName,
        email: 'pengguna@dompetku.local',
      );

      final monthKey = AppDateUtils.getCurrentMonthYearKey();
      await _repository.saveMonthlyBudget(
        MonthlyBudgetModel(
          monthYearKey: monthKey,
          totalIncome: income,
          isDynamicDailyLimit: true,
          fixedDailyLimit: income ~/ 30,
        ),
      );

      final allCats = await _repository.getAllCategories();
      if (allCats.isNotEmpty) {
        final economicAllocations =
            FinancialAllocationEngine.allocateSelectedCategories(
          allCategories: allCats,
          selectedCategoryIds: selectedCategoryIds,
          totalAmount: income,
          profileMode: profileMode,
          monthYearKey: monthKey,
        );

        final allocations = isAutomaticAllocation
            ? economicAllocations
            : economicAllocations.map((alloc) {
                if (!selectedCategoryIds.contains(alloc.categoryId)) {
                  return alloc.copyWith(allocatedAmount: 0);
                }
                final manualAmount = customAllocations[alloc.categoryId];
                return alloc.copyWith(
                  allocatedAmount: manualAmount ?? alloc.allocatedAmount,
                );
              }).toList();

        await _repository.saveAllocations(allocations);
      }

      final currentTx = await _repository.getTransactionsForMonth(monthKey);
      if (!currentTx.any((tx) => tx.isIncome)) {
        await _repository.insertTransaction(
          TransactionModel(
            title: 'Pendapatan Bulanan',
            amount: income,
            type: 'Income',
            categoryId: 0,
            categoryName: 'Pemasukan',
            dateMillis: DateTime.now().millisecondsSinceEpoch,
            monthYearKey: monthKey,
            notes: 'Pendapatan awal bulanan',
          ),
        );
      }

      await reload();
      _status = AuthStatus.success;
      notifyListeners();
      onDataChanged?.call();
      return true;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = 'Gagal menyimpan pengaturan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<int> _updateAndReturnId(UserModel user) async {
    await _repository.updateUser(user);
    return user.id;
  }

  void clearStatus() {
    _status = AuthStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }
}
