import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/category_helpers.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/providers/budget_provider.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  Future<void> _showEditTotalBudgetDialog(
    BuildContext context,
    BudgetProvider provider,
  ) async {
    final controller = TextEditingController(
      text: provider.totalAllocated > 0
          ? provider.totalAllocated.toRupiah(showSymbol: false)
          : '',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Atur Anggaran ${provider.monthName}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandSeparatorInputFormatter(),
          ],
          decoration: const InputDecoration(
            labelText: 'Total Anggaran (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = CurrencyUtils.parseRupiah(controller.text);
              Navigator.of(ctx).pop(amt);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result > 0) {
      await provider.createOrUpdateMonthlyBudget(result);
    }
  }

  Future<void> _showEditCategoryAllocationDialog(
    BuildContext context,
    BudgetProvider provider,
    CategoryBudgetItem item,
  ) async {
    final controller = TextEditingController(
      text: item.allocatedAmount > 0
          ? item.allocatedAmount.toRupiah(showSymbol: false)
          : '',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Alokasi ${item.category.name}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandSeparatorInputFormatter(),
          ],
          decoration: const InputDecoration(
            labelText: 'Batas Anggaran Kategori (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = CurrencyUtils.parseRupiah(controller.text);
              Navigator.of(ctx).pop(amt);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) {
      await provider.updateCategoryAllocation(
        categoryId: item.category.id,
        categoryName: item.category.name,
        amount: result,
      );
    }
  }

  Future<void> _showSetDailyLimitDialog(
    BuildContext context,
    BudgetProvider provider,
  ) async {
    final controller = TextEditingController(
      text: provider.fixedDailyLimit > 0
          ? provider.fixedDailyLimit.toRupiah(showSymbol: false)
          : '',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limit Harian Tetap'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandSeparatorInputFormatter(),
          ],
          decoration: const InputDecoration(
            labelText: 'Batas Belanja per Hari (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final amt = CurrencyUtils.parseRupiah(controller.text);
              Navigator.of(ctx).pop(amt);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result > 0) {
      await provider.setFixedDailyLimit(result);
    }
  }

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    BudgetProvider provider,
  ) async {
    final nameController = TextEditingController();
    final budgetController = TextEditingController();
    String selectedPriority = 'Essential';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Tambah Kategori Kustom'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kategori',
                    hintText: 'Contoh: Cicilan Rumah',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: budgetController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ThousandSeparatorInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Anggaran Awal (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Prioritas',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final entry in const [
                      ('Essential', 'Pokok'),
                      ('Secondary', 'Sekunder'),
                      ('Discretionary', 'Opsional'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: selectedPriority == entry.$1,
                        onSelected: (_) => setModalState(
                          () => selectedPriority = entry.$1,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await provider.addCustomCategory(
        name: nameController.text,
        priority: selectedPriority,
        budgetAmount: CurrencyUtils.parseRupiah(budgetController.text),
      );
    }
    nameController.dispose();
    budgetController.dispose();
  }

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    BudgetProvider provider,
    CategoryModel category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          "Apakah Anda yakin ingin menghapus kategori '${category.name}'?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.deleteCategory(category);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BudgetProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final progressRatio =
        (provider.percentageUsed / 100.0).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: provider.loadBudget,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Text(
            'Manajemen Anggaran',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Alokasikan keuanganmu dan awasi batas pengeluaran',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),

          // Month Navigator Bar
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: provider.selectPreviousMonth,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  InkWell(
                    onTap: provider.selectCurrentMonth,
                    child: Column(
                      children: [
                        Text(
                          provider.monthName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (!provider.isCurrentMonth)
                          Text(
                            'Ketuk untuk bulan ini',
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.emeraldMint,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: provider.selectNextMonth,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (provider.errorMessage != null)
            _BudgetBanner(
              text: provider.errorMessage!,
              color: colors.expense,
              onClose: provider.clearMessages,
            ),
          if (provider.message != null && provider.errorMessage == null)
            _BudgetBanner(
              text: provider.message!,
              color: colors.emeraldMint,
              onClose: provider.clearMessages,
            ),

          // Budget Overview Card
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ringkasan Anggaran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (provider.isOverBudget
                                  ? colors.expense
                                  : colors.emeraldMint)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          provider.isFamilyMode
                              ? 'Keluarga 60/20/20'
                              : 'Pribadi 50/30/20',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: provider.isOverBudget
                                ? colors.expense
                                : colors.emeraldMint,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Dialokasikan',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              provider.totalAllocated.toRupiah(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Sisa Anggaran',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            provider.remainingBudget.toRupiah(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: provider.isOverBudget
                                  ? colors.expense
                                  : colors.income,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      color: provider.isOverBudget
                          ? colors.expense
                          : (provider.isNearLimit
                              ? colors.warning
                              : colors.emeraldMint),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Terpakai: ${provider.totalExpenses.toRupiah()} (${provider.percentageUsed.toStringAsFixed(0)}%)',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (provider.isDeficit)
                        Text(
                          'Melebihi pendapatan!',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.expense,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _showEditTotalBudgetDialog(context, provider),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          icon: const Icon(Icons.edit_rounded, size: 15),
                          label: const Text(
                            'Atur Total',
                            maxLines: 1,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: provider.isSaving
                              ? null
                              : provider.applySmartAllocation,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.emeraldMint,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                          label: const Text(
                            'Alokasi Otomatis',
                            maxLines: 1,
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Daily Limit Card
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Batas Pengeluaran Harian',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            provider.isDynamicDailyLimit
                                ? 'Mode Dinamis (Sisa Anggaran / ${provider.remainingDays} hari)'
                                : 'Mode Tetap per hari',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: provider.isDynamicDailyLimit,
                        onChanged: provider.toggleDailyLimitMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batas Hari Ini',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            provider.dailyLimit.toRupiah(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: provider.isOverDailyLimit
                                  ? colors.expense
                                  : colors.emeraldMint,
                            ),
                          ),
                        ],
                      ),
                      if (!provider.isDynamicDailyLimit)
                        TextButton(
                          onPressed: () =>
                              _showSetDailyLimitDialog(context, provider),
                          child: const Text('Ubah Limit'),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Terpakai Hari Ini',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              provider.spentToday.toRupiah(),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Category Allocations Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alokasi Kategori',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${provider.items.length} kategori aktif pada periode ini',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _showAddCategoryDialog(context, provider),
                icon: Icon(Icons.add_rounded, size: 16, color: colors.emeraldMint),
                label: Text(
                  'Tambah Kategori',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.emeraldMint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          for (final item in provider.items)
            _CategoryBudgetCard(
              item: item,
              onEdit: () =>
                  _showEditCategoryAllocationDialog(context, provider, item),
              onDelete: item.category.isCustom
                  ? () => _confirmDeleteCategory(context, provider, item.category)
                  : null,
            ),
        ],
      ),
    );
  }
}

class _BudgetBanner extends StatelessWidget {
  const _BudgetBanner({
    required this.text,
    required this.color,
    required this.onClose,
  });

  final String text;
  final Color color;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          InkWell(
            onTap: onClose,
            child: Icon(Icons.close_rounded, size: 16, color: color),
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  const _CategoryBudgetCard({
    required this.item,
    required this.onEdit,
    this.onDelete,
  });

  final CategoryBudgetItem item;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final progress = (item.percentage / 100.0).clamp(0.0, 1.0);
    final statusColor = item.isOverLimit
        ? colors.expense
        : (item.isNearLimit ? colors.warning : colors.emeraldMint);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    CategoryHelpers.iconForName(
                      item.category.name,
                      iconName: item.category.iconName,
                    ),
                    color: statusColor,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${item.spentAmount.toRupiah()} / ${item.allocatedAmount.toRupiah()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit Alokasi',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
                if (onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    tooltip: 'Hapus Kategori',
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.expense,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${item.percentage.toStringAsFixed(0)}% terpakai',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
                Text(
                  item.remainingAmount >= 0
                      ? 'Sisa: ${item.remainingAmount.toRupiah()}'
                      : 'Lebih: ${(-item.remainingAmount).toRupiah()}',
                  style: TextStyle(
                    fontSize: 11,
                    color: item.remainingAmount < 0
                        ? colors.expense
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
