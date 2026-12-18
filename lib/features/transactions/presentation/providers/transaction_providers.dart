import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/save_transaction_usecase.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepositoryImpl(ref.watch(appDatabaseProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(ref.watch(appDatabaseProvider));
});

final saveTransactionUseCaseProvider = Provider<SaveTransactionUseCase>((ref) {
  return SaveTransactionUseCase(
    transactionRepository: ref.watch(transactionRepositoryProvider),
    categoryRepository: ref.watch(categoryRepositoryProvider),
  );
});

final allCategoriesProvider = StreamProvider<List<CategoryEntity>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchCategories(includeInactive: true);
});

final activeCategoriesByTypeProvider =
    StreamProvider.family<List<CategoryEntity>, CategoryType>((ref, type) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchCategories(type: type, includeInactive: false);
});

class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  void setFilter(TransactionFilter filter) => state = filter;

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setType(TransactionType? type) {
    state = type == null
        ? state.copyWith(clearType: true)
        : state.copyWith(type: type);
  }

  void reset() => state = const TransactionFilter();
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

final filteredTransactionsProvider =
    StreamProvider<List<TransactionEntity>>((ref) {
  final filter = ref.watch(transactionFilterProvider);
  return ref.watch(transactionRepositoryProvider).watchTransactions(filter);
});

final accountTransactionsProvider =
    StreamProvider.family<List<TransactionEntity>, String>((ref, accountId) {
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(TransactionFilter(accountId: accountId));
});

final transactionByIdProvider =
    StreamProvider.family<TransactionEntity?, String>((ref, id) {
  return ref.watch(transactionRepositoryProvider).watchTransactionById(id);
});
