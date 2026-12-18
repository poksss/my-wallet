import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';
import '../../domain/entities/financial_report.dart';

class AnalyticsRepository {
  const AnalyticsRepository(this._db);

  final AppDatabase _db;

  ({({int startMs, int endMs}) current, ({int startMs, int endMs}) previous})
      _resolvePeriodRanges(ReportPeriodType period, DateTime ref) {
    return switch (period) {
      ReportPeriodType.daily => (
          current: AppDateUtils.dayRangeUtcMs(ref),
          previous: AppDateUtils.dayRangeUtcMs(
            DateTime(ref.year, ref.month, ref.day - 1),
          ),
        ),
      ReportPeriodType.monthly => (
          current: AppDateUtils.monthRangeUtcMs(ref.year, ref.month),
          previous: AppDateUtils.monthRangeUtcMs(ref.year, ref.month - 1),
        ),
      ReportPeriodType.yearly => (
          current: AppDateUtils.yearRangeUtcMs(ref.year),
          previous: AppDateUtils.yearRangeUtcMs(ref.year - 1),
        ),
    };
  }

  /// Reactively computes cash flow summary, savings rate, period-over-period change,
  /// and category breakdowns. Explicitly excludes `type = 'transfer'`.
  Stream<PeriodFinancialSummary> watchPeriodSummary(
    ReportPeriodType period,
    DateTime referenceDate,
  ) {
    final ranges = _resolvePeriodRanges(period, referenceDate);

    // Watch triggers on any change to transactions or categories.
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {_db.transactions, _db.categories},
        )
        .watch()
        .asyncMap((_) async {
          final currentTotals = await _queryIncomeExpenseTotals(
            ranges.current.startMs,
            ranges.current.endMs,
          );
          final prevTotals = await _queryIncomeExpenseTotals(
            ranges.previous.startMs,
            ranges.previous.endMs,
          );
          final expenseBreakdown = await _queryCategoryBreakdown(
            type: 'expense',
            startMs: ranges.current.startMs,
            endMs: ranges.current.endMs,
            grandTotal: currentTotals.expense,
          );
          final incomeBreakdown = await _queryCategoryBreakdown(
            type: 'income',
            startMs: ranges.current.startMs,
            endMs: ranges.current.endMs,
            grandTotal: currentTotals.income,
          );

          return PeriodFinancialSummary(
            totalIncome: currentTotals.income,
            totalExpense: currentTotals.expense,
            previousIncome: prevTotals.income,
            previousExpense: prevTotals.expense,
            savingsRate: FinancialMath.savingsRate(
              income: currentTotals.income,
              expense: currentTotals.expense,
            ),
            incomeChangePercent: FinancialMath.percentageChange(
              current: currentTotals.income,
              previous: prevTotals.income,
            ),
            expenseChangePercent: FinancialMath.percentageChange(
              current: currentTotals.expense,
              previous: prevTotals.expense,
            ),
            expenseBreakdown: expenseBreakdown,
            incomeBreakdown: incomeBreakdown,
          );
        });
  }

  /// Reactively computes a series of N monthly Income vs Expense points ending at [endDate].
  Stream<List<MonthlyCashFlowPoint>> watchMonthlyTrends({
    int monthsCount = 6,
    DateTime? endDate,
  }) {
    final anchor = endDate ?? DateTime.now();

    return _db
        .customSelect('SELECT 1', readsFrom: {_db.transactions})
        .watch()
        .asyncMap((_) async {
          final points = <MonthlyCashFlowPoint>[];
          for (var i = monthsCount - 1; i >= 0; i--) {
            final target = DateTime(anchor.year, anchor.month - i, 1);
            final range =
                AppDateUtils.monthRangeUtcMs(target.year, target.month);
            final totals =
                await _queryIncomeExpenseTotals(range.startMs, range.endMs);
            points.add(
              MonthlyCashFlowPoint(
                year: target.year,
                month: target.month,
                label: DateFormat('MMM', 'id_ID').format(target),
                income: totals.income,
                expense: totals.expense,
              ),
            );
          }
          return points;
        });
  }

  /// Reactively loads historical net worth snapshots and appends the live current point.
  Stream<List<NetWorthHistoryPoint>> watchNetWorthHistory({int limit = 12}) {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.netWorthSnapshots,
            _db.accounts,
            _db.transactions,
            _db.assets,
            _db.liabilities,
          },
        )
        .watch()
        .asyncMap((_) async {
          final snapshotRows = await (_db.select(_db.netWorthSnapshots)
                ..orderBy([(s) => OrderingTerm.desc(s.snapshotDate)])
                ..limit(limit))
              .get();

          final points = snapshotRows.reversed.map((row) {
            final parsed = AppDateUtils.parseIsoDate(row.snapshotDate);
            return NetWorthHistoryPoint(
              dateIso: row.snapshotDate,
              label: DateFormat('MMM yy', 'id_ID').format(parsed),
              liquidAssets: row.liquidAssets,
              otherAssets: row.otherAssets,
              totalLiabilities: row.totalLiabilities,
              netWorth: row.netWorth,
            );
          }).toList();

          // Compute live current net worth (anti double-counting: Accounts + Assets - Liabilities)
          final live = await _computeLiveNetWorth();
          final todayIso = AppDateUtils.toIsoDate(DateTime.now());
          if (points.isEmpty || points.last.dateIso != todayIso) {
            points.add(
              NetWorthHistoryPoint(
                dateIso: todayIso,
                label: 'Kini',
                liquidAssets: live.liquid,
                otherAssets: live.other,
                totalLiabilities: live.liabilities,
                netWorth: live.netWorth,
              ),
            );
          } else {
            points[points.length - 1] = NetWorthHistoryPoint(
              dateIso: todayIso,
              label: 'Kini',
              liquidAssets: live.liquid,
              otherAssets: live.other,
              totalLiabilities: live.liabilities,
              netWorth: live.netWorth,
            );
          }

          return points;
        });
  }

  Future<({int income, int expense})> _queryIncomeExpenseTotals(
    int startMs,
    int endMs,
  ) async {
    final row = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      WHERE transaction_date >= ? AND transaction_date < ?
        AND type IN ('income', 'expense')
      ''',
      variables: [Variable.withInt(startMs), Variable.withInt(endMs)],
      readsFrom: {_db.transactions},
    ).getSingle();

    return (
      income: row.read<int>('total_income'),
      expense: row.read<int>('total_expense'),
    );
  }

  Future<List<CategoryBreakdownItem>> _queryCategoryBreakdown({
    required String type,
    required int startMs,
    required int endMs,
    required int grandTotal,
  }) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        c.id AS category_id,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color_hex AS category_color_hex,
        SUM(t.amount) AS total_amount,
        COUNT(t.id) AS tx_count
      FROM transactions t
      INNER JOIN categories c ON c.id = t.category_id
      WHERE t.type = ?
        AND t.transaction_date >= ?
        AND t.transaction_date < ?
      GROUP BY c.id, c.name, c.icon, c.color_hex
      ORDER BY total_amount DESC
      ''',
      variables: [
        Variable.withString(type),
        Variable.withInt(startMs),
        Variable.withInt(endMs),
      ],
      readsFrom: {_db.transactions, _db.categories},
    ).get();

    return rows.map((row) {
      final amount = row.read<int>('total_amount');
      final pct = grandTotal > 0 ? (amount * 100.0) / grandTotal : 0.0;
      return CategoryBreakdownItem(
        categoryId: row.read<String>('category_id'),
        categoryName: row.read<String>('category_name'),
        icon: row.read<String>('category_icon'),
        colorHex: row.read<String>('category_color_hex'),
        amount: amount,
        percentage: pct,
        transactionCount: row.read<int>('tx_count'),
      );
    }).toList();
  }

  Future<({int liquid, int other, int liabilities, int netWorth})>
      _computeLiveNetWorth() async {
    final liquidRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(v.current_balance), 0) AS total_liquid
      FROM accounts a
      INNER JOIN v_account_balances v ON v.account_id = a.id
      WHERE a.include_in_net_worth = 1
      ''',
      readsFrom: {_db.accounts, _db.transactions},
    ).getSingle();

    final otherRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(current_value), 0) AS total_other
      FROM assets
      WHERE is_active = 1 AND include_in_net_worth = 1
      ''',
      readsFrom: {_db.assets},
    ).getSingle();

    final liabRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(remaining_amount), 0) AS total_liabilities
      FROM liabilities
      WHERE is_active = 1 AND include_in_net_worth = 1
      ''',
      readsFrom: {_db.liabilities},
    ).getSingle();

    final liquid = liquidRow.read<int>('total_liquid');
    final other = otherRow.read<int>('total_other');
    final liabilities = liabRow.read<int>('total_liabilities');

    return (
      liquid: liquid,
      other: other,
      liabilities: liabilities,
      netWorth: liquid + other - liabilities,
    );
  }
}
