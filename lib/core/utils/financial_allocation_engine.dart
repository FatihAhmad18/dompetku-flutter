import 'package:dompetku/data/models/budget_allocation_model.dart';
import 'package:dompetku/data/models/category_model.dart';

enum AllocationStrategy {
  rule503020(
    title: 'Metode Standar 50/30/20',
    subtitle: '50% Kebutuhan Pokok • 30% Gaya Hidup • 20% Tabungan',
    needsPct: 50,
    wantsPct: 30,
    savingsPct: 20,
  ),
  family602020(
    title: 'Metode Keluarga & Tanggungan',
    subtitle: '60% Kebutuhan Pokok • 20% Gaya Hidup • 20% Tabungan',
    needsPct: 60,
    wantsPct: 20,
    savingsPct: 20,
  ),
  saving402040(
    title: 'Metode Fokus Menabung (Frugal)',
    subtitle: '40% Kebutuhan Pokok • 20% Gaya Hidup • 40% Tabungan',
    needsPct: 40,
    wantsPct: 20,
    savingsPct: 40,
  );

  const AllocationStrategy({
    required this.title,
    required this.subtitle,
    required this.needsPct,
    required this.wantsPct,
    required this.savingsPct,
  });

  final String title;
  final String subtitle;
  final int needsPct;
  final int wantsPct;
  final int savingsPct;
}

class CategoryPlan {
  const CategoryPlan({
    required this.categoryId,
    required this.categoryName,
    required this.group,
    required this.allocatedAmount,
    required this.percentageOfIncome,
  });

  final int categoryId;
  final String categoryName;
  final String group;
  final int allocatedAmount;
  final double percentageOfIncome;
}

class SmartAllocationPlan {
  const SmartAllocationPlan({
    required this.strategy,
    required this.totalIncome,
    required this.totalNeeds,
    required this.totalWants,
    required this.totalSavings,
    required this.items,
  });

  final AllocationStrategy strategy;
  final int totalIncome;
  final int totalNeeds;
  final int totalWants;
  final int totalSavings;
  final List<CategoryPlan> items;
}

/// Mesin pembagian anggaran berbasis rumus ekonomi proporsional.
class FinancialAllocationEngine {
  FinancialAllocationEngine._();

  static const String _groupNeeds = 'Kebutuhan Pokok';
  static const String _groupWants = 'Keinginan & Gaya Hidup';
  static const String _groupSavings = 'Tabungan & Investasi';

  static AllocationStrategy strategyForProfileMode(String? profileMode) {
    return profileMode == 'Family'
        ? AllocationStrategy.family602020
        : AllocationStrategy.rule503020;
  }

  static List<BudgetAllocationModel> allocateActiveCategories({
    required List<CategoryModel> allCategories,
    required List<BudgetAllocationModel> existingAllocations,
    required int totalAmount,
    required String? profileMode,
    required String monthYearKey,
  }) {
    final activeIds = existingAllocations
        .where((a) => a.allocatedAmount > 0)
        .map((a) => a.categoryId)
        .toSet();

    return allocateSelectedCategories(
      allCategories: allCategories,
      selectedCategoryIds: activeIds,
      totalAmount: totalAmount,
      profileMode: profileMode,
      monthYearKey: monthYearKey,
    );
  }

  static List<BudgetAllocationModel> allocateSelectedCategories({
    required List<CategoryModel> allCategories,
    required Set<int> selectedCategoryIds,
    required int totalAmount,
    required String? profileMode,
    required String monthYearKey,
  }) {
    final selectedCats = selectedCategoryIds.isNotEmpty
        ? allCategories.where((c) => selectedCategoryIds.contains(c.id)).toList()
        : allCategories;

    final strategy = strategyForProfileMode(profileMode);
    final plan = generatePlan(
      totalIncome: totalAmount,
      categories: selectedCats,
      strategy: strategy,
    );

    final planMap = {for (final item in plan.items) item.categoryId: item};

    return allCategories.map((cat) {
      return BudgetAllocationModel(
        monthYearKey: monthYearKey,
        categoryId: cat.id,
        categoryName: cat.name,
        allocatedAmount: planMap[cat.id]?.allocatedAmount ?? 0,
      );
    }).toList();
  }

  static SmartAllocationPlan generatePlan({
    required int totalIncome,
    required List<CategoryModel> categories,
    required AllocationStrategy strategy,
  }) {
    final safeIncome = totalIncome < 0 ? 0 : totalIncome;
    final totalNeeds = (safeIncome * strategy.needsPct) ~/ 100;
    final totalWants = (safeIncome * strategy.wantsPct) ~/ 100;
    final totalSavings = safeIncome - totalNeeds - totalWants;

    if (categories.isEmpty) {
      return SmartAllocationPlan(
        strategy: strategy,
        totalIncome: safeIncome,
        totalNeeds: totalNeeds,
        totalWants: totalWants,
        totalSavings: totalSavings,
        items: const [],
      );
    }

    final categorized = categories.map((category) {
      final (group, weight) = _classifyCategory(category);
      return (category: category, group: group, weight: weight);
    }).toList();

    final groupWeightSums = <String, int>{};
    for (final entry in categorized) {
      groupWeightSums[entry.group] =
          (groupWeightSums[entry.group] ?? 0) + entry.weight;
    }

    final groupPcts = <String, int>{
      _groupNeeds: strategy.needsPct,
      _groupWants: strategy.wantsPct,
      _groupSavings: strategy.savingsPct,
    };

    var activePctSum = 0;
    for (final group in groupWeightSums.keys) {
      activePctSum += groupPcts[group] ?? 0;
    }

    final activeGroupPools = <String, int>{};
    if (activePctSum == 100) {
      activeGroupPools[_groupNeeds] = totalNeeds;
      activeGroupPools[_groupWants] = totalWants;
      activeGroupPools[_groupSavings] = totalSavings;
    } else {
      for (final group in groupWeightSums.keys) {
        final pct = groupPcts[group] ?? 0;
        activeGroupPools[group] =
            activePctSum > 0 ? (safeIncome * pct) ~/ activePctSum : 0;
      }
    }

    final amounts = categorized.map((entry) {
      final pool = activeGroupPools[entry.group] ?? 0;
      final groupSum = groupWeightSums[entry.group] ?? 1;
      return groupSum > 0 ? (pool * entry.weight) ~/ groupSum : 0;
    }).toList();

    // Serap sisa pembulatan integer ke kategori pertama agar total tepat 100%.
    final allocatedSum = amounts.fold<int>(0, (sum, value) => sum + value);
    final remainder = safeIncome - allocatedSum;
    if (remainder != 0 && amounts.isNotEmpty) {
      final adjusted = amounts[0] + remainder;
      amounts[0] = adjusted < 0 ? 0 : adjusted;
    }

    final items = List<CategoryPlan>.generate(categorized.length, (index) {
      final cat = categorized[index].category;
      final group = categorized[index].group;
      final amount = amounts[index];
      final pct = safeIncome > 0 ? (amount / safeIncome) * 100.0 : 0.0;
      return CategoryPlan(
        categoryId: cat.id,
        categoryName: cat.name,
        group: group,
        allocatedAmount: amount,
        percentageOfIncome: pct,
      );
    });

    return SmartAllocationPlan(
      strategy: strategy,
      totalIncome: safeIncome,
      totalNeeds: totalNeeds,
      totalWants: totalWants,
      totalSavings: totalSavings,
      items: items,
    );
  }

  static List<BudgetAllocationModel> toAllocations(
    SmartAllocationPlan plan,
    String monthYearKey,
  ) {
    return plan.items.map((item) {
      return BudgetAllocationModel(
        monthYearKey: monthYearKey,
        categoryId: item.categoryId,
        categoryName: item.categoryName,
        allocatedAmount: item.allocatedAmount,
      );
    }).toList();
  }

  static (String, int) _classifyCategory(CategoryModel category) {
    switch (category.name) {
      case 'Makanan & Minuman':
        return (_groupNeeds, 40);
      case 'Transportasi':
        return (_groupNeeds, 15);
      case 'Bensin & BBM':
        return (_groupNeeds, 10);
      case 'Listrik & Air':
        return (_groupNeeds, 12);
      case 'Internet & Pulsa':
        return (_groupNeeds, 8);
      case 'Pendidikan':
        return (_groupNeeds, 5);
      case 'Kesehatan':
        return (_groupNeeds, 5);
      case 'Hiburan & Gaya Hidup':
        return (_groupWants, 65);
      case 'Lainnya':
        return (_groupWants, 35);
      case 'Tabungan & Investasi':
        return (_groupSavings, 100);
      default:
        return category.priority == 'Essential'
            ? (_groupNeeds, 5)
            : (_groupWants, 10);
    }
  }
}
