import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/data/models/saving_goal_model.dart';
import 'package:dompetku/providers/auth_provider.dart';
import 'package:dompetku/providers/profile_provider.dart';
import 'package:dompetku/providers/theme_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _showEditProfileDialog(
    BuildContext context,
    ProfileProvider provider,
  ) async {
    final user = provider.user;
    final nameController = TextEditingController(text: user?.fullName ?? '');
    final incomeController = TextEditingController(
      text: (user?.monthlyIncome ?? 0) > 0
          ? (user!.monthlyIncome).toRupiah(showSymbol: false)
          : '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profil & Pendapatan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nama Lengkap'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: incomeController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandSeparatorInputFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'Pendapatan Bulanan (Rp)',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.updateUserProfile(
        name: nameController.text,
        income: CurrencyUtils.parseRupiah(incomeController.text),
      );
    }
    nameController.dispose();
    incomeController.dispose();
  }

  Future<void> _showAddGoalDialog(
    BuildContext context,
    ProfileProvider provider,
  ) async {
    final titleController = TextEditingController();
    final targetController = TextEditingController();
    final currentController = TextEditingController();
    final dateController = TextEditingController(text: '2026-12-31');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Target Tabungan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Nama Target',
                  hintText: 'Contoh: Dana Darurat',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandSeparatorInputFormatter(),
                ],
                decoration: const InputDecoration(
                  labelText: 'Target Nominal (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: currentController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandSeparatorInputFormatter(),
                ],
                decoration: const InputDecoration(
                  labelText: 'Saldo Terkumpul Saat Ini (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dateController,
                decoration: const InputDecoration(
                  labelText: 'Target Tanggal (yyyy-MM-dd)',
                ),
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
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.addSavingGoal(
        title: titleController.text,
        targetAmount: CurrencyUtils.parseRupiah(targetController.text),
        currentAmount: CurrencyUtils.parseRupiah(currentController.text),
        targetDate: dateController.text,
      );
    }
    titleController.dispose();
    targetController.dispose();
    currentController.dispose();
    dateController.dispose();
  }

  Future<void> _showTopUpGoalDialog(
    BuildContext context,
    ProfileProvider provider,
    SavingGoalModel goal,
  ) async {
    final controller = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah Tabungan: ${goal.title}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            ThousandSeparatorInputFormatter(),
          ],
          decoration: const InputDecoration(
            labelText: 'Nominal Setoran (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(CurrencyUtils.parseRupiah(controller.text)),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount != null && amount > 0) {
      await provider.topUpSavingGoal(goal, amount);
    }
  }

  Future<void> _confirmResetData(
    BuildContext context,
    ProfileProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Semua Data'),
        content: const Text(
          'Semua akun, transaksi, anggaran, dan target tabungan akan dihapus untuk mengulang pengaturan awal. Lanjutkan?',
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
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.resetAllData();
      if (!context.mounted) return;
      await context.read<AuthProvider>().reload();
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/onboarding', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;
    final user = provider.user;
    final displayName =
        (user?.fullName.trim().isNotEmpty == true)
            ? user!.fullName.trim()
            : 'Pengguna DompetKu';
    final initial = displayName[0].toUpperCase();
    final isFamily = provider.isFamilyMode;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text(
          'Profil & Pengaturan',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 16),

        // Profile Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.navyHero,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.emeraldMint.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.emeraldMint.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.emeraldMint,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isFamily
                          ? 'Mode Keluarga • Rumus 60/20/20'
                          : 'Mode Pribadi • Rumus 50/30/20',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => _showEditProfileDialog(context, provider),
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, size: 15, color: Colors.white),
                        SizedBox(width: 5),
                        Text(
                          'Ubah',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Mode Pengelolaan Keuangan
        const Text(
          'Mode Pengelolaan Keuangan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFamily
                      ? 'Mode Keluarga aktif: catat tag anggota keluarga (Bersama, Suami, Istri, Anak) & rumus 60/20/20.'
                      : 'Mode Pribadi aktif: pencatatan ringkas untuk sendiri & rumus 50/30/20.',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileModeTile(
                        icon: Icons.person_rounded,
                        title: 'Pribadi',
                        subtitle: 'Rumus 50/30/20',
                        selected: !isFamily,
                        onTap: () => provider.setProfileMode(false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ProfileModeTile(
                        icon: Icons.groups_rounded,
                        title: 'Keluarga',
                        subtitle: 'Rumus 60/20/20',
                        selected: isFamily,
                        onTap: () => provider.setProfileMode(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Tema Aplikasi
        const Text(
          'Tampilan Tema',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final item in const [
                  ('SYSTEM', 'Sistem'),
                  ('LIGHT', 'Terang'),
                  ('DARK', 'Gelap'),
                ]) ...[
                  Expanded(
                    child: ChoiceChip(
                      label: Center(
                        child: Text(item.$2, style: const TextStyle(fontSize: 12)),
                      ),
                      selected: themeProvider.themeModeKey == item.$1,
                      onSelected: (_) => themeProvider.setThemeMode(item.$1),
                    ),
                  ),
                  if (item.$1 != 'DARK') const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Target Tabungan
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Target Tabungan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () => _showAddGoalDialog(context, provider),
              icon: Icon(Icons.add_rounded, size: 16, color: colors.emeraldMint),
              label: Text(
                'Tambah Target',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.emeraldMint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (provider.savingGoals.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Belum ada target tabungan. Buat target untuk dana darurat atau rencana masa depan.',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          for (final goal in provider.savingGoals)
            _SavingGoalCard(
              goal: goal,
              onTopUp: () => _showTopUpGoalDialog(context, provider, goal),
              onDelete: () => provider.deleteSavingGoal(goal),
            ),
        const SizedBox(height: 20),

        // Preferensi Notifikasi
        const Text(
          'Preferensi Pengingat',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text(
                  'Peringatan Batas Anggaran (80%)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                value: provider.notificationPrefs.budgetAlertEnabled,
                onChanged: provider.toggleNotificationBudget,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Peringatan Melebihi Anggaran',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                value: provider.notificationPrefs.overspendingAlertEnabled,
                onChanged: provider.toggleNotificationOverspending,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text(
                  'Pengingat Catat Transaksi Harian',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
                value: provider.notificationPrefs.dailyReminderEnabled,
                onChanged: provider.toggleNotificationDailyReminder,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        OutlinedButton.icon(
          onPressed: () => _confirmResetData(context, provider),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.expense,
            side: BorderSide(color: colors.expense.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text(
            'Reset Semua Data & Ulang Onboarding',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _ProfileModeTile extends StatelessWidget {
  const _ProfileModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.primary.withValues(alpha: 0.08)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          width: selected ? 1.8 : 1,
          color: selected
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
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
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

class _SavingGoalCard extends StatelessWidget {
  const _SavingGoalCard({
    required this.goal,
    required this.onTopUp,
    required this.onDelete,
  });

  final SavingGoalModel goal;
  final VoidCallback onTopUp;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.dompetKuColors;
    final progress = goal.targetAmount > 0
        ? (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0)
        : 0.0;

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${goal.currentAmount.toRupiah()} / ${goal.targetAmount.toRupiah()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onTopUp,
                  child: const Text('+ Nabung'),
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: colors.expense,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                color: colors.emeraldMint,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(progress * 100).round()}% • Target: ${goal.targetDate}',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
