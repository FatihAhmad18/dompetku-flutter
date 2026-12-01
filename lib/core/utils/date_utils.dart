/// Utilitas tanggal berbahasa Indonesia yang aman dipakai di UI maupun unit test.
class AppDateUtils {
  AppDateUtils._();

  static const List<String> _shortMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  static const List<String> _fullMonths = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  static String getCurrentMonthYearKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
  }

  static String getMonthYearKeyFromMillis(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return getCurrentMonthYearKey(dt);
  }

  static String formatDate(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final day = dt.day.toString().padLeft(2, '0');
    return '$day ${_shortMonths[dt.month - 1]} ${dt.year}';
  }

  static String formatShortDate(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final day = dt.day.toString().padLeft(2, '0');
    return '$day ${_shortMonths[dt.month - 1]}';
  }

  static String formatMonthYearKey(String monthYearKey) {
    final parts = monthYearKey.split('-');
    if (parts.length != 2) return monthYearKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return monthYearKey;
    }
    return '${_fullMonths[month - 1]} $year';
  }

  static String getPreviousMonthKey(String monthYearKey) {
    final parts = monthYearKey.split('-');
    if (parts.length != 2) return monthYearKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return monthYearKey;
    final prev = DateTime(year, month - 1, 1);
    return getCurrentMonthYearKey(prev);
  }

  static String getNextMonthKey(String monthYearKey) {
    final parts = monthYearKey.split('-');
    if (parts.length != 2) return monthYearKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return monthYearKey;
    final next = DateTime(year, month + 1, 1);
    return getCurrentMonthYearKey(next);
  }

  static bool isCurrentMonth(String monthYearKey, [DateTime? now]) {
    return monthYearKey == getCurrentMonthYearKey(now);
  }

  static bool isPastMonth(String monthYearKey, [DateTime? now]) {
    return monthYearKey.compareTo(getCurrentMonthYearKey(now)) < 0;
  }

  static int getRemainingDaysInMonth([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final totalDays = DateTime(dt.year, dt.month + 1, 0).day;
    final remaining = totalDays - dt.day + 1;
    return remaining < 1 ? 1 : remaining;
  }

  static int getRemainingDaysForMonthKey(String monthYearKey, [DateTime? now]) {
    final currentKey = getCurrentMonthYearKey(now);
    if (monthYearKey == currentKey) {
      return getRemainingDaysInMonth(now);
    }
    if (monthYearKey.compareTo(currentKey) < 0) {
      return 0;
    }
    final parts = monthYearKey.split('-');
    if (parts.length != 2) return 30;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return 30;
    return DateTime(year, month + 1, 0).day;
  }

  static bool isDateToday(int epochMillis, [DateTime? now]) {
    final current = now ?? DateTime.now();
    final target = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return current.year == target.year &&
        current.month == target.month &&
        current.day == target.day;
  }

  static String getNaturalGreeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour >= 4 && hour <= 10) return 'pagi';
    if (hour >= 11 && hour <= 14) return 'siang';
    if (hour >= 15 && hour <= 18) return 'sore';
    return 'malam';
  }

  static (int startMillis, int endMillis) getThisWeekRange([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final monday = DateTime(dt.year, dt.month, dt.day - (dt.weekday - 1));
    final sundayEnd =
        DateTime(monday.year, monday.month, monday.day + 6, 23, 59, 59, 999);
    return (monday.millisecondsSinceEpoch, sundayEnd.millisecondsSinceEpoch);
  }

  static (int startMillis, int endMillis) getThisMonthRange([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final start = DateTime(dt.year, dt.month, 1);
    final lastDay = DateTime(dt.year, dt.month + 1, 0).day;
    final end = DateTime(dt.year, dt.month, lastDay, 23, 59, 59, 999);
    return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
  }

  static (int startMillis, int endMillis) getLastMonthRange([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final start = DateTime(dt.year, dt.month - 1, 1);
    final lastDay = DateTime(start.year, start.month + 1, 0).day;
    final end = DateTime(start.year, start.month, lastDay, 23, 59, 59, 999);
    return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
  }

  static (int startMillis, int endMillis) getThisYearRange([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final start = DateTime(dt.year, 1, 1);
    final end = DateTime(dt.year, 12, 31, 23, 59, 59, 999);
    return (start.millisecondsSinceEpoch, end.millisecondsSinceEpoch);
  }

  static (int startMillis, int endMillis) getPreviousPeriodRange(
    int startMillis,
    int endMillis,
  ) {
    final rawDuration = endMillis - startMillis;
    final duration = rawDuration < 86400000 ? 86400000 : rawDuration;
    final prevEnd = startMillis - 1;
    final prevStart = prevEnd - duration;
    return (prevStart, prevEnd);
  }
}
