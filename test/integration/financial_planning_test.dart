import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/core/utils/financial_math.dart';
import 'package:my_wallet/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:my_wallet/features/accounts/domain/entities/account_entity.dart';
import 'package:my_wallet/features/budgets/data/repositories/budget_repository.dart';
import 'package:my_wallet/features/goals/data/repositories/goal_repository.dart';
import 'package:my_wallet/features/goals/domain/entities/goal_entities.dart';
import 'package:my_wallet/features/net_worth/data/repositories/net_worth_repository.dart';
import 'package:my_wallet/features/net_worth/domain/entities/net_worth_entities.dart';
import 'package:my_wallet/features/transactions/data/repositories/category_repository_impl.dart';
import 'package:my_wallet/features/transactions/data/repositories/recurring_repository.dart';
import 'package:my_wallet/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:my_wallet/features/transactions/domain/entities/recurring_transaction_entity.dart';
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
  late BudgetRepository budgetRepo;
  late NetWorthRepository netWorthRepo;
  late GoalRepository goalRepo;
  late RecurringRepository recurringRepo;

  setUp(() {
    db = AppDatabase.forTesting(openInMemoryDatabase());
    accountRepo = AccountRepositoryImpl(db);
    catRepo = CategoryRepositoryImpl(db);
    txRepo = TransactionRepositoryImpl(db);
    saveTx = SaveTransactionUseCase(
      transactionRepository: txRepo,
      categoryRepository: catRepo,
    );
    budgetRepo = BudgetRepository(db);
    netWorthRepo = NetWorthRepository(db);
    goalRepo = GoalRepository(db);
    recurringRepo = RecurringRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('Budgets: tracks overall & category progress, overspending, and copies from previous month without duplicates', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 10000000,
    );

    // Overall budget 5.000.000 & Food budget 1.000.000 for Dec 2026
    await budgetRepo.upsertBudget(
      year: 2026,
      month: 12,
      limitAmount: 5000000,
    );
    await budgetRepo.upsertBudget(
      categoryId: 'cat_exp_food',
      year: 2026,
      month: 12,
      limitAmount: 1000000,
    );

    // Upsert same overall budget updates limit instead of throwing unique error
    await budgetRepo.upsertBudget(
      year: 2026,
      month: 12,
      limitAmount: 4000000,
    );

    // Spend 1.200.000 on Food (120% -> exceeded) and 2.200.000 on Bills
    await saveTx.execute(
      type: TransactionType.expense,
      amount: 1200000,
      accountId: bca,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 12, 5, 12, 0),
    );
    await saveTx.execute(
      type: TransactionType.expense,
      amount: 2200000,
      accountId: bca,
      categoryId: 'cat_exp_bills',
      transactionDate: DateTime(2026, 12, 8, 10, 0),
    );

    final decBudgets = await budgetRepo.watchBudgetsForMonth(2026, 12).first;
    expect(decBudgets.length, 2);

    final overall = decBudgets.firstWhere((b) => b.isOverall);
    expect(overall.limitAmount, 4000000);
    expect(overall.spentAmount, 3400000); // 85% -> warning
    expect(overall.status, BudgetStatus.warning);

    final food = decBudgets.firstWhere((b) => b.categoryId == 'cat_exp_food');
    expect(food.spentAmount, 1200000);
    expect(food.overBudgetAmount, 200000);
    expect(food.status, BudgetStatus.exceeded);

    // Pre-create Food budget in Jan 2027, then copy from Dec 2026 -> only overall copied
    await budgetRepo.upsertBudget(
      categoryId: 'cat_exp_food',
      year: 2027,
      month: 1,
      limitAmount: 1500000,
    );
    final copied = await budgetRepo.copyFromPreviousMonth(2027, 1);
    expect(copied, 1);

    final janBudgets = await budgetRepo.watchBudgetsForMonth(2027, 1).first;
    expect(janBudgets.length, 2);
    expect(
      janBudgets.firstWhere((b) => b.categoryId == 'cat_exp_food').limitAmount,
      1500000,
    );
    expect(janBudgets.firstWhere((b) => b.isOverall).limitAmount, 4000000);
  });

  test('Net Worth anti double-counting: Liquid + Other - Liabilities, Goals never inflate Net Worth, snapshot upsert works', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 12500000,
    );
    await accountRepo.createAccount(
      name: 'Rekening Titipan',
      type: AccountType.bank,
      openingBalance: 5000000,
      includeInNetWorth: false,
    );
    await netWorthRepo.createAsset(
      name: 'Emas Antam 10g',
      category: AssetCategory.gold,
      purchaseValue: 13000000,
      currentValue: 15000000,
    );
    await netWorthRepo.createLiability(
      name: 'Cicilan Laptop',
      type: LiabilityType.installment,
      initialAmount: 6000000,
      remainingAmount: 2500000,
    );

    // Create a Financial Goal & add virtual contribution of 3.000.000
    final goalId = await goalRepo.createGoal(
      name: 'Dana Darurat',
      targetAmount: 10000000,
      linkedAccountId: bca,
    );
    await goalRepo.addContribution(
      goalId: goalId,
      amount: 3000000,
      contributionDate: DateTime(2026, 12, 18),
    );

    final summary = await netWorthRepo.getNetWorthSummary();
    expect(summary.liquidAssets, 12500000); // Rekening Titipan excluded
    expect(summary.otherAssets, 15000000);
    expect(summary.totalAssets, 27500000); // Goal NOT double-counted!
    expect(summary.totalLiabilities, 2500000);
    expect(summary.netWorth, 25000000);

    // Capture snapshot twice on the same day -> upserts 1 row
    await netWorthRepo.captureSnapshot(source: 'manual');
    await netWorthRepo.captureSnapshot(source: 'manual');
    final snapshots = await db.select(db.netWorthSnapshots).get();
    expect(snapshots.length, 1);
    expect(snapshots.first.netWorth, 25000000);
  });

  test('Backdated asset valuation does not overwrite newer current_value', () async {
    final assetId = await netWorthRepo.createAsset(
      name: 'Saham BBCA',
      category: AssetCategory.stock,
      purchaseValue: 10000000,
      currentValue: 12000000,
      acquiredDate: '2026-12-10',
    );

    // Insert backdated valuation (older than 2026-12-10)
    await netWorthRepo.addAssetValuation(
      assetId: assetId,
      valuationAmount: 10500000,
      valuationDate: '2026-11-01',
    );
    var asset = await netWorthRepo.watchAssetById(assetId).first;
    expect(asset!.currentValue, 12000000);

    // Insert newer valuation (2026-12-18) -> updates current_value
    await netWorthRepo.addAssetValuation(
      assetId: assetId,
      valuationAmount: 12800000,
      valuationDate: '2026-12-18',
    );
    asset = await netWorthRepo.watchAssetById(assetId).first;
    expect(asset!.currentValue, 12800000);
    expect(asset.unrealizedGainLoss, 2800000);
  });

  test('Liability partial payment preserves Net Worth on principal, reduces by interest, blocks overpayment, and marks paid off', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 10000000,
    );
    final liabId = await netWorthRepo.createLiability(
      name: 'Kartu Kredit',
      type: LiabilityType.creditCard,
      initialAmount: 3000000,
    );

    final before = await netWorthRepo.getNetWorthSummary();
    expect(before.netWorth, 7000000); // 10M - 3M

    // Pay 1.000.000 principal + 50.000 interest from BCA
    await netWorthRepo.recordLiabilityPayment(
      liabilityId: liabId,
      principalAmount: 1000000,
      interestAmount: 50000,
      payFromAccountId: bca,
      paymentDate: DateTime(2026, 12, 18),
    );

    final afterPartial = await netWorthRepo.getNetWorthSummary();
    expect(afterPartial.liquidAssets, 8950000); // 10M - 1.05M
    expect(afterPartial.totalLiabilities, 2000000); // 3M - 1M
    expect(afterPartial.netWorth, 6950000); // Delta = -50.000 (exact interest)

    // Overpayment > remaining (2.000.000) throws ValidationException
    expect(
      () => netWorthRepo.recordLiabilityPayment(
        liabilityId: liabId,
        principalAmount: 2500000,
        payFromAccountId: bca,
        paymentDate: DateTime(2026, 12, 19),
      ),
      throwsA(isA<ValidationException>()),
    );

    // Pay off remaining 2.000.000 -> isActive becomes false
    await netWorthRepo.recordLiabilityPayment(
      liabilityId: liabId,
      principalAmount: 2000000,
      payFromAccountId: bca,
      paymentDate: DateTime(2026, 12, 20),
    );
    final paidOff = await netWorthRepo.watchLiabilityById(liabId).first;
    expect(paidOff!.remainingAmount, 0);
    expect(paidOff.isActive, isFalse);
  });

  test('Financial Goals: contribution updates progress and auto-completes when collected >= target', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 10000000,
    );
    final savings = await accountRepo.createAccount(
      name: 'Tabungan Darurat',
      type: AccountType.savings,
      openingBalance: 0,
    );

    final goalId = await goalRepo.createGoal(
      name: 'Dana Darurat',
      targetAmount: 5000000,
      linkedAccountId: savings,
    );

    // First contribution with linked transfer from BCA -> Tabungan Darurat
    await goalRepo.addContribution(
      goalId: goalId,
      amount: 2000000,
      contributionDate: DateTime(2026, 12, 10),
      transferFromAccountId: bca,
    );

    var goal = await goalRepo.watchGoalById(goalId).first;
    expect(goal!.collectedAmount, 2000000);
    expect(goal.status, GoalStatus.active);
    expect((await accountRepo.getAccountById(bca))!.currentBalance, 8000000);
    expect((await accountRepo.getAccountById(savings))!.currentBalance, 2000000);

    // Second contribution completes target
    await goalRepo.addContribution(
      goalId: goalId,
      amount: 3000000,
      contributionDate: DateTime(2026, 12, 18),
      transferFromAccountId: bca,
    );

    goal = await goalRepo.watchGoalById(goalId).first;
    expect(goal!.collectedAmount, 5000000);
    expect(goal.status, GoalStatus.completed);
    expect(goal.completedAt, isNotNull);
  });

  test('Recurring Transactions: 3-month catch-up preserves Jan 31 anchor (Jan 31 -> Feb 28 -> Mar 31) and is idempotent', () async {
    final bca = await accountRepo.createAccount(
      name: 'BCA',
      type: AccountType.bank,
      openingBalance: 1000000,
    );

    await recurringRepo.createRecurring(
      title: 'Gaji Bulanan',
      type: TransactionType.income,
      amount: 10000000,
      accountId: bca,
      categoryId: 'cat_inc_salary',
      frequency: RecurringFrequency.monthly,
      startDate: '2026-01-31',
    );

    // Process due as of 2026-04-01 -> should generate Jan 31, Feb 28, Mar 31 (3 transactions)
    final createdFirst = await recurringRepo.processDueRecurring(
      today: DateTime(2026, 4, 1),
    );
    expect(createdFirst, 3);

    // Running again on the same day must be 100% idempotent
    final createdSecond = await recurringRepo.processDueRecurring(
      today: DateTime(2026, 4, 1),
    );
    expect(createdSecond, 0);

    final txs = await txRepo.watchTransactions(const TransactionFilter()).first;
    expect(txs.length, 3);

    final dates = txs
        .map((t) => '${t.transactionDate.year}-${t.transactionDate.month.toString().padLeft(2, '0')}-${t.transactionDate.day.toString().padLeft(2, '0')}')
        .toList()
      ..sort();
    expect(dates, ['2026-01-31', '2026-02-28', '2026-03-31']);

    // Next run date should now be clamped to April 30 (2026-04-30)
    final rules = await recurringRepo.watchRecurring().first;
    expect(rules.first.nextRunDate, '2026-04-30');
  });
}
