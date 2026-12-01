import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:dompetku/core/theme/app_colors.dart';
import 'package:dompetku/core/utils/currency_utils.dart';
import 'package:dompetku/providers/reports_provider.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  Future<void> _exportCsv(
    BuildContext context,
    ReportsProvider provider,
  ) async {
    final csv = provider.buildCsvContent();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Data CSV (${provider.transactions.length} baris) disalin ke clipboard.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportsProvider>();
    final theme = Theme.of(context);
    final colors = context.dompetKuColors;

    return RefreshIndicator(
      onRefresh: provider.loadReports,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan & Analisis',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                    Text(
                      'Evaluasi performa keuangan dan arus kas',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _exportCsv(context, provider),
                icon: const Icon(Icons.share_rounded, size: 16),
                label: const Text('Ekspor CSV', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Period Chips
          Row(
            children: [
              for (var i = 0; i < ReportPeriod.values.length; i++) ...[
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    labelPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    label: Center(
                      child: Text(
                        ReportPeriod.values[i].displayName,
                        maxLines: 1,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    selected: provider.period == ReportPeriod.values[i],
                    onSelected: (_) =>
                        provider.setPeriod(ReportPeriod.values[i]),
                  ),
                ),
                if (i < ReportPeriod.values.length - 1)
                  const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Periode: ${provider.periodLabel}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Overview Cards
          Row(
            children: [
              Expanded(
                child: _ReportMetricCard(
                  label: 'Pemasukan',
                  amount: provider.totalIncome,
                  accent: colors.income,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetricCard(
                  label: 'Pengeluaran',
                  amount: provider.totalExpenses,
                  accent: colors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tabungan Bersih',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        provider.netSavings.toRupiah(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: provider.netSavings >= 0
                              ? colors.emeraldMint
                              : colors.expense,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.emeraldLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Rasio ${provider.savingsRate.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colors.emeraldMint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Trend Chart
          if (provider.trendDataPoints.isNotEmpty) ...[
            const Text(
              'Tren Arus Kas',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _TrendBarChart(
                  points: provider.trendDataPoints,
                  incomeColor: colors.income,
                  expenseColor: colors.expense,
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Category Breakdown
          const Text(
            'Proporsi Pengeluaran per Kategori',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (provider.categoryBreakdown.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Belum ada pengeluaran pada periode ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: provider.categoryBreakdown.map((item) {
                    final ratio = (item.percentage / 100.0).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '${item.totalAmount.toRupiah()} (${item.percentage.toStringAsFixed(0)}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              color: item.isHighest
                                  ? colors.expense
                                  : colors.emeraldMint,
                            ),
                          ),
                          if (item.allocatedBudget > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                'Anggaran: ${item.allocatedBudget.toRupiah()}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          // Family Breakdown
          if (provider.isFamilyMode &&
              provider.familyMemberBreakdown.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Pengeluaran per Anggota Keluarga',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: provider.familyMemberBreakdown.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${m.memberName} (${m.transactionCount}x)',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${m.totalAmount.toRupiah()} (${m.percentage.toStringAsFixed(0)}%)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colors.emeraldMint,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],

          // Insights
          if (provider.insights.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              'Wawasan Keuangan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: provider.insights.map((insight) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: colors.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              insight,
                              style: const TextStyle(fontSize: 12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportMetricCard extends StatelessWidget {
  const _ReportMetricCard({
    required this.label,
    required this.amount,
    required this.accent,
  });

  final String label;
  final int amount;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount.toRupiah(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendBarChart extends StatelessWidget {
  const _TrendBarChart({
    required this.points,
    required this.incomeColor,
    required this.expenseColor,
  });

  final List<TrendDataPoint> points;
  final Color incomeColor;
  final Color expenseColor;

  @override
  Widget build(BuildContext context) {
    var maxValue = 1;
    for (final p in points) {
      if (p.income > maxValue) maxValue = p.income;
      if (p.expense > maxValue) maxValue = p.expense;
    }

    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: points.map((p) {
          final incHeight = (p.income / maxValue) * 80.0;
          final expHeight = (p.expense / maxValue) * 80.0;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 6,
                      height: incHeight.clamp(3.0, 80.0),
                      decoration: BoxDecoration(
                        color: incomeColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Container(
                      width: 6,
                      height: expHeight.clamp(3.0, 80.0),
                      decoration: BoxDecoration(
                        color: expenseColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  p.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
