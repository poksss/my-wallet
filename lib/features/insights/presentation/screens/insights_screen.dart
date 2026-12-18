import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../domain/entities/financial_report.dart';
import '../providers/insights_providers.dart';
import '../widgets/income_vs_expense_chart.dart';
import '../widgets/spending_trend_chart.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthSummaryAsync = ref.watch(
      reportSummaryProvider(
        (period: ReportPeriodType.monthly, referenceDate: monthStart),
      ),
    );
    final trendsAsync = ref.watch(monthlyTrends6Provider);
    final nwAsync = ref.watch(netWorthHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(RouteNames.financialReports),
            icon: const Icon(Icons.summarize_outlined, size: 18),
            label: const Text('Laporan'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Financial Planning Hub (Phase 4)
          Row(
            children: [
              Expanded(
                child: _PlanningHubTile(
                  icon: Icons.pie_chart_outline_rounded,
                  label: 'Budgets',
                  color: semantic.warning,
                  backgroundColor: semantic.warningSoft,
                  onTap: () => context.push(RouteNames.budgets),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PlanningHubTile(
                  icon: Icons.flag_outlined,
                  label: 'Goals',
                  color: semantic.income,
                  backgroundColor: semantic.incomeSoft,
                  onTap: () => context.push(RouteNames.goals),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _PlanningHubTile(
                  icon: Icons.account_balance_outlined,
                  label: 'Net Worth',
                  color: semantic.transfer,
                  backgroundColor: semantic.transferSoft,
                  onTap: () => context.push(RouteNames.netWorth),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Savings Rate & Report CTA
          monthSummaryAsync.when(
            loading: () => const AppCard(
              child: SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (err, _) => AppCard(child: Text('Error: $err')),
            data: (summary) => AppCard(
              onTap: () => context.push(RouteNames.financialReports),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: semantic.incomeSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      FinancialMath.formatPercent(
                        summary.savingsRate,
                        decimals: 0,
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: semantic.income,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Savings Rate Bulan Ini',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary.savingsRate == null
                              ? 'Belum ada pemasukan bulan ini.'
                              : summary.savingsRate! >= 20
                                  ? 'Sehat! Di atas target tabungan minimal 20%.'
                                  : 'Coba tingkatkan rasio tabungan menuju 20%+.',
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
            ),
          ),
          const SizedBox(height: 14),

          // Income vs Expense 6-Month Bar Chart
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Income vs Expense (6 Bulan)',
                  style: theme.textTheme.titleMedium,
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

          // Spending Trends Line Chart
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Spending Trends (6 Bulan)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                trendsAsync.when(
                  loading: () => const SizedBox(
                    height: 150,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Text('Error: $err'),
                  data: (pts) => SpendingTrendChart(
                    points: pts,
                    masked: isPrivacy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Category Breakdown with Drill-Down
          monthSummaryAsync.maybeWhen(
            data: (summary) => AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Top Pengeluaran Bulan Ini',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Tap untuk detail',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (summary.expenseBreakdown.isEmpty)
                    Text(
                      'Belum ada pengeluaran bulan ini.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final item in summary.expenseBreakdown) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          ref
                              .read(transactionFilterProvider.notifier)
                              .setFilter(
                                TransactionFilter(
                                  type: TransactionType.expense,
                                  categoryId: item.categoryId,
                                ),
                              );
                          context.go(RouteNames.activity);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    IconColorHelper.categoryIcon(item.icon),
                                    size: 18,
                                    color:
                                        IconColorHelper.parseHex(item.colorHex),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.categoryName,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  AmountText(
                                    amount: item.amount,
                                    masked: isPrivacy,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    FinancialMath.formatPercent(
                                      item.percentage,
                                      decimals: 0,
                                    ),
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  minHeight: 7,
                                  value: (item.percentage / 100).clamp(0, 1),
                                  color:
                                      IconColorHelper.parseHex(item.colorHex),
                                  backgroundColor: semantic.surfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),

          // Net Worth Snapshot Summary
          nwAsync.maybeWhen(
            data: (pts) {
              final latest = pts.lastOrNull;
              if (latest == null) return const SizedBox.shrink();
              return AppCard(
                onTap: () => context.push(RouteNames.netWorth),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Posisi Net Worth Saat Ini',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          AmountText(
                            amount: latest.netWorth,
                            masked: isPrivacy,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${pts.length} titik data historis • Kelola Aset, Liabilitas & Snapshot',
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
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _PlanningHubTile extends StatelessWidget {
  const _PlanningHubTile({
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
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
