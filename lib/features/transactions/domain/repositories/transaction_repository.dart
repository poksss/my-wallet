import '../entities/transaction_entity.dart';

abstract interface class TransactionRepository {
  Stream<List<TransactionEntity>> watchTransactions(TransactionFilter filter);

  Stream<TransactionEntity?> watchTransactionById(String id);

  Future<TransactionEntity?> getTransactionById(String id);

  Future<String> createTransaction({
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required DateTime transactionDate,
    String? note,
    int adminFee = 0,
  });

  Future<void> updateTransaction({
    required String id,
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required DateTime transactionDate,
    String? note,
  });

  Future<void> deleteTransaction(String id);
}
