import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/data/models/transaction_model.dart';
import 'package:dompetku/providers/transaction_provider.dart';
import 'package:dompetku/widgets/transaction_item_card.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({
    super.key,
    required this.onNavigateToAddTransaction,
    required this.onNavigateToEditTransaction,
  });

  final VoidCallback onNavigateToAddTransaction;
  final void Function(int transactionId) onNavigateToEditTransaction;

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showFilters = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TransactionProvider provider,
    TransactionModel tx,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi'),
        content: Text(
          'Hapus transaksi "${tx.title}" sebesar ${tx.amount.toRupiah()}?',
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
      await provider.deleteTransaction(tx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final filtered = provider.filteredTransactions;
    final hasActiveSubFilter = provider.selectedDateRange != 'THIS_MONTH' ||
        provider.selectedCategoryId != -1;

    // Group transactions by date string while keeping insertion order
    final grouped = <String, List<TransactionModel>>{};
    for (final tx in filtered) {
      final key = AppDateUtils.formatDate(tx.dateMillis);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onNavigateToAddTransaction,
        backgroundColor: colors.emeraldMint,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Catat',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: provider.loadTransactions,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            Text(
              'Riwayat Transaksi',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Catat dan awasi setiap pengeluaran & pemasukan',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // 1. Symmetric Summary Card
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Row(
                          children: [
                            _CircleDirectionIcon(
                              icon: Icons.arrow_downward_rounded,
                              color: colors.income,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total Masuk',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+ ${provider.totalIncome.toRupiah()}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: colors.income,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 36,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Row(
                          children: [
                            _CircleDirectionIcon(
                              icon: Icons.arrow_upward_rounded,
                              color: colors.expense,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total Keluar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '- ${provider.totalExpenses.toRupiah()}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: colors.expense,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Search Bar
            TextField(
              controller: _searchController,
              onChanged: provider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Cari transaksi atau catatan...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),

            // 3. Type Filter Chips Row (All fit cleanly without clipping)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChipButton(
                    label: 'Semua',
                    selected: provider.selectedFilterType == 'All',
                    selectedColor: theme.colorScheme.primary,
                    onTap: () => provider.setFilterType('All'),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipButton(
                    label: 'Pemasukan',
                    selected: provider.selectedFilterType == 'Income',
                    selectedColor: colors.income,
                    onTap: () => provider.setFilterType('Income'),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipButton(
                    label: 'Pengeluaran',
                    selected: provider.selectedFilterType == 'Expense',
                    selectedColor: colors.expense,
                    onTap: () => provider.setFilterType('Expense'),
                  ),
                  const SizedBox(width: 6),
                  _FilterChipButton(
                    label: 'Filter',
                    icon: Icons.filter_list_rounded,
                    selected: _showFilters || hasActiveSubFilter,
                    selectedColor: colors.emeraldMint.withValues(alpha: 0.16),
                    selectedTextColor: colors.emeraldMint,
                    onTap: () => setState(() => _showFilters = !_showFilters),
                  ),
                ],
              ),
            ),

            // 4. Family Member Filter Row
            if (provider.isFamilyMode) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Text(
                      'Anggota:',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    for (final member in [
                      'Semua',
                      'Bersama',
                      'Suami',
                      'Istri',
                      'Anak',
                    ]) ...[
                      _FilterChipButton(
                        label: member,
                        selected: provider.selectedMemberFilter == member,
                        selectedColor: colors.emeraldMint,
                        onTap: () => provider.setMemberFilter(member),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
            ],

            // 5. Collapsible Extra Filter Panel
            if (_showFilters) ...[
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rentang Waktu',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final item in const [
                            ('THIS_MONTH', 'Bulan Ini'),
                            ('LAST_7_DAYS', '7 Hari'),
                            ('LAST_30_DAYS', '30 Hari'),
                            ('ALL', 'Semua'),
                          ])
                            _FilterChipButton(
                              label: item.$2,
                              selected: provider.selectedDateRange == item.$1,
                              selectedColor: theme.colorScheme.primary,
                              onTap: () => provider.setDateRangeFilter(item.$1),
                            ),
                        ],
                      ),
                      if (provider.categories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Kategori',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChipButton(
                                label: 'Semua Kategori',
                                selected: provider.selectedCategoryId == -1,
                                selectedColor: colors.emeraldMint,
                                onTap: () => provider.setCategoryFilter(-1),
                              ),
                              const SizedBox(width: 6),
                              for (final cat in provider.categories) ...[
                                _FilterChipButton(
                                  label: cat.name,
                                  selected:
                                      provider.selectedCategoryId == cat.id,
                                  selectedColor: colors.emeraldMint,
                                  onTap: () =>
                                      provider.setCategoryFilter(cat.id),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),

            // 6. Transaction List Grouped by Date
            if (filtered.isEmpty)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        size: 40,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Belum ada transaksi yang cocok',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ketuk tombol "+ Catat" untuk menambahkan pemasukan atau pengeluaran.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final entry in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final tx in entry.value)
                  TransactionItemCard(
                    transaction: tx,
                    onTap: () => widget.onNavigateToEditTransaction(tx.id),
                    onDelete: () => _confirmDelete(context, provider, tx),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}

class _CircleDirectionIcon extends StatelessWidget {
  const _CircleDirectionIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
    this.icon,
    this.selectedTextColor = Colors.white,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final Color selectedTextColor;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? selectedColor : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? Colors.transparent : theme.colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected
                      ? selectedTextColor
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? selectedTextColor
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
