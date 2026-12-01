class BudgetAllocationModel {
  const BudgetAllocationModel({
    this.id = 0,
    required this.monthYearKey,
    required this.categoryId,
    required this.categoryName,
    required this.allocatedAmount,
  });

  final int id;
  final String monthYearKey;
  final int categoryId;
  final String categoryName;
  final int allocatedAmount;

  BudgetAllocationModel copyWith({
    int? id,
    String? monthYearKey,
    int? categoryId,
    String? categoryName,
    int? allocatedAmount,
  }) {
    return BudgetAllocationModel(
      id: id ?? this.id,
      monthYearKey: monthYearKey ?? this.monthYearKey,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      allocatedAmount: allocatedAmount ?? this.allocatedAmount,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id > 0) 'id': id,
      'monthYearKey': monthYearKey,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'allocatedAmount': allocatedAmount,
    };
  }

  factory BudgetAllocationModel.fromMap(Map<String, Object?> map) {
    return BudgetAllocationModel(
      id: (map['id'] as int?) ?? 0,
      monthYearKey: (map['monthYearKey'] as String?) ?? '',
      categoryId: (map['categoryId'] as int?) ?? 0,
      categoryName: (map['categoryName'] as String?) ?? '',
      allocatedAmount: (map['allocatedAmount'] as int?) ?? 0,
    );
  }
}
