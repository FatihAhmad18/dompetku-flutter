class CategoryModel {
  const CategoryModel({
    this.id = 0,
    required this.name,
    required this.iconName,
    this.isCustom = false,
    this.priority = 'Essential',
    this.defaultBudgetAmount = 0,
  });

  final int id;
  final String name;
  final String iconName;
  final bool isCustom;
  final String priority; // 'Essential' | 'Secondary' | 'Discretionary'
  final int defaultBudgetAmount;

  CategoryModel copyWith({
    int? id,
    String? name,
    String? iconName,
    bool? isCustom,
    String? priority,
    int? defaultBudgetAmount,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      isCustom: isCustom ?? this.isCustom,
      priority: priority ?? this.priority,
      defaultBudgetAmount: defaultBudgetAmount ?? this.defaultBudgetAmount,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id > 0) 'id': id,
      'name': name,
      'iconName': iconName,
      'isCustom': isCustom ? 1 : 0,
      'priority': priority,
      'defaultBudgetAmount': defaultBudgetAmount,
    };
  }

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: (map['id'] as int?) ?? 0,
      name: (map['name'] as String?) ?? '',
      iconName: (map['iconName'] as String?) ?? 'Category',
      isCustom: ((map['isCustom'] as int?) ?? 0) == 1,
      priority: (map['priority'] as String?) ?? 'Essential',
      defaultBudgetAmount: (map['defaultBudgetAmount'] as int?) ?? 0,
    );
  }
}
