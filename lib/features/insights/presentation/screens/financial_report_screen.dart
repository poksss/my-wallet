import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../domain/entities/financial_report.dart';
import '../providers/insights_providers.dart';

class FinancialReportScreen extends ConsumerStatefulWidget {
  const FinancialReportScreen({super.key});

  @override
  ConsumerState<FinancialReportScreen> createState() =>
      _FinancialReportScreenState();
}

class _FinancialReportScreenState extends ConsumerState<FinancialReportScreen> {
  ReportPeriodType _mode = ReportPeriodType.monthly;
  DateTime _referenceDate = DateTime.now();
  bool _isExporting = false;

  void _stepPeriod(int delta) {
    setState(() {
      if (_mode == ReportPeriodType.monthly) {
        _referenceDate = DateTime(_referenceDate.year, _referenceDate.month + delta, 1);
      } else {
        _referenceDate = DateTime(_referenceDate.year + delta, 1, 1);
      }
    });
  }

  String get _periodLabel => _mode == ReportPeriodType.monthly
      ? AppDateUtils.formatMonthYear(_referenceDate.year, _referenceDate.month)
      : 'Tahun ${_referenceDate.year}';

  Future<void> _exportCsv() async {
    setState(() => _isExporting = true);
    try {
      final range = _mode == ReportPeriodType.monthly
          ? AppDateUtils.monthRangeUtcMs(_referenceDate.year, _referenceDate.month)
          : AppDateUtils.yearRangeUtcMs(_referenceDate.year);

      final transactions = await ref
          .read(transactionRepositoryProvider)
          .watchTransactions(
            TransactionFilter(
              startDateMs: range.startMs,
              endDateMs: range.endMs,
            ),
          )
          .first;

      final suffix = _mode == ReportPeriodType.monthly
          ? '${_referenceDate.year}_${_referenceDate.month.toString().padLeft(2, '0')}'
          : '${_referenceDate.year}';

      final savedPath = await ref
          .read(csvReportExporterProvider)
          .exportTransactionsCsv(
            transactions: transactions,
            suggestedFileName: 'laporan_keuangan_$suffix.csv',
          );

      if (mounted && savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Berhasil mengekspor ${transactions.length} transaksi ke CSV.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengekspor CSV: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final summaryAsync = ref.watch(
      reportSummaryProvider((period: _mode, referenceDate: _referenceDate)),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Report'),
        actions: [
          IconButton(
            tooltip: 'Ekspor CSV',
            onPressed: _isExporting ? null : _exportCsv,
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<ReportPeriodType>(
            segments: const [
              ButtonSegment(
                value: ReportPeriodType.monthly,
                label: Text('Bulanan'),
              ),
              ButtonSegment(
                value: ReportPeriodType.yearly,
                label: Text('Tahunan'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (set) => setState(() => _mode = set.first),
          ),
          const SizedBox(height: 12),

          // Period Stepper
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _stepPeriod(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(_periodLabel, style: theme.textTheme.titleMedium),
                IconButton(
                  onPressed: () => _stepPeriod(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          summaryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => AppCard(child: Text('Error: $err')),
            data: (summary) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  child: Column(
                    children: [
                      _ReportMetricRow(
                        label: 'Total Income',
                        amount: summary.totalIncome,
                        type: AmountSemanticType.income,
                        showSign: true,
                        deltaPercent: summary.incomeChangePercent,
                        masked: isPrivacy,
                      ),
                      const Divider(height: 20),
                      _ReportMetricRow(
                        label: 'Total Expense',
                        amount: -summary.totalExpense,
                        type: AmountSemanticType.expense,
                        showSign: true,
                        deltaPercent: summary.expenseChangePercent,
                        masked: isPrivacy,
                      ),
                      const Divider(height: 20),
                      _ReportMetricRow(
                        label: 'Net Cash Flow',
                        amount: summary.netCashFlow,
                        type: summary.netCashFlow >= 0
                            ? AmountSemanticType.income
                            : AmountSemanticType.expense,
                        showSign: true,
                        masked: isPrivacy,
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Savings Rate', style: theme.textTheme.bodyMedium),
                          Text(
                            FinancialMath.formatPercent(summary.savingsRate),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: (summary.savingsRate ?? 0) >= 0
                                  ? semantic.income
                                  : semantic.expense,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Text('EXPENSE BREAKDOWN', style: theme.textTheme.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  child: summary.expenseBreakdown.isEmpty
                      ? Text(
                          'Tidak ada pengeluaran pada periode ini.',
                          style: theme.textTheme.bodySmall,
                        )
                      : Column(
                          children: [
                            for (var i = 0;
                                i < summary.expenseBreakdown.length;
                                i++) ...[
                              if (i > 0) const Divider(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      summary.expenseBreakdown[i].categoryName,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  AmountText(
                                    amount: summary.expenseBreakdown[i].amount,
                                    masked: isPrivacy,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${FinancialMath.formatPercent(summary.expenseBreakdown[i].percentage, decimals: 1)})',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 16),

                Text('INCOME BREAKDOWN', style: theme.textTheme.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  child: summary.incomeBreakdown.isEmpty
                      ? Text(
                          'Tidak ada pemasukan pada periode ini.',
                          style: theme.textTheme.bodySmall,
                        )
                      : Column(
                          children: [
                            for (var i = 0;
                                i < summary.incomeBreakdown.length;
                                i++) ...[
                              if (i > 0) const Divider(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      summary.incomeBreakdown[i].categoryName,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                  ),
                                  AmountText(
                                    amount: summary.incomeBreakdown[i].amount,
                                    type: AmountSemanticType.income,
                                    masked: isPrivacy,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${FinancialMath.formatPercent(summary.incomeBreakdown[i].percentage, decimals: 1)})',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _isExporting ? null : _exportCsv,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    _isExporting
                        ? 'Mengekspor...'
                        : 'Ekspor Transaksi Periode Ini ke CSV',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMetricRow extends StatelessWidget {
  const _ReportMetricRow({
    required this.label,
    required this.amount,
    required this.type,
    this.showSign = false,
    this.deltaPercent,
    this.masked = false,
  });

  final String label;
  final int amount;
  final AmountSemanticType type;
  final bool showSign;
  final double? deltaPercent;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodyMedium),
            if (deltaPercent != null)
              Text(
                '${deltaPercent! >= 0 ? '+' : ''}${FinancialMath.formatPercent(deltaPercent)} vs periode lalu',
                style: theme.textTheme.labelSmall,
              ),
          ],
        ),
        AmountText(
          amount: amount,
          type: type,
          showSign: showSign,
          masked: masked,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
