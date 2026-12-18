import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../budgets/presentation/providers/budget_providers.dart';
import '../../../insights/domain/entities/financial_report.dart';
import '../../../insights/presentation/providers/insights_providers.dart';
import '../../../insights/presentation/widgets/expense_breakdown_chart.dart';
import '../../../insights/presentation/widgets/income_vs_expense_chart.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';

final _recentTransactionsProvider =
    StreamProvider<List<TransactionEntity>>((ref) {
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(const TransactionFilter(limit: 5));
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final period = ref.watch(dashboardPeriodProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final trendsAsync = ref.watch(monthlyTrends6Provider);
    final netWorthHistoryAsync = ref.watch(netWorthHistoryProvider);
    final totalAccountBalance = ref.watch(totalActiveAccountBalanceProvider);
    final recentAsync = ref.watch(_recentTransactionsProvider);
    final budgetsAsync = ref.watch(currentMonthBudgetsProvider);

    final nwList = netWorthHistoryAsync.value;
    final liveNetWorth = (nwList != null && nwList.isNotEmpty)
        ? nwList.last.netWorth
        : ref.watch(totalLiquidNetWorthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: isPrivacy ? 'Tampilkan saldo' : 'Sembunyikan saldo',
            onPressed: () => ref.read(privacyModeProvider.notifier).toggle(),
            icon: Icon(
              isPrivacy
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Ganti tema',
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(theme.brightness),
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home_fab',
        onPressed: () => context.push(RouteNames.transactionNew),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Hero Net Worth Card
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.push(RouteNames.netWorth),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.lightPrimary, AppColors.lightSecondary],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Kekayaan Bersih',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      summaryAsync.maybeWhen(
                        data: (s) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Savings ${FinancialMath.formatPercent(s.savingsRate, decimals: 0)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        orElse: () => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AmountText(
                    amount: liveNetWorth,
                    masked: isPrivacy,
                    colorOverride: Colors.white,
                    style: theme.textTheme.displaySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        'Total Saldo Rekening: ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      AmountText(
                        amount: totalAccountBalance,
                        masked: isPrivacy,
                        colorOverride: Colors.white,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Quick Actions
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Income',
                  color: semantic.income,
                  backgroundColor: semantic.incomeSoft,
                  onTap: () =>
                      context.push('${RouteNames.transactionNew}?type=income'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Expense',
                  color: semantic.expense,
                  backgroundColor: semantic.expenseSoft,
                  onTap: () =>
                      context.push('${RouteNames.transactionNew}?type=expense'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Transfer',
                  color: semantic.transfer,
                  backgroundColor: semantic.transferSoft,
                  onTap: () => context
                      .push('${RouteNames.transactionNew}?type=transfer'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Period Selector (Hari Ini / Bulan Ini / Tahun Ini)
          SegmentedButton<ReportPeriodType>(
            segments: [
              for (final p in ReportPeriodType.values)
                ButtonSegment(value: p, label: Text(p.label)),
            ],
            selected: {period},
            onSelectionChanged: (set) => ref
                .read(dashboardPeriodProvider.notifier)
                .setPeriod(set.first),
          ),
          const SizedBox(height: 14),

          // Cash Flow Summary
          summaryAsync.when(
            loading: () => const AppCard(
              child: SizedBox(
                height: 90,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (err, _) => AppCard(child: Text('Error: $err')),
            data: (summary) => Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pemasukan', style: theme.textTheme.bodySmall),
                            const SizedBox(height: 4),
                            AmountText(
                              amount: summary.totalIncome,
                              type: AmountSemanticType.income,
                              showSign: true,
                              masked: isPrivacy,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pengeluaran',
                                style: theme.textTheme.bodySmall),
                            const SizedBox(height: 4),
                            AmountText(
                              amount: -summary.totalExpense,
                              type: AmountSemanticType.expense,
                              showSign: true,
                              masked: isPrivacy,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  backgroundColor: theme.colorScheme.primaryContainer,
                  borderColor: Colors.transparent,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Cash Flow (${period.label})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      AmountText(
                        amount: summary.netCashFlow,
                        showSign: true,
                        masked: isPrivacy,
                        colorOverride: summary.netCashFlow >= 0
                            ? theme.colorScheme.primary
                            : semantic.expense,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Expense Breakdown Donut Chart
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Expense Breakdown',
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            period.label,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ExpenseBreakdownChart(
                        items: summary.expenseBreakdown,
                        totalExpense: summary.totalExpense,
                        masked: isPrivacy,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Income vs Expense 6-Month Chart
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Income vs Expense',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text('6 Bulan Terakhir', style: theme.textTheme.bodySmall),
                  ],
                ),
                const SizedBox(height: 14),
                trendsAsync.when(
                  loading: () => const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Text('Error: $err'),
                  data: (pts) => IncomeVsExpenseChart(
                    points: pts,
                    masked: isPrivacy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Budget Progress Highlight (Phase 4)
          budgetsAsync.maybeWhen(
            data: (budgets) {
              if (budgets.isEmpty) {
                return AppCard(
                  onTap: () => context.push(RouteNames.budgets),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: semantic.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.pie_chart_outline_rounded,
                          color: semantic.warning,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Atur Anggaran Bulan Ini',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              'Pantau batas pengeluaran bulanan & per kategori',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: semantic.textSecondary,
                      ),
                    ],
                  ),
                );
              }
              final highlight = budgets.firstWhere(
                (b) => b.isOverall,
                orElse: () => budgets.first,
              );
              final barColor = switch (highlight.status) {
                BudgetStatus.onTrack => semantic.income,
                BudgetStatus.warning => semantic.warning,
                BudgetStatus.exceeded => semantic.expense,
              };
              return AppCard(
                onTap: () => context.push(RouteNames.budgets),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          highlight.isOverall
                              ? 'Anggaran Bulanan'
                              : 'Budget: ${highlight.categoryName ?? ''}',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          FinancialMath.formatPercent(
                            highlight.usagePercent,
                            decimals: 0,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: barColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: (highlight.usagePercent / 100).clamp(0, 1),
                        color: barColor,
                        backgroundColor: semantic.surfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text('Terpakai: ', style: theme.textTheme.bodySmall),
                            AmountText(
                              amount: highlight.spentAmount,
                              masked: isPrivacy,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text('Batas: ', style: theme.textTheme.bodySmall),
                            AmountText(
                              amount: highlight.limitAmount,
                              masked: isPrivacy,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(height: 20),

          // Recent Transactions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Transaksi Terbaru', style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: () => context.go(RouteNames.activity),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          recentAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => AppCard(child: Text('Error: $err')),
            data: (txs) {
              if (txs.isEmpty) {
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Belum Ada Transaksi',
                          style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        'Tambahkan rekening di tab Accounts lalu catat transaksi pertama Anda.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final tx in txs) ...[
                    TransactionTile(
                      transaction: tx,
                      masked: isPrivacy,
                      onTap: () =>
                          context.push(RouteNames.transactionDetail(tx.id)),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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
