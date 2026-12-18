import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/budget_progress_entity.dart';

class BudgetRepository {
  const BudgetRepository(this._db);

  final AppDatabase _db;

  /// Reactively watches overall & category budgets for `(year, month)` with live spent totals.
  Stream<List<BudgetProgressEntity>> watchBudgetsForMonth(int year, int month) {
    final range = AppDateUtils.monthRangeUtcMs(year, month);

    return _db
        .customSelect(
          '''
          SELECT
            b.id,
            b.category_id,
            c.name AS category_name,
            c.icon AS category_icon,
            c.color_hex AS category_color_hex,
            b.year,
            b.month,
            b.limit_amount,
            COALESCE((
              SELECT SUM(t.amount)
              FROM transactions t
              WHERE t.type = 'expense'
                AND t.transaction_date >= ?
                AND t.transaction_date < ?
                AND (b.category_id IS NULL OR t.category_id = b.category_id)
            ), 0) AS spent_amount
          FROM budgets b
          LEFT JOIN categories c ON c.id = b.category_id
          WHERE b.year = ? AND b.month = ?
          ORDER BY (b.category_id IS NOT NULL) ASC, spent_amount DESC
          ''',
          variables: [
            Variable.withInt(range.startMs),
            Variable.withInt(range.endMs),
            Variable.withInt(year),
            Variable.withInt(month),
          ],
          readsFrom: {_db.budgets, _db.transactions, _db.categories},
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => BudgetProgressEntity(
                  id: r.read<String>('id'),
                  categoryId: r.readNullable<String>('category_id'),
                  categoryName: r.readNullable<String>('category_name'),
                  categoryIcon: r.readNullable<String>('category_icon'),
                  categoryColorHex: r.readNullable<String>('category_color_hex'),
                  year: r.read<int>('year'),
                  month: r.read<int>('month'),
                  limitAmount: r.read<int>('limit_amount'),
                  spentAmount: r.read<int>('spent_amount'),
                ),
              )
              .toList(),
        );
  }

  /// Creates or updates a budget for `(categoryId, year, month)`.
  Future<String> upsertBudget({
    String? categoryId,
    required int year,
    required int month,
    required int limitAmount,
  }) async {
    if (limitAmount <= 0) {
      throw const ValidationException('Batas anggaran harus lebih dari Rp0.');
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    // Check existing row matching partial unique key
    final existing = categoryId == null
        ? await (_db.select(_db.budgets)
              ..where((b) =>
                  b.categoryId.isNull() &
                  b.year.equals(year) &
                  b.month.equals(month)))
            .getSingleOrNull()
        : await (_db.select(_db.budgets)
              ..where((b) =>
                  b.categoryId.equals(categoryId) &
                  b.year.equals(year) &
                  b.month.equals(month)))
            .getSingleOrNull();

    if (existing != null) {
      await (_db.update(_db.budgets)..where((b) => b.id.equals(existing.id)))
          .write(
        BudgetsCompanion(
          limitAmount: Value(limitAmount),
          updatedAt: Value(now),
        ),
      );
      return existing.id;
    }

    final id = AppConstants.generateId();
    await _db.into(_db.budgets).insert(
          BudgetsCompanion.insert(
            id: id,
            categoryId: Value(categoryId),
            year: year,
            month: month,
            limitAmount: limitAmount,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> deleteBudget(String id) async {
    await (_db.delete(_db.budgets)..where((b) => b.id.equals(id))).go();
  }

  /// Copies budgets from the previous calendar month into `(year, month)` without overwriting existing ones.
  Future<int> copyFromPreviousMonth(int year, int month) async {
    final prev = DateTime(year, month - 1, 1);
    final prevRows = await (_db.select(_db.budgets)
          ..where((b) => b.year.equals(prev.year) & b.month.equals(prev.month)))
        .get();

    if (prevRows.isEmpty) return 0;

    final currentRows = await (_db.select(_db.budgets)
          ..where((b) => b.year.equals(year) & b.month.equals(month)))
        .get();
    final existingKeys = currentRows.map((r) => r.categoryId).toSet();

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    var copied = 0;

    await _db.transaction(() async {
      for (final row in prevRows) {
        if (existingKeys.contains(row.categoryId)) continue;
        await _db.into(_db.budgets).insert(
              BudgetsCompanion.insert(
                id: AppConstants.generateId(),
                categoryId: Value(row.categoryId),
                year: year,
                month: month,
                limitAmount: row.limitAmount,
                createdAt: now,
                updatedAt: now,
              ),
            );
        copied++;
      }
    });

    return copied;
  }
}
