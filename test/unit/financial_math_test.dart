import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/core/utils/currency_formatter.dart';
import 'package:my_wallet/core/utils/date_utils.dart';
import 'package:my_wallet/core/utils/financial_math.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats positive, negative, zero, and masked IDR accurately', () {
      expect(CurrencyFormatter.formatIdr(0), 'Rp0');
      expect(CurrencyFormatter.formatIdr(12500000), 'Rp12.500.000');
      expect(CurrencyFormatter.formatIdr(-85000), '-Rp85.000');
      expect(CurrencyFormatter.formatIdr(1000000, masked: true), 'Rp ••••••');
    });

    test('formats signed and compact IDR accurately', () {
      expect(CurrencyFormatter.formatSignedIdr(1500000), '+Rp1.500.000');
      expect(CurrencyFormatter.formatSignedIdr(-120000), '-Rp120.000');
      expect(CurrencyFormatter.formatSignedIdr(0), 'Rp0');
      expect(CurrencyFormatter.formatCompactIdr(12500000), 'Rp12,5 jt');
      expect(CurrencyFormatter.formatCompactIdr(1500000000), 'Rp1,5 M');
      expect(CurrencyFormatter.formatCompactIdr(750000), 'Rp750 rb');
    });

    test('parses formatted IDR strings safely to integer', () {
      expect(CurrencyFormatter.parseIdr('Rp 1.250.000'), 1250000);
      expect(CurrencyFormatter.parseIdr(''), 0);
      expect(CurrencyFormatter.parseIdr('abc'), 0);
    });
  });

  group('FinancialMath', () {
    test('calculates savingsRate safely including zero income and deficit', () {
      expect(FinancialMath.savingsRate(income: 10000000, expense: 4500000), 55.0);
      expect(FinancialMath.savingsRate(income: 10000000, expense: 10000000), 0.0);
      expect(FinancialMath.savingsRate(income: 5000000, expense: 6000000), -20.0);
      expect(FinancialMath.savingsRate(income: 0, expense: 500000), isNull);
    });

    test('classifies budget usage thresholds accurately', () {
      expect(FinancialMath.classifyBudgetStatus(79.9), BudgetStatus.onTrack);
      expect(FinancialMath.classifyBudgetStatus(80.0), BudgetStatus.warning);
      expect(FinancialMath.classifyBudgetStatus(100.0), BudgetStatus.warning);
      expect(FinancialMath.classifyBudgetStatus(100.1), BudgetStatus.exceeded);
    });

    test('calculates percentageChange safely when previous is zero', () {
      expect(FinancialMath.percentageChange(current: 150, previous: 100), 50.0);
      expect(FinancialMath.percentageChange(current: 150, previous: 0), isNull);
    });

    test('calculates requiredMonthlySaving and handles past deadlines', () {
      final now = DateTime(2026, 12, 18);
      expect(
        FinancialMath.requiredMonthlySaving(
          remainingAmount: 12000000,
          targetDate: DateTime(2027, 12, 18),
          now: now,
        ),
        greaterThan(0),
      );
      expect(
        FinancialMath.requiredMonthlySaving(
          remainingAmount: 0,
          targetDate: DateTime(2027, 12, 18),
          now: now,
        ),
        0,
      );
      expect(
        FinancialMath.requiredMonthlySaving(
          remainingAmount: 5000000,
          targetDate: DateTime(2026, 12, 1),
          now: now,
        ),
        isNull,
      );
    });
  });

  group('AppDateUtils', () {
    test('converts ISO dates round-trip without timezone shift', () {
      final d = DateTime(2026, 12, 18);
      expect(AppDateUtils.toIsoDate(d), '2026-12-18');
      expect(AppDateUtils.parseIsoDate('2026-12-18'), d);
    });

    test('produces half-open month range including leap year February', () {
      final feb2028 = AppDateUtils.monthRangeUtcMs(2028, 2);
      final diffDays = (feb2028.endMs - feb2028.startMs) ~/ Duration.millisecondsPerDay;
      expect(diffDays, 29);
    });
  });
}
