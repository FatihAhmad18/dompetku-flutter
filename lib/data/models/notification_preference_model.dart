class NotificationPreferenceModel {
  const NotificationPreferenceModel({
    this.id = 1,
    this.budgetAlertEnabled = true,
    this.overspendingAlertEnabled = true,
    this.dailyReminderEnabled = true,
  });

  final int id;
  final bool budgetAlertEnabled;
  final bool overspendingAlertEnabled;
  final bool dailyReminderEnabled;

  NotificationPreferenceModel copyWith({
    int? id,
    bool? budgetAlertEnabled,
    bool? overspendingAlertEnabled,
    bool? dailyReminderEnabled,
  }) {
    return NotificationPreferenceModel(
      id: id ?? this.id,
      budgetAlertEnabled: budgetAlertEnabled ?? this.budgetAlertEnabled,
      overspendingAlertEnabled:
          overspendingAlertEnabled ?? this.overspendingAlertEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'budgetAlertEnabled': budgetAlertEnabled ? 1 : 0,
      'overspendingAlertEnabled': overspendingAlertEnabled ? 1 : 0,
      'dailyReminderEnabled': dailyReminderEnabled ? 1 : 0,
    };
  }

  factory NotificationPreferenceModel.fromMap(Map<String, Object?> map) {
    return NotificationPreferenceModel(
      id: (map['id'] as int?) ?? 1,
      budgetAlertEnabled: ((map['budgetAlertEnabled'] as int?) ?? 1) == 1,
      overspendingAlertEnabled:
          ((map['overspendingAlertEnabled'] as int?) ?? 1) == 1,
      dailyReminderEnabled: ((map['dailyReminderEnabled'] as int?) ?? 1) == 1,
    );
  }
}
