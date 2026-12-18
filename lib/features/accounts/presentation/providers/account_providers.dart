import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/account_repository_impl.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/repositories/account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepositoryImpl(ref.watch(appDatabaseProvider));
});

final allAccountsProvider = StreamProvider<List<AccountEntity>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAccounts(includeInactive: true);
});

final activeAccountsProvider = StreamProvider<List<AccountEntity>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAccounts(includeInactive: false);
});

final totalActiveAccountBalanceProvider = Provider<int>((ref) {
  final accounts = ref.watch(activeAccountsProvider).value ?? const [];
  return accounts.fold<int>(0, (sum, a) => sum + a.currentBalance);
});

final totalLiquidNetWorthProvider = Provider<int>((ref) {
  final accounts = ref.watch(allAccountsProvider).value ?? const [];
  return accounts
      .where((a) => a.includeInNetWorth)
      .fold<int>(0, (sum, a) => sum + a.currentBalance);
});

final accountByIdProvider =
    StreamProvider.family<AccountEntity?, String>((ref, id) {
  return ref.watch(accountRepositoryProvider).watchAccountById(id);
});
