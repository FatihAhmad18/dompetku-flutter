class TransactionModel {
  const TransactionModel({
    this.id = 0,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.dateMillis,
    required this.monthYearKey,
    this.notes = '',
  });

  final int id;
  final String title;
  final int amount;
  final String type; // 'Income' | 'Expense'
  final int categoryId;
  final String categoryName;
  final int dateMillis;
  final String monthYearKey; // 'yyyy-MM'
  final String notes;

  bool get isIncome => type == 'Income';
  bool get isExpense => type == 'Expense';

  TransactionModel copyWith({
    int? id,
    String? title,
    int? amount,
    String? type,
    int? categoryId,
    String? categoryName,
    int? dateMillis,
    String? monthYearKey,
    String? notes,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      dateMillis: dateMillis ?? this.dateMillis,
      monthYearKey: monthYearKey ?? this.monthYearKey,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id > 0) 'id': id,
      'title': title,
      'amount': amount,
      'type': type,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'dateMillis': dateMillis,
      'monthYearKey': monthYearKey,
      'notes': notes,
    };
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: (map['id'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      amount: (map['amount'] as int?) ?? 0,
      type: (map['type'] as String?) ?? 'Expense',
      categoryId: (map['categoryId'] as int?) ?? 0,
      categoryName: (map['categoryName'] as String?) ?? '',
      dateMillis: (map['dateMillis'] as int?) ?? 0,
      monthYearKey: (map['monthYearKey'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
    );
  }
}
