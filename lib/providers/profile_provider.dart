import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/local/preferences_service.dart';
import 'package:dompetku/data/models/monthly_budget_model.dart';
import 'package:dompetku/data/models/notification_preference_model.dart';
import 'package:dompetku/data/models/saving_goal_model.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/models/user_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    FintechRepository? repository,
    PreferencesService? prefsService,
    this.onDataChanged,
  })  : _repository = repository ?? FintechRepository(),
        _prefsService = prefsService ?? PreferencesService();

  final FintechRepository _repository;
  final PreferencesService _prefsService;
  VoidCallback? onDataChanged;

  UserModel? _user;
  NotificationPreferenceModel _notificationPrefs =
      const NotificationPreferenceModel();
  List<SavingGoalModel> _savingGoals = const [];
  bool _isLoading = false;

  UserModel? get user => _user;
  NotificationPreferenceModel get notificationPrefs => _notificationPrefs;
  List<SavingGoalModel> get savingGoals => _savingGoals;
  bool get isLoading => _isLoading;
  bool get isFamilyMode => _user?.isFamilyMode ?? false;

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      _user = await _repository.getUser();
      _notificationPrefs = await _repository.getNotificationPreferences() ??
          const NotificationPreferenceModel();
      _savingGoals = await _repository.getAllGoals();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUserProfile({
    required String name,
    required int income,
    bool redistributeBudget = true,
  }) async {
    final current = _user;
    if (current == null) return;

    final cleanIncome = income < 0 ? 0 : income;
    final cleanName = name.trim().isEmpty ? current.fullName : name.trim();
    final updated = current.copyWith(
      fullName: cleanName,
      monthlyIncome: cleanIncome,
      additionalIncome: 0,
      dependentsCount: 0,
    );
    await _repository.updateUser(updated);

    final monthKey = AppDateUtils.getCurrentMonthYearKey();
    final existingBudget = await _repository.getMonthlyBudget(monthKey);
    await _repository.saveMonthlyBudget(
      MonthlyBudgetModel(
        monthYearKey: monthKey,
        totalIncome: cleanIncome,
        isDynamicDailyLimit: existingBudget?.isDynamicDailyLimit ?? true,
        fixedDailyLimit: existingBudget?.fixedDailyLimit ?? (cleanIncome ~/ 30),
      ),
    );

    final monthTx = await _repository.getTransactionsForMonth(monthKey);
    TransactionModel? monthlyIncomeTx;
    for (final tx in monthTx) {
      if (tx.isIncome && tx.title == 'Pendapatan Bulanan') {
        monthlyIncomeTx = tx;
        break;
      }
    }

    if (monthlyIncomeTx != null) {
      await _repository.updateTransaction(
        monthlyIncomeTx.copyWith(amount: cleanIncome),
      );
    } else if (!monthTx.any((t) => t.isIncome) && cleanIncome > 0) {
      await _repository.insertTransaction(
        TransactionModel(
          title: 'Pendapatan Bulanan',
          amount: cleanIncome,
          type: 'Income',
          categoryId: 0,
          categoryName: 'Pemasukan',
          dateMillis: DateTime.now().millisecondsSinceEpoch,
          monthYearKey: monthKey,
          notes: 'Pendapatan awal bulanan',
        ),
      );
    }

    if (redistributeBudget && cleanIncome > 0) {
      final allCats = await _repository.getAllCategories();
      if (allCats.isNotEmpty) {
        final existingAllocations =
            await _repository.getAllocationsForMonth(monthKey);
        final updatedAllocations =
            FinancialAllocationEngine.allocateActiveCategories(
          allCategories: allCats,
          existingAllocations: existingAllocations,
          totalAmount: cleanIncome,
          profileMode: updated.profileMode,
          monthYearKey: monthKey,
        );
        await _repository.saveAllocations(updatedAllocations);
      }
    }

    await loadProfile();
    onDataChanged?.call();
  }

  Future<void> setProfileMode(bool isFamily) async {
    final current = _user;
    if (current == null) return;
    final newMode = isFamily ? 'Family' : 'Personal';
    if (current.profileMode == newMode) return;

    await _repository.updateUser(current.copyWith(profileMode: newMode));

    final monthKey = AppDateUtils.getCurrentMonthYearKey();
    final monthlyBudget = await _repository.getMonthlyBudget(monthKey);
    final existingAllocations =
        await _repository.getAllocationsForMonth(monthKey);
    final allocatedSum = existingAllocations.fold<int>(
      0,
      (sum, item) => sum + item.allocatedAmount,
    );
    final totalBudget = allocatedSum > 0
        ? allocatedSum
        : ((monthlyBudget?.totalIncome ?? 0) > 0
            ? monthlyBudget!.totalIncome
            : current.monthlyIncome);

    if (totalBudget > 0) {
      final allCats = await _repository.getAllCategories();
      if (allCats.isNotEmpty) {
        final updatedAllocations =
            FinancialAllocationEngine.allocateActiveCategories(
          allCategories: allCats,
          existingAllocations: existingAllocations,
          totalAmount: totalBudget,
          profileMode: newMode,
          monthYearKey: monthKey,
        );
        await _repository.saveAllocations(updatedAllocations);
      }
    }

    await loadProfile();
    onDataChanged?.call();
  }

  Future<void> toggleNotificationBudget(bool enabled) async {
    await _repository.saveNotificationPreferences(
      _notificationPrefs.copyWith(budgetAlertEnabled: enabled),
    );
    await loadProfile();
  }

  Future<void> toggleNotificationOverspending(bool enabled) async {
    await _repository.saveNotificationPreferences(
      _notificationPrefs.copyWith(overspendingAlertEnabled: enabled),
    );
    await loadProfile();
  }

  Future<void> toggleNotificationDailyReminder(bool enabled) async {
    await _repository.saveNotificationPreferences(
      _notificationPrefs.copyWith(dailyReminderEnabled: enabled),
    );
    await loadProfile();
  }

  Future<void> addSavingGoal({
    required String title,
    required int targetAmount,
    int currentAmount = 0,
    required String targetDate,
  }) async {
    if (title.trim().isEmpty || targetAmount <= 0) return;
    await _repository.insertGoal(
      SavingGoalModel(
        title: title.trim(),
        targetAmount: targetAmount,
        currentAmount: currentAmount,
        targetDate: targetDate.trim().isEmpty ? '2026-12-31' : targetDate.trim(),
      ),
    );
    await loadProfile();
  }

  Future<void> topUpSavingGoal(SavingGoalModel goal, int addAmount) async {
    if (addAmount <= 0) return;
    final nextAmount = goal.currentAmount + addAmount;
    await _repository.updateGoal(
      goal.copyWith(
        currentAmount:
            nextAmount > goal.targetAmount ? goal.targetAmount : nextAmount,
      ),
    );
    await loadProfile();
  }

  Future<void> deleteSavingGoal(SavingGoalModel goal) async {
    await _repository.deleteGoal(goal.id);
    await loadProfile();
  }

  Future<void> resetAllData() async {
    await _repository.wipeAllData();
    await _prefsService.clearSession();
    await loadProfile();
    onDataChanged?.call();
  }
}
