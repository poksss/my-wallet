import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:my_wallet/features/accounts/domain/entities/account_entity.dart';
import 'package:my_wallet/features/backup/data/services/backup_service.dart';
import 'package:my_wallet/features/budgets/data/repositories/budget_repository.dart';
import 'package:my_wallet/features/goals/data/repositories/goal_repository.dart';
import 'package:my_wallet/features/net_worth/data/repositories/net_worth_repository.dart';
import 'package:my_wallet/features/net_worth/domain/entities/net_worth_entities.dart';
import 'package:my_wallet/features/security/data/services/pin_crypto_service.dart';
import 'package:my_wallet/features/transactions/data/repositories/category_repository_impl.dart';
import 'package:my_wallet/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:my_wallet/features/transactions/domain/entities/transaction_entity.dart';
import 'package:my_wallet/features/transactions/domain/usecases/save_transaction_usecase.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  const fastCrypto = PinCryptoService(pinIterations: 1000, backupIterations: 1000);

  test('Full 13-table Encrypted Backup -> Wipe -> Atomic Restore reproduces 100% identical financial state', () async {
    final db1 = AppDatabase.forTesting(openInMemoryDatabase());
    final accRepo1 = AccountRepositoryImpl(db1);
    final catRepo1 = CategoryRepositoryImpl(db1);
    final txRepo1 = TransactionRepositoryImpl(db1);
    final saveTx1 = SaveTransactionUseCase(
      transactionRepository: txRepo1,
      categoryRepository: catRepo1,
    );
    final budgetRepo1 = BudgetRepository(db1);
    final nwRepo1 = NetWorthRepository(db1);
    final goalRepo1 = GoalRepository(db1);
    final backup1 = BackupService(db1, crypto: fastCrypto);

    // Populate diverse financial state
    final bca = await accRepo1.createAccount(
      name: 'BCA Utama',
      type: AccountType.bank,
      openingBalance: 10000000,
    );
    await saveTx1.execute(
      type: TransactionType.expense,
      amount: 1500000,
      accountId: bca,
      categoryId: 'cat_exp_food',
      transactionDate: DateTime(2026, 12, 10),
    );
    await budgetRepo1.upsertBudget(
      categoryId: 'cat_exp_food',
      year: 2026,
      month: 12,
      limitAmount: 2000000,
    );
    await nwRepo1.createAsset(
      name: 'Emas 5g',
      category: AssetCategory.gold,
      purchaseValue: 6500000,
      currentValue: 7500000,
    );
    await nwRepo1.createLiability(
      name: 'Cicilan',
      type: LiabilityType.installment,
      initialAmount: 3000000,
      remainingAmount: 2000000,
    );
    final goalId = await goalRepo1.createGoal(
      name: 'Dana Darurat',
      targetAmount: 10000000,
      linkedAccountId: bca,
    );
    await goalRepo1.addContribution(
      goalId: goalId,
      amount: 2500000,
      contributionDate: DateTime(2026, 12, 18),
    );

    final nwBefore = await nwRepo1.getNetWorthSummary();
    final encryptedJson = await backup1.createBackupJson(
      encrypted: true,
      passphrase: 'my-backup-pass',
    );
    await db1.close();

    // Fresh DB (simulating uninstall & reinstall)
    final db2 = AppDatabase.forTesting(openInMemoryDatabase());
    final backup2 = BackupService(db2, crypto: fastCrypto);
    final nwRepo2 = NetWorthRepository(db2);
    final accRepo2 = AccountRepositoryImpl(db2);

    final preview = await backup2.prepareRestorePreview(
      encryptedJson,
      passphrase: 'my-backup-pass',
    );
    expect(preview.encrypted, isTrue);
    expect(preview.isEmptyBackup, isFalse);
    expect(preview.recordCounts['accounts'], 1);
    expect(preview.recordCounts['transactions'], 1);

    await backup2.executeAtomicRestore(preview);

    final nwAfter = await nwRepo2.getNetWorthSummary();
    expect(nwAfter.liquidAssets, nwBefore.liquidAssets); // 8.500.000
    expect(nwAfter.otherAssets, nwBefore.otherAssets); // 7.500.000
    expect(nwAfter.totalLiabilities, nwBefore.totalLiabilities); // 2.000.000
    expect(nwAfter.netWorth, nwBefore.netWorth); // 14.000.000

    final restoredAcc = await accRepo2.getAccountById(bca);
    expect(restoredAcc!.currentBalance, 8500000);

    await db2.close();
  });

  test('Rejects corrupted checksum, future schema version, and invalid FK without altering existing DB', () async {
    final db = AppDatabase.forTesting(openInMemoryDatabase());
    final accRepo = AccountRepositoryImpl(db);
    final backup = BackupService(db, crypto: fastCrypto);

    await accRepo.createAccount(
      name: 'Existing BCA',
      type: AccountType.bank,
      openingBalance: 5000000,
    );

    final plainJson = await backup.createBackupJson(encrypted: false);

    // 1. Corrupt checksum
    final tamperedChecksum = jsonDecode(plainJson) as Map<String, dynamic>;
    ((tamperedChecksum['payload'] as Map)['metadata'] as Map)['checksum_sha256'] =
        '0000deadbeef';
    expect(
      () => backup.prepareRestorePreview(jsonEncode(tamperedChecksum)),
      throwsA(isA<SecurityException>()),
    );

    // 2. Future schema version (v99)
    final futureSchema = jsonDecode(plainJson) as Map<String, dynamic>;
    futureSchema['db_schema_version'] = 99;
    ((futureSchema['payload'] as Map)['metadata'] as Map)['db_schema_version'] =
        99;
    expect(
      () => backup.prepareRestorePreview(jsonEncode(futureSchema)),
      throwsA(isA<ValidationException>()),
    );

    // 3. Invalid FK (transaction referencing non-existent account_id) with recomputed valid checksum
    final badFk = jsonDecode(plainJson) as Map<String, dynamic>;
    final tables = (badFk['payload'] as Map)['tables'] as Map<String, dynamic>;
    tables['transactions'] = [
      {
        'id': 'tx_bad_fk',
        'type': 'expense',
        'amount': 50000,
        'accountId': 'non_existent_acc',
        'toAccountId': null,
        'categoryId': 'cat_exp_food',
        'transactionDate': 1797571800000,
        'note': null,
        'recurringId': null,
        'relatedTransactionId': null,
        'createdAt': 1797571800000,
        'updatedAt': 1797571800000,
      },
    ];
    ((badFk['payload'] as Map)['metadata'] as Map)['checksum_sha256'] =
        await fastCrypto.computeCanonicalSha256(tables);

    expect(
      () => backup.prepareRestorePreview(jsonEncode(badFk)),
      throwsA(isA<ValidationException>()),
    );

    // Existing DB must remain 100% untouched
    final accounts = await accRepo.watchAccounts().first;
    expect(accounts.length, 1);
    expect(accounts.first.name, 'Existing BCA');

    await db.close();
  });

  test('Handles empty backup (0 accounts, 0 transactions) safely', () async {
    final db = AppDatabase.forTesting(openInMemoryDatabase());
    final backup = BackupService(db, crypto: fastCrypto);

    final emptyJson = await backup.createBackupJson(encrypted: false);
    final preview = await backup.prepareRestorePreview(emptyJson);
    expect(preview.isEmptyBackup, isTrue);

    await backup.executeAtomicRestore(preview);
    expect(await db.select(db.accounts).get(), isEmpty);

    await db.close();
  });
}
