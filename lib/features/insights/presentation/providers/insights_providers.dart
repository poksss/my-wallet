import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/analytics_repository.dart';
import '../../data/services/csv_report_exporter.dart';
import '../../domain/entities/financial_report.dart';

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  return AnalyticsRepository(ref.watch(appDatabaseProvider));
});

final csvReportExporterProvider = Provider<CsvReportExporter>((ref) {
  return CsvReportExporter();
});

class DashboardPeriodNotifier extends Notifier<ReportPeriodType> {
  @override
  ReportPeriodType build() => ReportPeriodType.monthly;

  void setPeriod(ReportPeriodType period) => state = period;
}

final dashboardPeriodProvider =
    NotifierProvider<DashboardPeriodNotifier, ReportPeriodType>(
  DashboardPeriodNotifier.new,
);

final dashboardSummaryProvider = StreamProvider<PeriodFinancialSummary>((ref) {
  final period = ref.watch(dashboardPeriodProvider);
  return ref
      .watch(analyticsRepositoryProvider)
      .watchPeriodSummary(period, DateTime.now());
});

final monthlyTrends6Provider =
    StreamProvider<List<MonthlyCashFlowPoint>>((ref) {
  return ref
      .watch(analyticsRepositoryProvider)
      .watchMonthlyTrends(monthsCount: 6);
});

final netWorthHistoryProvider =
    StreamProvider<List<NetWorthHistoryPoint>>((ref) {
  return ref.watch(analyticsRepositoryProvider).watchNetWorthHistory(limit: 12);
});

typedef ReportQuery = ({ReportPeriodType period, DateTime referenceDate});

final reportSummaryProvider =
    StreamProvider.family<PeriodFinancialSummary, ReportQuery>((ref, query) {
  return ref
      .watch(analyticsRepositoryProvider)
      .watchPeriodSummary(query.period, query.referenceDate);
});
