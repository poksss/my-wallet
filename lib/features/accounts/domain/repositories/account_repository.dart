import '../entities/account_entity.dart';

abstract interface class AccountRepository {
  Stream<List<AccountEntity>> watchAccounts({bool includeInactive = true});

  Stream<AccountEntity?> watchAccountById(String id);

  Future<AccountEntity?> getAccountById(String id);

  Future<String> createAccount({
    required String name,
    required AccountType type,
    required int openingBalance,
    String? colorHex,
    String? icon,
    bool includeInNetWorth = true,
    String? note,
  });

  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
    required int openingBalance,
    String? colorHex,
    String? icon,
    required bool includeInNetWorth,
    String? note,
  });

  Future<void> setAccountActive(String id, bool isActive);

  Future<bool> hasTransactions(String accountId);

  Future<void> deleteAccountIfUnused(String id);
}
