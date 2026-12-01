import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/category_helpers.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/core/utils/financial_allocation_engine.dart';
import 'package:dompetku/data/models/category_model.dart';
import 'package:dompetku/providers/auth_provider.dart';
import 'package:dompetku/providers/home_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _incomeController = TextEditingController();
  final Map<int, TextEditingController> _manualControllers = {};

  bool _isFamilyMode = false;
  bool _isAutomatic = true;
  Set<int> _selectedCategoryIds = {};
  bool _prefilledFromUser = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    final categories = auth.categories;
    final user = auth.currentUser;

    if (!_prefilledFromUser && user != null && user.isCompletedOnboarding) {
      _prefilledFromUser = true;
      if (_nameController.text.isEmpty && user.fullName.isNotEmpty) {
        _nameController.text = user.fullName;
      }
      if (_incomeController.text.isEmpty && user.monthlyIncome > 0) {
        _incomeController.text = user.monthlyIncome.toRupiah(showSymbol: false);
      }
      _isFamilyMode = user.isFamilyMode;
    }

    if (categories.isNotEmpty && _selectedCategoryIds.isEmpty) {
      _selectedCategoryIds = _defaultSelectionForMode(categories, _isFamilyMode);
      _syncManualControllers(categories);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _incomeController.dispose();
    for (final c in _manualControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _parsedIncome => CurrencyUtils.parseRupiah(_incomeController.text);

  Set<int> _defaultSelectionForMode(
    List<CategoryModel> categories,
    bool familyMode,
  ) {
    if (familyMode) {
      return categories.map((e) => e.id).toSet();
    }
    final filtered = categories
        .where((c) => c.name != 'Pendidikan' && c.name != 'Listrik & Air')
        .map((c) => c.id)
        .toSet();
    return filtered.isEmpty ? categories.map((e) => e.id).toSet() : filtered;
  }

  void _syncManualControllers(List<CategoryModel> categories) {
    final income = _parsedIncome;
    final selectedCats = categories
        .where((c) => _selectedCategoryIds.contains(c.id))
        .toList();
    final effectiveCats = selectedCats.isEmpty ? categories : selectedCats;

    final plan = FinancialAllocationEngine.generatePlan(
      totalIncome: income,
      categories: effectiveCats,
      strategy: FinancialAllocationEngine.strategyForProfileMode(
        _isFamilyMode ? 'Family' : 'Personal',
      ),
    );
    final planMap = {for (final item in plan.items) item.categoryId: item};

    for (final cat in categories) {
      final controller = _manualControllers.putIfAbsent(
        cat.id,
        TextEditingController.new,
      );
      final amount = planMap[cat.id]?.allocatedAmount ?? 0;
      controller.text = amount > 0 ? amount.toRupiah(showSymbol: false) : '0';
    }
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    final customAllocations = <int, int>{};
    for (final entry in _manualControllers.entries) {
      final value = CurrencyUtils.parseRupiah(entry.value.text);
      if (value > 0) {
        customAllocations[entry.key] = value;
      }
    }

    final ok = await auth.saveInitialSetup(
      name: _nameController.text,
      income: _parsedIncome,
      selectedCategoryIds: _selectedCategoryIds,
      isAutomaticAllocation: _isAutomatic,
      customAllocations: customAllocations,
      isFamilyMode: _isFamilyMode,
    );

    if (ok && mounted) {
      await context.read<HomeProvider>().loadDashboard();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/main');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final sortedCategories = CategoryHelpers.sortExpenseCategories(auth.categories);
    final income = _parsedIncome;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: colors.emeraldMint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Selamat Datang di DompetKu',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Cukup isi sekali, sistem langsung siap digunakan.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),

              if (auth.status == AuthStatus.error && auth.errorMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    auth.errorMessage!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

              // Section 1: Data Pengguna & Pendapatan
              _SectionCard(
                title: '1. Data Pengguna & Pendapatan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap / Panggilan',
                        hintText: 'Contoh: Fatih',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _incomeController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandSeparatorInputFormatter(),
                      ],
                      onChanged: (_) {
                        setState(() {
                          _syncManualControllers(sortedCategories);
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Pendapatan / Saldo Awal Saat Ini (Rp)',
                        prefixText: 'Rp ',
                        hintText: '0',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Tipe Pengelolaan Keuangan',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.person_rounded,
                            title: 'Pribadi',
                            subtitle: 'Lajang / Sendiri',
                            isSelected: !_isFamilyMode,
                            onTap: () {
                              setState(() {
                                _isFamilyMode = false;
                                _selectedCategoryIds = _defaultSelectionForMode(
                                  sortedCategories,
                                  false,
                                );
                                _syncManualControllers(sortedCategories);
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.groups_rounded,
                            title: 'Keluarga',
                            subtitle: 'Rumah Tangga',
                            isSelected: _isFamilyMode,
                            onTap: () {
                              setState(() {
                                _isFamilyMode = true;
                                _selectedCategoryIds = _defaultSelectionForMode(
                                  sortedCategories,
                                  true,
                                );
                                _syncManualControllers(sortedCategories);
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 2: Pilih Kebutuhan yang Dikelola
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '2. Pilih Kebutuhan yang Anda Kelola',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              Text(
                                'Pilih kategori pengeluaran yang ingin Anda atur:',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            if (sortedCategories.isEmpty) return;
                            setState(() {
                              final allSelected = _selectedCategoryIds.length ==
                                  sortedCategories.length;
                              if (allSelected) {
                                _selectedCategoryIds = {sortedCategories.first.id};
                              } else {
                                _selectedCategoryIds =
                                    sortedCategories.map((c) => c.id).toSet();
                              }
                              _syncManualControllers(sortedCategories);
                            });
                          },
                          child: Text(
                            sortedCategories.isNotEmpty &&
                                    _selectedCategoryIds.length ==
                                        sortedCategories.length
                                ? 'Reset'
                                : 'Pilih Semua',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.emeraldMint,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._buildCategoryRows(sortedCategories, colors.emeraldMint),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 3: Metode Pembagian Anggaran
              _SectionCard(
                title: '3. Metode Pembagian Anggaran',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.auto_awesome_rounded,
                            title: 'Otomatis',
                            subtitle: _isFamilyMode
                                ? 'Keluarga 60/20/20'
                                : 'Pribadi 50/30/20',
                            isSelected: _isAutomatic,
                            onTap: () => setState(() => _isAutomatic = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.edit_rounded,
                            title: 'Manual',
                            subtitle: 'Tentukan Sendiri',
                            isSelected: !_isAutomatic,
                            onTap: () => setState(() => _isAutomatic = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_isAutomatic)
                      _AutomaticPreviewBanner(
                        income: income,
                        isFamilyMode: _isFamilyMode,
                        emeraldMint: colors.emeraldMint,
                      )
                    else ...[
                      Text(
                        'Tentukan anggaran masing-masing kategori:',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...sortedCategories
                          .where((c) => _selectedCategoryIds.contains(c.id))
                          .map((cat) {
                        final controller = _manualControllers.putIfAbsent(
                          cat.id,
                          () => TextEditingController(text: '0'),
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cat.name,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              SizedBox(
                                width: 145,
                                child: TextField(
                                  controller: controller,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    ThousandSeparatorInputFormatter(),
                                  ],
                                  decoration: const InputDecoration(
                                    prefixText: 'Rp ',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: auth.status == AuthStatus.loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.emeraldMint,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: auth.status == AuthStatus.loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'MULAI ATUR KEUANGAN SEKARANG',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCategoryRows(
    List<CategoryModel> categories,
    Color emeraldMint,
  ) {
    final rows = <Widget>[];
    for (var i = 0; i < categories.length; i += 2) {
      final first = categories[i];
      final second = i + 1 < categories.length ? categories[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: _CategoryToggleTile(
                  category: first,
                  isSelected: _selectedCategoryIds.contains(first.id),
                  emeraldMint: emeraldMint,
                  onTap: () => _toggleCategory(first.id, categories),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _CategoryToggleTile(
                        category: second,
                        isSelected: _selectedCategoryIds.contains(second.id),
                        emeraldMint: emeraldMint,
                        onTap: () => _toggleCategory(second.id, categories),
                      ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  void _toggleCategory(int id, List<CategoryModel> categories) {
    setState(() {
      final updated = Set<int>.from(_selectedCategoryIds);
      if (updated.contains(id)) {
        if (updated.length > 1) {
          updated.remove(id);
        }
      } else {
        updated.add(id);
      }
      _selectedCategoryIds = updated;
      _syncManualControllers(categories);
    });
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(
                title!,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: isSelected
          ? theme.colorScheme.primary.withValues(alpha: 0.08)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          width: isSelected ? 2 : 1,
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryToggleTile extends StatelessWidget {
  const _CategoryToggleTile({
    required this.category,
    required this.isSelected,
    required this.emeraldMint,
    required this.onTap,
  });

  final CategoryModel category;
  final bool isSelected;
  final Color emeraldMint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: isSelected
          ? emeraldMint.withValues(alpha: 0.08)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          width: isSelected ? 1.5 : 1,
          color: isSelected
              ? emeraldMint
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? emeraldMint.withValues(alpha: 0.16)
                        : theme.colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    CategoryHelpers.iconForName(
                      category.name,
                      iconName: category.iconName,
                    ),
                    size: 16,
                    color: isSelected
                        ? emeraldMint
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, size: 16, color: emeraldMint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AutomaticPreviewBanner extends StatelessWidget {
  const _AutomaticPreviewBanner({
    required this.income,
    required this.isFamilyMode,
    required this.emeraldMint,
  });

  final int income;
  final bool isFamilyMode;
  final Color emeraldMint;

  @override
  Widget build(BuildContext context) {
    final needsPct = isFamilyMode ? 60 : 50;
    final wantsPct = isFamilyMode ? 20 : 30;
    const savingsPct = 20;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.navyHero,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rencana Pembagian Otomatis:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _AllocationMetric(
                label: 'Kebutuhan ($needsPct%)',
                amount: (income * needsPct) ~/ 100,
                color: emeraldMint,
              ),
              _AllocationMetric(
                label: 'Gaya Hidup ($wantsPct%)',
                amount: (income * wantsPct) ~/ 100,
                color: const Color(0xFFFFA726),
              ),
              _AllocationMetric(
                label: 'Tabungan ($savingsPct%)',
                amount: (income * savingsPct) ~/ 100,
                color: const Color(0xFF64B5F6),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AllocationMetric extends StatelessWidget {
  const _AllocationMetric({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          amount.toRupiah(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
