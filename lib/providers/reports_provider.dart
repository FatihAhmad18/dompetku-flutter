import 'package:flutter/foundation.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/data/repositories/fintech_repository.dart';

enum ReportPeriod {
  thisWeek('Minggu Ini'),
  thisMonth('Bulan Ini'),
  lastMonth('Bulan Lalu'),
  thisYear('Tahun Ini');

  const ReportPeriod(this.displayName);
  final String displayName;
}

class TrendDataPoint {
  const TrendDataPoint({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final int income;
  final int expense;
}

class CategoryReportItem {
  const CategoryReportItem({
    required this.categoryName,
    required this.totalAmount,
    required this.percentage,
    required this.allocatedBudget,
    required this.previousAmount,
    this.growthPercent,
    this.isHighest = false,
  });

  final String categoryName;
  final int totalAmount;
  final double percentage;
  final int allocatedBudget;
  final int previousAmount;
  final double? growthPercent;
  final bool isHighest;
}

class FamilyMemberReportItem {
  const FamilyMemberReportItem({
    required this.memberName,
    required this.totalAmount,
    required this.percentage,
    required this.transactionCount,
  });

  final String memberName;
  final int totalAmount;
  final double percentage;
  final int transactionCount;
}

class ReportsProvider extends ChangeNotifier {
  ReportsProvider({FintechRepository? repository})
      : _repository = repository ?? FintechRepository();

  final FintechRepository _repository;

  ReportPeriod _period = ReportPeriod.thisMonth;
  String _periodLabel = AppDateUtils.formatMonthYearKey(
    AppDateUtils.getCurrentMonthYearKey(),
  );
  bool _isFamilyMode = false;
  int _totalIncome = 0;
  int _totalExpenses = 0;
  int _netSavings = 0;
  double _savingsRate = 0.0;
  double _budgetUsagePercent = 0.0;
  int _totalBudget = 0;
  double? _incomeGrowthPercent;
  double? _expenseGrowthPercent;
  List<CategoryReportItem> _categoryBreakdown = const [];
  List<FamilyMemberReportItem> _familyMemberBreakdown = const [];
  List<TrendDataPoint> _trendDataPoints = const [];
  List<String> _insights = const [];
  List<TransactionModel> _transactions = const [];
  bool _isLoading = false;

  ReportPeriod get period => _period;
  String get periodLabel => _periodLabel;
  bool get isFamilyMode => _isFamilyMode;
  int get totalIncome => _totalIncome;
  int get totalExpenses => _totalExpenses;
  int get netSavings => _netSavings;
  double get savingsRate => _savingsRate;
  double get budgetUsagePercent => _budgetUsagePercent;
  int get totalBudget => _totalBudget;
  double? get incomeGrowthPercent => _incomeGrowthPercent;
  double? get expenseGrowthPercent => _expenseGrowthPercent;
  List<CategoryReportItem> get categoryBreakdown => _categoryBreakdown;
  List<FamilyMemberReportItem> get familyMemberBreakdown =>
      _familyMemberBreakdown;
  List<TrendDataPoint> get trendDataPoints => _trendDataPoints;
  List<String> get insights => _insights;
  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;

  Future<void> setPeriod(ReportPeriod period) async {
    _period = period;
    await loadReports();
  }

  Future<void> loadReports() async {
    _isLoading = true;
    notifyListeners();

    try {
      final (startMillis, endMillis, prevStart, prevEnd, label) =
          _resolvePeriodConfig(_period);
      _periodLabel = label;

      final monthKey = AppDateUtils.getMonthYearKeyFromMillis(startMillis);
      final currentTx =
          await _repository.getTransactionsBetweenDates(startMillis, endMillis);
      final prevTx =
          await _repository.getTransactionsBetweenDates(prevStart, prevEnd);
      final allocations = await _repository.getAllocationsForMonth(monthKey);
      final user = await _repository.getUser();

      _transactions = currentTx;
      _isFamilyMode = user?.isFamilyMode ?? false;

      _totalIncome = currentTx
          .where((t) => t.isIncome)
          .fold<int>(0, (s, t) => s + t.amount);
      _totalExpenses = currentTx
          .where((t) => t.isExpense)
          .fold<int>(0, (s, t) => s + t.amount);
      _netSavings = _totalIncome - _totalExpenses;
      _savingsRate = _totalIncome > 0
          ? ((_netSavings / _totalIncome) * 100.0).clamp(-100.0, 100.0)
          : 0.0;

      final prevIncome = prevTx
          .where((t) => t.isIncome)
          .fold<int>(0, (s, t) => s + t.amount);
      final prevExpenses = prevTx
          .where((t) => t.isExpense)
          .fold<int>(0, (s, t) => s + t.amount);

      _incomeGrowthPercent = prevIncome > 0
          ? ((_totalIncome - prevIncome) / prevIncome) * 100.0
          : null;
      _expenseGrowthPercent = prevExpenses > 0
          ? ((_totalExpenses - prevExpenses) / prevExpenses) * 100.0
          : null;

      _totalBudget = allocations.fold<int>(0, (s, a) => s + a.allocatedAmount);
      _budgetUsagePercent =
          _totalBudget > 0 ? (_totalExpenses / _totalBudget) * 100.0 : 0.0;

      final allocMap = {for (final a in allocations) a.categoryName: a};
      final currentExpenseTx = currentTx.where((t) => t.isExpense).toList();
      final prevExpenseTx = prevTx.where((t) => t.isExpense).toList();

      final prevCatTotals = <String, int>{};
      for (final tx in prevExpenseTx) {
        prevCatTotals[tx.categoryName] =
            (prevCatTotals[tx.categoryName] ?? 0) + tx.amount;
      }

      final catGroups = <String, int>{};
      for (final tx in currentExpenseTx) {
        catGroups[tx.categoryName] =
            (catGroups[tx.categoryName] ?? 0) + tx.amount;
      }

      var maxCatAmount = 0;
      for (final amount in catGroups.values) {
        if (amount > maxCatAmount) maxCatAmount = amount;
      }

      final breakdown = catGroups.entries.map((entry) {
        final totalCat = entry.value;
        final pct = _totalExpenses > 0 ? (totalCat / _totalExpenses) * 100.0 : 0.0;
        final prevCat = prevCatTotals[entry.key] ?? 0;
        final growth = prevCat > 0 ? ((totalCat - prevCat) / prevCat) * 100.0 : null;
        final alloc = allocMap[entry.key]?.allocatedAmount ?? 0;
        return CategoryReportItem(
          categoryName: entry.key,
          totalAmount: totalCat,
          percentage: pct,
          allocatedBudget: alloc,
          previousAmount: prevCat,
          growthPercent: growth,
          isHighest: totalCat == maxCatAmount && totalCat > 0,
        );
      }).toList()
        ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

      _categoryBreakdown = breakdown;

      if (_isFamilyMode && currentExpenseTx.isNotEmpty) {
        final memberGroups = <String, List<TransactionModel>>{};
        for (final tx in currentExpenseTx) {
          final member = tx.notes.trim().isEmpty ? 'Bersama' : tx.notes.trim();
          memberGroups.putIfAbsent(member, () => []).add(tx);
        }
        final members = memberGroups.entries.map((entry) {
          final sum = entry.value.fold<int>(0, (s, t) => s + t.amount);
          final pct = _totalExpenses > 0 ? (sum / _totalExpenses) * 100.0 : 0.0;
          return FamilyMemberReportItem(
            memberName: entry.key,
            totalAmount: sum,
            percentage: pct,
            transactionCount: entry.value.length,
          );
        }).toList()
          ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
        _familyMemberBreakdown = members;
      } else {
        _familyMemberBreakdown = const [];
      }

      _trendDataPoints = _computeTrends(startMillis, endMillis, currentTx);
      _insights = _buildInsights();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String buildCsvContent() {
    final buffer = StringBuffer();
    buffer.writeln('Tanggal,Judul,Kategori,Jenis,Nominal,Catatan');
    for (final tx in _transactions) {
      final dateStr = AppDateUtils.formatDate(tx.dateMillis);
      final safeTitle = tx.title.replaceAll(',', ' ');
      final safeNotes = tx.notes.replaceAll(',', ' ');
      buffer.writeln(
        '$dateStr,$safeTitle,${tx.categoryName},${tx.type},${tx.amount},$safeNotes',
      );
    }
    return buffer.toString();
  }

  (int, int, int, int, String) _resolvePeriodConfig(ReportPeriod period) {
    switch (period) {
      case ReportPeriod.thisWeek:
        final (start, end) = AppDateUtils.getThisWeekRange();
        final (prevS, prevE) = AppDateUtils.getPreviousPeriodRange(start, end);
        return (
          start,
          end,
          prevS,
          prevE,
          'Minggu Ini (${AppDateUtils.formatShortDate(start)} - ${AppDateUtils.formatShortDate(end)})',
        );
      case ReportPeriod.thisMonth:
        final (start, end) = AppDateUtils.getThisMonthRange();
        final (prevS, prevE) = AppDateUtils.getLastMonthRange();
        return (
          start,
          end,
          prevS,
          prevE,
          AppDateUtils.formatMonthYearKey(AppDateUtils.getCurrentMonthYearKey()),
        );
      case ReportPeriod.lastMonth:
        final (start, end) = AppDateUtils.getLastMonthRange();
        final (prevS, prevE) = AppDateUtils.getPreviousPeriodRange(start, end);
        return (
          start,
          end,
          prevS,
          prevE,
          AppDateUtils.formatMonthYearKey(
            AppDateUtils.getMonthYearKeyFromMillis(start),
          ),
        );
      case ReportPeriod.thisYear:
        final (start, end) = AppDateUtils.getThisYearRange();
        final (prevS, prevE) = AppDateUtils.getPreviousPeriodRange(start, end);
        return (start, end, prevS, prevE, 'Tahun ${DateTime.now().year}');
    }
  }

  List<TrendDataPoint> _computeTrends(
    int startMillis,
    int endMillis,
    List<TransactionModel> txList,
  ) {
    switch (_period) {
      case ReportPeriod.thisWeek:
        const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        final startDt = DateTime.fromMillisecondsSinceEpoch(startMillis);
        return List.generate(7, (idx) {
          final d = DateTime(startDt.year, startDt.month, startDt.day + idx);
          final dayTx = txList.where((t) {
            final td = DateTime.fromMillisecondsSinceEpoch(t.dateMillis);
            return td.year == d.year && td.month == d.month && td.day == d.day;
          });
          return TrendDataPoint(
            label: days[idx],
            income: dayTx.where((t) => t.isIncome).fold(0, (s, t) => s + t.amount),
            expense:
                dayTx.where((t) => t.isExpense).fold(0, (s, t) => s + t.amount),
          );
        });
      case ReportPeriod.thisMonth:
      case ReportPeriod.lastMonth:
        const labels = ['M1', 'M2', 'M3', 'M4'];
        final totalDays = ((endMillis - startMillis) ~/ 86400000) + 1;
        final daysPerBucket = (totalDays ~/ 4) < 1 ? 1 : (totalDays ~/ 4);
        return List.generate(4, (idx) {
          final bucketStart = startMillis + (idx * daysPerBucket * 86400000);
          final bucketEnd = idx == 3
              ? endMillis
              : bucketStart + (daysPerBucket * 86400000) - 1;
          final bucketTx = txList.where(
            (t) => t.dateMillis >= bucketStart && t.dateMillis <= bucketEnd,
          );
          return TrendDataPoint(
            label: labels[idx],
            income:
                bucketTx.where((t) => t.isIncome).fold(0, (s, t) => s + t.amount),
            expense:
                bucketTx.where((t) => t.isExpense).fold(0, (s, t) => s + t.amount),
          );
        });
      case ReportPeriod.thisYear:
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
          'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
        ];
        final year = DateTime.fromMillisecondsSinceEpoch(startMillis).year;
        return List.generate(12, (idx) {
          final monthTx = txList.where((t) {
            final d = DateTime.fromMillisecondsSinceEpoch(t.dateMillis);
            return d.year == year && d.month == idx + 1;
          });
          return TrendDataPoint(
            label: months[idx],
            income:
                monthTx.where((t) => t.isIncome).fold(0, (s, t) => s + t.amount),
            expense:
                monthTx.where((t) => t.isExpense).fold(0, (s, t) => s + t.amount),
          );
        });
    }
  }

  List<String> _buildInsights() {
    final list = <String>[];
    if (_totalIncome > 0) {
      if (_netSavings >= 0) {
        list.add(
          'Tingkat tabungan bersih Anda berada di angka ${_savingsRate.toStringAsFixed(1)}% (${_netSavings.toRupiah()}). Arus kas positif.',
        );
      } else {
        list.add(
          'Pengeluaran melampaui pemasukan dengan defisit ${(-_netSavings).toRupiah()}. Kurangi pos pengeluaran opsional.',
        );
      }
    } else if (_totalExpenses > 0) {
      list.add(
        'Terdapat pengeluaran ${_totalExpenses.toRupiah()} tanpa catatan pemasukan pada periode ini.',
      );
    }

    if (_categoryBreakdown.isNotEmpty) {
      final top = _categoryBreakdown.first;
      list.add(
        'Pengeluaran terbesar pada ${top.categoryName} (${top.percentage.toStringAsFixed(0)}% dari total keluar).',
      );
    }

    if (_totalBudget > 0) {
      if (_budgetUsagePercent > 100) {
        list.add(
          'Realisasi melampaui anggaran sebesar ${(_budgetUsagePercent - 100).toStringAsFixed(0)}%.',
        );
      } else if (_budgetUsagePercent >= 80) {
        list.add(
          'Pemakaian anggaran mencapai ${_budgetUsagePercent.toStringAsFixed(0)}%. Kendalikan belanja sisa periode.',
        );
      } else {
        list.add(
          'Pemakaian anggaran masih aman di ${_budgetUsagePercent.toStringAsFixed(0)}% dari batas periode.',
        );
      }
    }

    return list;
  }
}
