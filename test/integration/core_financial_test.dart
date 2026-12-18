import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:my_wallet/features/accounts/domain/entities/account_entity.dart';
import 'package:my_wallet/features/transactions/data/repositories/category_repository_impl.dart';
import 'package:my_wallet/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:my_wallet/features/transactions/domain/entities/category_entity.dart';
import 'package:my_wallet/features/transactions/domain/entities/transaction_entity.dart';
import 'package:my_wallet/features/transactions/domain/usecases/save_transaction_usecase.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late TransactionRepositoryImpl txRepo;
  late SaveTransactionUseCase saveTx;

  setUp(() {
    db = AppDatabase.forTesting(openInMemoryDatabase());
    accountRepo = AccountRepositoryImpl(db);
    categoryRepo = CategoryRepositoryImpl(db);
    txRepo = TransactionRepositoryImpl(db);
    saveTx = SaveTransactionUseCase(
      transactionRepository: txRepo,
      categoryRepository: categoryRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Accounts CRUD & Integrity', () {
    test('creates, updates, archives, and blocks duplicate account names', () async {
      final bcaId = await accountRepo.createAccount(
        name: 'BCA Utama',
        type: AccountType.bank,
        openingBalance: 12500000,
      );

      final fetched = await accountRepo.getAccountById(bcaId);
      expect(fetched?.name, 'BCA Utama');
      expect(fetched?.currentBalance, 12500000);

      // Reject case-insensitive duplicate name
      await expectLater(
        accountRepo.createAccount(
          name: 'bca utama',
          type: AccountType.bank,
          openingBalance: 0,
        ),
        throwsA(isA<ValidationException>()),
      );

      // Update opening balance
      await accountRepo.updateAccount(
        id: bcaId,
        name: 'BCA Prioritas',
        type: AccountType.bank,
        openingBalance: 15000000,
        includeInNetWorth: true,
      );
      expect((await accountRepo.getAccountById(bcaId))?.currentBalance, 15000000);

      // Archive account
      await accountRepo.setAccountActive(bcaId, false);
      final activeOnly = await accountRepo.watchAccounts(includeInactive: false).first;
      expect(activeOnly, isEmpty);
    });

    test('prevents deleting account that has transactions', () async {
      final accId = await accountRepo.createAccount(
        name: 'Cash',
        type: AccountType.cash,
        openingBalance: 500000,
      );
      await saveTx.execute(
        type: TransactionType.expense,
        amount: 50000,
        accountId: accId,
        categoryId: 'cat_exp_food',
        transactionDate: DateTime(2026, 12, 18),
      );

      await expectLater(
        accountRepo.deleteAccountIfUnused(accId),
        throwsA(isA<DatabaseIntegrityException>()),
      );
    });
  });

  group('Transactions CRUD, Transfer + Admin Fee, & Filters', () {
    test('handles Income, Expense, Transfer + Admin Fee atomically and updates derived balances', () async {
      final bcaId = await accountRepo.createAccount(
        name: 'BCA Utama',
        type: AccountType.bank,
        openingBalance: 5000000,
      );
      final gopayId = await accountRepo.createAccount(
        name: 'GoPay',
        type: AccountType.ewallet,
        openingBalance: 250000,
      );

      // 1. Income +9.200.000 -> BCA 14.200.000
      await saveTx.execute(
        type: TransactionType.income,
        amount: 9200000,
        accountId: bcaId,
        categoryId: 'cat_inc_salary',
        transactionDate: DateTime(2026, 12, 1, 9, 0),
        note: 'Gaji Desember',
      );

      // 2. Expense -1.100.000 -> BCA 13.100.000
      final billId = await saveTx.execute(
        type: TransactionType.expense,
        amount: 1100000,
        accountId: bcaId,
        categoryId: 'cat_exp_bills',
        transactionDate: DateTime(2026, 12, 17, 10, 0),
        note: 'Listrik & Internet',
      );

      // 3. Transfer 500.000 BCA -> GoPay with Admin Fee 2.500
      // BCA: 13.100.000 - 500.000 - 2.500 = 12.597.500
      // GoPay: 250.000 + 500.000 = 750.000
      await saveTx.execute(
        type: TransactionType.transfer,
        amount: 500000,
        accountId: bcaId,
        toAccountId: gopayId,
        transactionDate: DateTime(2026, 12, 17, 19, 0),
        note: 'Top-Up GoPay',
        adminFee: 2500,
      );

      expect((await accountRepo.getAccountById(bcaId))?.currentBalance, 12597500);
      expect((await accountRepo.getAccountById(gopayId))?.currentBalance, 750000);

      // Edit expense from 1.100.000 to 1.200.000 -> BCA drops by 100.000 to 12.497.500
      await saveTx.execute(
        existingId: billId,
        type: TransactionType.expense,
        amount: 1200000,
        accountId: bcaId,
        categoryId: 'cat_exp_bills',
        transactionDate: DateTime(2026, 12, 17, 10, 0),
        note: 'Listrik & Internet (Edited)',
      );
      expect((await accountRepo.getAccountById(bcaId))?.currentBalance, 12497500);

      // Delete expense -> BCA restores +1.200.000 to 13.697.500
      await txRepo.deleteTransaction(billId);
      expect((await accountRepo.getAccountById(bcaId))?.currentBalance, 13697500);

      // Account filter on GoPay includes incoming Transfer!
      final gopayTxs = await txRepo
          .watchTransactions(TransactionFilter(accountId: gopayId))
          .first;
      expect(gopayTxs.length, 1);
      expect(gopayTxs.first.type, TransactionType.transfer);

      // Search query matches note
      final searchRes = await txRepo
          .watchTransactions(const TransactionFilter(searchQuery: 'gaji'))
          .first;
      expect(searchRes.length, 1);
      expect(searchRes.first.amount, 9200000);
    });

    test('validates business rules: rejects zero amount, same-account transfer, mismatched category', () async {
      final bcaId = await accountRepo.createAccount(
        name: 'BCA',
        type: AccountType.bank,
        openingBalance: 1000000,
      );

      await expectLater(
        saveTx.execute(
          type: TransactionType.expense,
          amount: 0,
          accountId: bcaId,
          categoryId: 'cat_exp_food',
          transactionDate: DateTime(2026, 12, 18),
        ),
        throwsA(isA<ValidationException>()),
      );

      await expectLater(
        saveTx.execute(
          type: TransactionType.transfer,
          amount: 100000,
          accountId: bcaId,
          toAccountId: bcaId,
          transactionDate: DateTime(2026, 12, 18),
        ),
        throwsA(isA<ValidationException>()),
      );

      // Using income category for expense transaction -> rejected
      await expectLater(
        saveTx.execute(
          type: TransactionType.expense,
          amount: 100000,
          accountId: bcaId,
          categoryId: 'cat_inc_salary',
          transactionDate: DateTime(2026, 12, 18),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('Categories CRUD & System Protection', () {
    test('creates custom category, blocks deleting system category', () async {
      final catId = await categoryRepo.createCategory(
        name: 'Kopi Spesial',
        type: CategoryType.expense,
        icon: 'restaurant',
        colorHex: '#F43F5E',
      );
      expect((await categoryRepo.getCategoryById(catId))?.name, 'Kopi Spesial');

      await expectLater(
        categoryRepo.deleteCategoryIfUnused('cat_sys_admin_fee'),
        throwsA(isA<ValidationException>()),
      );

      await categoryRepo.deleteCategoryIfUnused(catId);
      expect(await categoryRepo.getCategoryById(catId), isNull);
    });
  });
}
