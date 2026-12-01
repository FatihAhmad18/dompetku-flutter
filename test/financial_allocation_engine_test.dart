import 'package:flutter_test/flutter_test.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/models/category_model.dart';

void main() {
  const sampleCategories = [
    CategoryModel(id: 1, name: 'Makanan & Minuman', iconName: 'Restaurant'),
    CategoryModel(id: 2, name: 'Transportasi', iconName: 'DirectionsCar'),
    CategoryModel(id: 3, name: 'Bensin & BBM', iconName: 'LocalGasStation'),
    CategoryModel(id: 4, name: 'Listrik & Air', iconName: 'Bolt'),
    CategoryModel(id: 5, name: 'Internet & Pulsa', iconName: 'Wifi'),
    CategoryModel(id: 6, name: 'Pendidikan', iconName: 'School'),
    CategoryModel(id: 7, name: 'Kesehatan', iconName: 'MedicalServices'),
    CategoryModel(
      id: 8,
      name: 'Hiburan & Gaya Hidup',
      iconName: 'Movie',
      priority: 'Discretionary',
    ),
    CategoryModel(id: 9, name: 'Tabungan & Investasi', iconName: 'Savings'),
    CategoryModel(
      id: 10,
      name: 'Lainnya',
      iconName: 'Category',
      priority: 'Secondary',
    ),
  ];

  group('FinancialAllocationEngine', () {
    test('memilih strategi 50/30/20 untuk Pribadi dan 60/20/20 untuk Keluarga', () {
      expect(
        FinancialAllocationEngine.strategyForProfileMode('Personal'),
        AllocationStrategy.rule503020,
      );
      expect(
        FinancialAllocationEngine.strategyForProfileMode('Family'),
        AllocationStrategy.family602020,
      );
    });

    test('total alokasi seluruh kategori tepat 100% meski pendapatan ganjil', () {
      const oddIncome = 5432109;
      final plan = FinancialAllocationEngine.generatePlan(
        totalIncome: oddIncome,
        categories: sampleCategories,
        strategy: AllocationStrategy.family602020,
      );

      final allocatedSum = plan.items.fold<int>(
        0,
        (sum, item) => sum + item.allocatedAmount,
      );
      expect(allocatedSum, oddIncome);
      expect(plan.totalNeeds + plan.totalWants + plan.totalSavings, oddIncome);
    });

    test('hanya kategori terpilih yang menerima alokasi anggaran > 0', () {
      final selectedIds = {1, 8, 9};
      final allocations = FinancialAllocationEngine.allocateSelectedCategories(
        allCategories: sampleCategories,
        selectedCategoryIds: selectedIds,
        totalAmount: 10000000,
        profileMode: 'Personal',
        monthYearKey: '2026-11',
      );

      for (final alloc in allocations) {
        if (selectedIds.contains(alloc.categoryId)) {
          expect(alloc.allocatedAmount, greaterThan(0));
        } else {
          expect(alloc.allocatedAmount, 0);
        }
      }

      final sum = allocations.fold<int>(0, (s, a) => s + a.allocatedAmount);
      expect(sum, 10000000);
    });

    test('pendapatan nol menghasilkan alokasi nol untuk semua kategori', () {
      final plan = FinancialAllocationEngine.generatePlan(
        totalIncome: 0,
        categories: sampleCategories,
        strategy: AllocationStrategy.rule503020,
      );
      expect(plan.items.every((e) => e.allocatedAmount == 0), isTrue);
    });
  });
}
