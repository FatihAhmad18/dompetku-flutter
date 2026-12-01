class MonthlyBudgetModel {
  const MonthlyBudgetModel({
    required this.monthYearKey,
    this.totalIncome = 0,
    this.isDynamicDailyLimit = true,
    this.fixedDailyLimit = 0,
  });

  final String monthYearKey;
  final int totalIncome;
  final bool isDynamicDailyLimit;
  final int fixedDailyLimit;

  MonthlyBudgetModel copyWith({
    String? monthYearKey,
    int? totalIncome,
    bool? isDynamicDailyLimit,
    int? fixedDailyLimit,
  }) {
    return MonthlyBudgetModel(
      monthYearKey: monthYearKey ?? this.monthYearKey,
      totalIncome: totalIncome ?? this.totalIncome,
      isDynamicDailyLimit: isDynamicDailyLimit ?? this.isDynamicDailyLimit,
      fixedDailyLimit: fixedDailyLimit ?? this.fixedDailyLimit,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'monthYearKey': monthYearKey,
      'totalIncome': totalIncome,
      'isDynamicDailyLimit': isDynamicDailyLimit ? 1 : 0,
      'fixedDailyLimit': fixedDailyLimit,
    };
  }

  factory MonthlyBudgetModel.fromMap(Map<String, Object?> map) {
    return MonthlyBudgetModel(
      monthYearKey: (map['monthYearKey'] as String?) ?? '',
      totalIncome: (map['totalIncome'] as int?) ?? 0,
      isDynamicDailyLimit: ((map['isDynamicDailyLimit'] as int?) ?? 1) == 1,
      fixedDailyLimit: (map['fixedDailyLimit'] as int?) ?? 0,
    );
  }
}
