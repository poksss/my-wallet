import '../../../../core/error/app_exception.dart';
import '../entities/category_entity.dart';
import '../entities/transaction_entity.dart';
import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';

/// Validates all financial business rules before creating or updating a transaction.
class SaveTransactionUseCase {
  const SaveTransactionUseCase({
    required TransactionRepository transactionRepository,
    required CategoryRepository categoryRepository,
  })  : _txRepo = transactionRepository,
        _catRepo = categoryRepository;

  final TransactionRepository _txRepo;
  final CategoryRepository _catRepo;

  Future<String> execute({
    String? existingId,
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required DateTime transactionDate,
    String? note,
    int adminFee = 0,
  }) async {
    if (amount <= 0) {
      throw const ValidationException('Nominal transaksi harus lebih dari Rp0.');
    }
    if (adminFee < 0) {
      throw const ValidationException('Biaya admin tidak boleh bernilai negatif.');
    }
    if (accountId.trim().isEmpty) {
      throw const ValidationException('Rekening wajib dipilih.');
    }

    if (type == TransactionType.transfer) {
      if (toAccountId == null || toAccountId.trim().isEmpty) {
        throw const ValidationException('Rekening tujuan transfer wajib dipilih.');
      }
      if (toAccountId == accountId) {
        throw const ValidationException(
          'Rekening asal dan rekening tujuan transfer tidak boleh sama.',
        );
      }
    } else {
      if (categoryId == null || categoryId.trim().isEmpty) {
        throw const ValidationException('Kategori transaksi wajib dipilih.');
      }
      final category = await _catRepo.getCategoryById(categoryId);
      if (category == null) {
        throw const ValidationException('Kategori yang dipilih tidak ditemukan.');
      }
      final expectedCatType = type == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense;
      if (category.type != expectedCatType) {
        throw ValidationException(
          'Kategori "${category.name}" tidak sesuai dengan jenis transaksi ${type.label}.',
        );
      }
    }

    if (existingId != null) {
      await _txRepo.updateTransaction(
        id: existingId,
        type: type,
        amount: amount,
        accountId: accountId,
        toAccountId: type == TransactionType.transfer ? toAccountId : null,
        categoryId: type == TransactionType.transfer ? null : categoryId,
        transactionDate: transactionDate,
        note: note,
      );
      return existingId;
    }

    return _txRepo.createTransaction(
      type: type,
      amount: amount,
      accountId: accountId,
      toAccountId: type == TransactionType.transfer ? toAccountId : null,
      categoryId: type == TransactionType.transfer ? null : categoryId,
      transactionDate: transactionDate,
      note: note,
      adminFee: type == TransactionType.transfer ? adminFee : 0,
    );
  }
}
