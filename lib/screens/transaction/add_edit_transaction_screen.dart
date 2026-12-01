import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/category_helpers.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/providers/transaction_provider.dart';

class AddEditTransactionScreen extends StatefulWidget {
  const AddEditTransactionScreen({super.key, this.transactionId = -1});

  final int transactionId;

  @override
  State<AddEditTransactionScreen> createState() =>
      _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  String _type = 'Expense';
  int _selectedCategoryId = 1;
  String _selectedCategoryName = 'Makanan & Minuman';
  int _dateMillis = DateTime.now().millisecondsSinceEpoch;
  String _selectedMember = 'Bersama';
  String? _validationError;
  bool _initialized = false;

  static const List<String> _familyMembers = [
    'Bersama',
    'Suami',
    'Istri',
    'Anak',
  ];

  bool get _isEditMode => widget.transactionId > 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final provider = context.read<TransactionProvider>();
    final sorted = CategoryHelpers.sortExpenseCategories(provider.categories);

    if (_isEditMode) {
      final existing = provider.findById(widget.transactionId);
      if (existing != null) {
        _titleController.text = existing.title;
        _amountController.text = existing.amount.toRupiah(showSymbol: false);
        _type = existing.type;
        _selectedCategoryId = existing.categoryId;
        _selectedCategoryName = existing.categoryName;
        _dateMillis = existing.dateMillis;
        _selectedMember = _familyMembers.contains(existing.notes)
            ? existing.notes
            : 'Bersama';
        return;
      }
    }

    if (sorted.isNotEmpty) {
      final matched = sorted.firstWhere(
        (c) => c.name.toLowerCase() == _selectedCategoryName.toLowerCase(),
        orElse: () => sorted.first,
      );
      _selectedCategoryId = matched.id;
      _selectedCategoryName = matched.name;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.fromMillisecondsSinceEpoch(_dateMillis);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _dateMillis = DateTime(
          picked.year,
          picked.month,
          picked.day,
          initial.hour,
          initial.minute,
        ).millisecondsSinceEpoch;
      });
    }
  }

  Future<void> _save() async {
    final amount = CurrencyUtils.parseRupiah(_amountController.text);
    if (amount <= 0) {
      setState(() {
        _validationError = 'Nominal transaksi harus lebih besar dari Rp 0';
      });
      return;
    }

    final provider = context.read<TransactionProvider>();
    final ok = await provider.saveTransaction(
      id: _isEditMode ? widget.transactionId : 0,
      title: _titleController.text,
      amount: amount,
      type: _type,
      categoryId: _selectedCategoryId,
      categoryName: _selectedCategoryName,
      dateMillis: _dateMillis,
      notes: provider.isFamilyMode ? _selectedMember : '',
    );

    if (ok && mounted) {
      Navigator.of(context).pop();
    } else if (mounted && provider.errorMessage != null) {
      setState(() {
        _validationError = provider.errorMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final sortedExpense =
        CategoryHelpers.sortExpenseCategories(provider.categories);
    final parsedAmount = CurrencyUtils.parseRupiah(_amountController.text);

    final categoryItems = _type == 'Income'
        ? CategoryHelpers.defaultIncomeCategories.map((n) => (0, n)).toList()
        : sortedExpense.map((c) => (c.id, c.name)).toList();

    final activeColor =
        _type == 'Income' ? colors.income : theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.navyHero,
        foregroundColor: Colors.white,
        title: Text(
          _isEditMode ? 'Edit Transaksi' : 'Tambah Transaksi Baru',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_validationError != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.expense.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _validationError!,
                  style: TextStyle(
                    color: colors.expense,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            // 1. Jenis Transaksi
            Text(
              'Jenis Transaksi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TypeTab(
                      label: 'Pengeluaran',
                      selected: _type == 'Expense',
                      activeColor: colors.expense,
                      onTap: () {
                        setState(() {
                          _type = 'Expense';
                          if (sortedExpense.isNotEmpty) {
                            _selectedCategoryId = sortedExpense.first.id;
                            _selectedCategoryName = sortedExpense.first.name;
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _TypeTab(
                      label: 'Pemasukan',
                      selected: _type == 'Income',
                      activeColor: colors.income,
                      onTap: () {
                        setState(() {
                          _type = 'Income';
                          _selectedCategoryId = 0;
                          _selectedCategoryName = 'Gaji';
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. Nominal
            Text(
              'Nominal',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandSeparatorInputFormatter(),
              ],
              onChanged: (_) => setState(() => _validationError = null),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                hintText: '0',
              ),
            ),
            if (parsedAmount > 0) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Terbaca: ${parsedAmount.toRupiah()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _type == 'Income' ? colors.income : colors.expense,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),

            // 3. Kategori (Grid 2 Kolom Simetris)
            Text(
              'Kategori',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            ..._buildCategoryGrid(categoryItems, activeColor),
            const SizedBox(height: 18),

            // 4. Nama Transaksi Opsional
            Text(
              'Nama Transaksi (Opsional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              onChanged: (_) => setState(() => _validationError = null),
              decoration: const InputDecoration(
                hintText: 'Contoh: Makan siang (otomatis jika kosong)',
              ),
            ),
            const SizedBox(height: 18),

            // 5. Anggota Keluarga (Family Mode Only)
            if (provider.isFamilyMode) ...[
              Text(
                'Anggota Keluarga',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < _familyMembers.length; i++) ...[
                    Expanded(
                      child: _MemberOptionTile(
                        label: _familyMembers[i],
                        selected: _selectedMember == _familyMembers[i],
                        onTap: () =>
                            setState(() => _selectedMember = _familyMembers[i]),
                      ),
                    ),
                    if (i < _familyMembers.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 18),
            ],

            // 6. Tanggal Transaksi
            Text(
              'Tanggal Transaksi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            AppDateUtils.formatDate(_dateMillis),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Ubah',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: provider.isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: provider.isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  _isEditMode ? 'PERBARUI TRANSAKSI' : 'SIMPAN TRANSAKSI',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCategoryGrid(
    List<(int, String)> items,
    Color activeColor,
  ) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final first = items[i];
      final second = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 8 : 0),
          child: Row(
            children: [
              Expanded(
                child: _CategoryOptionTile(
                  label: first.$2,
                  icon: CategoryHelpers.iconForName(first.$2),
                  selected: _type == 'Income'
                      ? _selectedCategoryName == first.$2
                      : (_selectedCategoryId == first.$1 ||
                          _selectedCategoryName == first.$2),
                  activeColor: activeColor,
                  onTap: () {
                    setState(() {
                      _selectedCategoryId = first.$1;
                      _selectedCategoryName = first.$2;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _CategoryOptionTile(
                        label: second.$2,
                        icon: CategoryHelpers.iconForName(second.$2),
                        selected: _type == 'Income'
                            ? _selectedCategoryName == second.$2
                            : (_selectedCategoryId == second.$1 ||
                                _selectedCategoryName == second.$2),
                        activeColor: activeColor,
                        onTap: () {
                          setState(() {
                            _selectedCategoryId = second.$1;
                            _selectedCategoryName = second.$2;
                          });
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? activeColor : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryOptionTile extends StatelessWidget {
  const _CategoryOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? activeColor : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: selected
            ? BorderSide.none
            : BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 42,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : activeColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    icon,
                    size: 14,
                    color: selected ? Colors.white : activeColor,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color:
                          selected ? Colors.white : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberOptionTile extends StatelessWidget {
  const _MemberOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? theme.colorScheme.primary : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: selected
            ? BorderSide.none
            : BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? Colors.white : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
