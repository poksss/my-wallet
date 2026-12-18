import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/goal_entities.dart';

class GoalRepository {
  const GoalRepository(this._db);

  final AppDatabase _db;

  static const String _selectGoalsSql = '''
    SELECT
      g.id,
      g.name,
      g.target_amount,
      g.target_date,
      g.linked_account_id,
      a.name AS linked_account_name,
      g.status,
      g.completed_at,
      g.note,
      MAX(0, COALESCE((
        SELECT SUM(c.amount)
        FROM goal_contributions c
        WHERE c.goal_id = g.id
      ), 0)) AS collected_amount
    FROM financial_goals g
    LEFT JOIN accounts a ON a.id = g.linked_account_id
  ''';

  FinancialGoalEntity _mapGoal(QueryRow r) => FinancialGoalEntity(
        id: r.read<String>('id'),
        name: r.read<String>('name'),
        targetAmount: r.read<int>('target_amount'),
        collectedAmount: r.read<int>('collected_amount'),
        targetDate: r.readNullable<String>('target_date'),
        linkedAccountId: r.readNullable<String>('linked_account_id'),
        linkedAccountName: r.readNullable<String>('linked_account_name'),
        status: GoalStatus.fromDb(r.read<String>('status')),
        completedAt: r.readNullable<int>('completed_at'),
        note: r.readNullable<String>('note'),
      );

  Stream<List<FinancialGoalEntity>> watchGoals() {
    return _db
        .customSelect(
          '$_selectGoalsSql ORDER BY (g.status != \'active\') ASC, g.created_at DESC',
          readsFrom: {_db.financialGoals, _db.goalContributions, _db.accounts},
        )
        .watch()
        .map((rows) => rows.map(_mapGoal).toList());
  }

  Stream<FinancialGoalEntity?> watchGoalById(String id) {
    return _db
        .customSelect(
          '$_selectGoalsSql WHERE g.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: {_db.financialGoals, _db.goalContributions, _db.accounts},
        )
        .watchSingleOrNull()
        .map((r) => r == null ? null : _mapGoal(r));
  }

  Stream<List<GoalContributionEntity>> watchContributions(String goalId) {
    return (_db.select(_db.goalContributions)
          ..where((c) => c.goalId.equals(goalId))
          ..orderBy([
            (c) => OrderingTerm.desc(c.contributionDate),
            (c) => OrderingTerm.desc(c.createdAt),
          ]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => GoalContributionEntity(
                  id: r.id,
                  goalId: r.goalId,
                  transactionId: r.transactionId,
                  amount: r.amount,
                  contributionDate: r.contributionDate,
                  note: r.note,
                ),
              )
              .toList(),
        );
  }

  Future<String> createGoal({
    required String name,
    required int targetAmount,
    String? targetDate,
    String? linkedAccountId,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama target wajib diisi.');
    }
    if (targetAmount <= 0) {
      throw const ValidationException('Nominal target harus lebih dari Rp0.');
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.into(_db.financialGoals).insert(
          FinancialGoalsCompanion.insert(
            id: id,
            name: trimmed,
            targetAmount: targetAmount,
            targetDate: Value(targetDate),
            linkedAccountId: Value(linkedAccountId),
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  /// Adds a contribution to a goal. Optionally executes an atomic transfer from
  /// [transferFromAccountId] -> `goal.linkedAccountId` when both are set and distinct.
  Future<void> addContribution({
    required String goalId,
    required int amount,
    required DateTime contributionDate,
    String? transferFromAccountId,
    String? note,
  }) async {
    if (amount == 0) {
      throw const ValidationException('Nominal kontribusi tidak boleh Rp0.');
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final dateIso = AppDateUtils.toIsoDate(contributionDate);

    await _db.transaction(() async {
      final goal = await (_db.select(_db.financialGoals)
            ..where((g) => g.id.equals(goalId)))
          .getSingleOrNull();
      if (goal == null) {
        throw const NotFoundException('Target keuangan tidak ditemukan.');
      }

      String? linkedTxId;
      if (amount > 0 &&
          transferFromAccountId != null &&
          goal.linkedAccountId != null &&
          transferFromAccountId != goal.linkedAccountId) {
        linkedTxId = AppConstants.generateId();
        await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                id: linkedTxId,
                type: 'transfer',
                amount: amount,
                accountId: transferFromAccountId,
                toAccountId: Value(goal.linkedAccountId),
                transactionDate: contributionDate.toUtc().millisecondsSinceEpoch,
                note: Value('Kontribusi target: ${goal.name}'),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _db.into(_db.goalContributions).insert(
            GoalContributionsCompanion.insert(
              id: AppConstants.generateId(),
              goalId: goalId,
              transactionId: Value(linkedTxId),
              amount: amount,
              contributionDate: dateIso,
              note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              createdAt: now,
            ),
          );

      // Auto-complete goal if total collected >= targetAmount
      final sumRow = await _db.customSelect(
        'SELECT COALESCE(SUM(amount), 0) AS total FROM goal_contributions WHERE goal_id = ?',
        variables: [Variable.withString(goalId)],
        readsFrom: {_db.goalContributions},
      ).getSingle();
      final totalCollected = sumRow.read<int>('total');
      if (totalCollected >= goal.targetAmount && goal.status == 'active') {
        await (_db.update(_db.financialGoals)..where((g) => g.id.equals(goalId)))
            .write(
          FinancialGoalsCompanion(
            status: const Value('completed'),
            completedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> markCompleted(String goalId) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.financialGoals)..where((g) => g.id.equals(goalId)))
        .write(
      FinancialGoalsCompanion(
        status: const Value('completed'),
        completedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteGoal(String goalId) async {
    await (_db.delete(_db.financialGoals)..where((g) => g.id.equals(goalId)))
        .go();
  }
}
