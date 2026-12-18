import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/budget_repository.dart';
import '../../domain/entities/budget_progress_entity.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(ref.watch(appDatabaseProvider));
});

typedef BudgetMonthKey = ({int year, int month});

final budgetsForMonthProvider =
    StreamProvider.family<List<BudgetProgressEntity>, BudgetMonthKey>(
        (ref, key) {
  return ref
      .watch(budgetRepositoryProvider)
      .watchBudgetsForMonth(key.year, key.month);
});

final currentMonthBudgetsProvider =
    StreamProvider<List<BudgetProgressEntity>>((ref) {
  final now = DateTime.now();
  return ref
      .watch(budgetRepositoryProvider)
      .watchBudgetsForMonth(now.year, now.month);
});
