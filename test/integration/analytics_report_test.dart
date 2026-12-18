import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:my_wallet/features/accounts/domain/entities/account_entity.dart';
import 'package:my_wallet/features/insights/data/repositories/analytics_repository.dart';
import 'package:my_wallet/features/insights/data/services/csv_report_exporter.dart';
import 'package:my_wallet/features/insights/domain/entities/financial_report.dart';
import 'package:my_wallet/features/transactions/data/repositories/category_repository_impl.dart';
import 'package:my_wallet/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:my_wallet/features/transactions/domain/entities/transaction_entity.dart';
import 'package:my_wallet/features/transactions/domain/usecases/save_transaction_usecase.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl catRepo;
  late TransactionRepositoryImpl txRepo;
  late SaveTransactionUseCase saveTx;
  late AnalyticsRepository analyticsRepo;

  setUp(() {
    db = AppDatabase.forTesting(openInMemoryDatabase());
    accountRepo = AccountRepositoryImpl(db);
    catRepo = CategoryRepositoryImpl(db);
    txRepo = TransactionRepositoryImpl(db);
    saveTx = SaveTransactionUseCase(
      transactionRepository: txRepo,
      categoryRepository: catRepo,
    );
    analyticsRepo = AnalyticsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('excludes Transfer from Income/Expense and calculates Savings Rate & Breakdown accurately', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA Utama',
      type: AccountType.bank,
      openingBalance: 10000000,
    );
    final gopay = await accountRepo.createAccount(
      name: 'GoPay',
      type: AccountType.ewallet,
      openingBalance: 500000,
    );

    // December 2026: Income 10.000.000, Expense 4.500.000, Transfer 500.000
    await saveTx.execute(
      type: TransactionType.income,
      amount: 10000000,
      accountId: bca,
      categoryId: 'cat_inc_salary',
      transactionDate: DateTime(2026, 12, 1, 9, 0),
    );
    await saveTx.execute(
      type: TransactionType.expense,
      amount: 3000000,
      accountId: bca,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 12, 10, 12, 0),
    );
    await saveTx.execute(
      type: TransactionType.expense,
      amount: 1500000,
      accountId: bca,
      categoryId: 'cat_exp_bills',
      transactionDate: DateTime(2026, 12, 15, 10, 0),
    );
    await saveTx.execute(
      type: TransactionType.transfer,
      amount: 500000,
      accountId: bca,
      toAccountId: gopay,
      transactionDate: DateTime(2026, 12, 17, 19, 0),
    );

    final summary = await analyticsRepo
        .watchPeriodSummary(ReportPeriodType.monthly, DateTime(2026, 12, 18))
        .first;

    expect(summary.totalIncome, 10000000);
    expect(summary.totalExpense, 4500000);
    expect(summary.netCashFlow, 5500000);
    expect(summary.savingsRate, closeTo(55.0, 0.001));
    expect(summary.expenseBreakdown.length, 2);
    expect(summary.expenseBreakdown.first.categoryId, 'cat_exp_food');
    expect(
      summary.expenseBreakdown.fold<double>(0, (s, i) => s + i.percentage),
      closeTo(100.0, 0.01),
    );

    // Empty month -> savingsRate must be null (no division by zero)
    final janSummary = await analyticsRepo
        .watchPeriodSummary(ReportPeriodType.monthly, DateTime(2026, 1, 15))
        .first;
    expect(janSummary.totalIncome, 0);
    expect(janSummary.savingsRate, isNull);

    // 6-month trends returns exactly 6 chronological points ending Dec 2026
    final trends = await analyticsRepo
        .watchMonthlyTrends(monthsCount: 6, endDate: DateTime(2026, 12, 18))
        .first;
    expect(trends.length, 6);
    expect(trends.last.income, 10000000);
    expect(trends.last.expense, 4500000);
  });

  test('CsvReportSerializer produces UTF-8 BOM and escapes commas/quotes per RFC 4180', () {
    final tx = TransactionEntity(
      id: 'tx_1',
      type: TransactionType.expense,
      amount: 85000,
      accountId: 'acc_1',
      accountName: 'GoPay',
      categoryId: 'cat_exp_food',
      categoryName: 'Makanan & Minuman',
      transactionDate: DateTime(2026, 12, 18, 12, 30),
      note: 'Kopi, "Croissant" & Teh',
      createdAt: 0,
      updatedAt: 0,
    );

    final csvOutput = CsvReportSerializer.serializeTransactions([tx]);
    expect(csvOutput.startsWith(CsvReportSerializer.utf8Bom), isTrue);
    expect(csvOutput.contains('-85000'), isTrue);
    expect(csvOutput.contains('"Kopi, ""Croissant"" & Teh"'), isTrue);
  });
}
