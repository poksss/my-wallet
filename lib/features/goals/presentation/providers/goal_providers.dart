import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/goal_repository.dart';
import '../../domain/entities/goal_entities.dart';

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  return GoalRepository(ref.watch(appDatabaseProvider));
});

final allGoalsProvider = StreamProvider<List<FinancialGoalEntity>>((ref) {
  return ref.watch(goalRepositoryProvider).watchGoals();
});

final goalByIdProvider =
    StreamProvider.family<FinancialGoalEntity?, String>((ref, id) {
  return ref.watch(goalRepositoryProvider).watchGoalById(id);
});

final goalContributionsProvider =
    StreamProvider.family<List<GoalContributionEntity>, String>((ref, id) {
  return ref.watch(goalRepositoryProvider).watchContributions(id);
});
