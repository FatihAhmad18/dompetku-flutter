class SavingGoalModel {
  const SavingGoalModel({
    this.id = 0,
    required this.title,
    required this.targetAmount,
    this.currentAmount = 0,
    required this.targetDate,
  });

  final int id;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final String targetDate;

  SavingGoalModel copyWith({
    int? id,
    String? title,
    int? targetAmount,
    int? currentAmount,
    String? targetDate,
  }) {
    return SavingGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id > 0) 'id': id,
      'title': title,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'targetDate': targetDate,
    };
  }

  factory SavingGoalModel.fromMap(Map<String, Object?> map) {
    return SavingGoalModel(
      id: (map['id'] as int?) ?? 0,
      title: (map['title'] as String?) ?? '',
      targetAmount: (map['targetAmount'] as int?) ?? 0,
      currentAmount: (map['currentAmount'] as int?) ?? 0,
      targetDate: (map['targetDate'] as String?) ?? '',
    );
  }
}
