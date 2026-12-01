class UserModel {
  const UserModel({
    this.id = 0,
    required this.fullName,
    required this.email,
    this.passwordHash = '',
    this.profileMode = 'Personal',
    this.dependentsCount = 0,
    this.monthlyIncome = 0,
    this.additionalIncome = 0,
    this.budgetPeriod = 'Bulanan',
    this.isCompletedOnboarding = false,
  });

  final int id;
  final String fullName;
  final String email;
  final String passwordHash;
  final String profileMode; // 'Personal' | 'Family'
  final int dependentsCount;
  final int monthlyIncome;
  final int additionalIncome;
  final String budgetPeriod;
  final bool isCompletedOnboarding;

  bool get isFamilyMode => profileMode == 'Family';

  UserModel copyWith({
    int? id,
    String? fullName,
    String? email,
    String? passwordHash,
    String? profileMode,
    int? dependentsCount,
    int? monthlyIncome,
    int? additionalIncome,
    String? budgetPeriod,
    bool? isCompletedOnboarding,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      profileMode: profileMode ?? this.profileMode,
      dependentsCount: dependentsCount ?? this.dependentsCount,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      additionalIncome: additionalIncome ?? this.additionalIncome,
      budgetPeriod: budgetPeriod ?? this.budgetPeriod,
      isCompletedOnboarding: isCompletedOnboarding ?? this.isCompletedOnboarding,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id > 0) 'id': id,
      'fullName': fullName,
      'email': email,
      'passwordHash': passwordHash,
      'profileMode': profileMode,
      'dependentsCount': dependentsCount,
      'monthlyIncome': monthlyIncome,
      'additionalIncome': additionalIncome,
      'budgetPeriod': budgetPeriod,
      'isCompletedOnboarding': isCompletedOnboarding ? 1 : 0,
    };
  }

  factory UserModel.fromMap(Map<String, Object?> map) {
    return UserModel(
      id: (map['id'] as int?) ?? 0,
      fullName: (map['fullName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      passwordHash: (map['passwordHash'] as String?) ?? '',
      profileMode: (map['profileMode'] as String?) ?? 'Personal',
      dependentsCount: (map['dependentsCount'] as int?) ?? 0,
      monthlyIncome: (map['monthlyIncome'] as int?) ?? 0,
      additionalIncome: (map['additionalIncome'] as int?) ?? 0,
      budgetPeriod: (map['budgetPeriod'] as String?) ?? 'Bulanan',
      isCompletedOnboarding: ((map['isCompletedOnboarding'] as int?) ?? 0) == 1,
    );
  }
}
