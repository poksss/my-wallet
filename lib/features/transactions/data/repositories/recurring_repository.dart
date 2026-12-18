import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/recurring_transaction_entity.dart';
import '../../domain/entities/transaction_entity.dart';

class RecurringRepository {
  const RecurringRepository(this._db);

  final AppDatabase _db;

  Stream<List<RecurringTransactionEntity>> watchRecurring() {
    return _db
        .customSelect(
          '''
          SELECT
            r.id, r.title, r.type, r.amount, r.account_id,
            a.name AS account_name, r.to_account_id, r.category_id,
            c.name AS category_name, r.frequency, r.interval_count,
            r.start_date, r.end_date, r.next_run_date, r.auto_create,
            r.is_active, r.note
          FROM recurring_transactions r
          INNER JOIN accounts a ON a.id = r.account_id
          LEFT JOIN categories c ON c.id = r.category_id
          ORDER BY r.is_active DESC, r.next_run_date ASC
          ''',
          readsFrom: {_db.recurringTransactions, _db.accounts, _db.categories},
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => RecurringTransactionEntity(
                  id: r.read<String>('id'),
                  title: r.read<String>('title'),
                  type: TransactionType.fromDb(r.read<String>('type')),
                  amount: r.read<int>('amount'),
                  accountId: r.read<String>('account_id'),
                  accountName: r.read<String>('account_name'),
                  toAccountId: r.readNullable<String>('to_account_id'),
                  categoryId: r.readNullable<String>('category_id'),
                  categoryName: r.readNullable<String>('category_name'),
                  frequency:
                      RecurringFrequency.fromDb(r.read<String>('frequency')),
                  intervalCount: r.read<int>('interval_count'),
                  startDate: r.read<String>('start_date'),
                  endDate: r.readNullable<String>('end_date'),
                  nextRunDate: r.read<String>('next_run_date'),
                  autoCreate: r.read<int>('auto_create') == 1,
                  isActive: r.read<int>('is_active') == 1,
                  note: r.readNullable<String>('note'),
                ),
              )
              .toList(),
        );
  }

  Future<String> createRecurring({
    required String title,
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required RecurringFrequency frequency,
    int intervalCount = 1,
    required String startDate,
    String? endDate,
    bool autoCreate = true,
    String? note,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Judul transaksi berulang wajib diisi.');
    }
    if (amount <= 0) {
      throw const ValidationException('Nominal harus lebih dari Rp0.');
    }
    if (type == TransactionType.transfer &&
        (toAccountId == null || toAccountId == accountId)) {
      throw const ValidationException('Rekening tujuan transfer tidak valid.');
    }
    if (type != TransactionType.transfer && categoryId == null) {
      throw const ValidationException('Kategori wajib dipilih.');
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.into(_db.recurringTransactions).insert(
          RecurringTransactionsCompanion.insert(
            id: id,
            title: trimmed,
            type: type.dbValue,
            amount: amount,
            accountId: accountId,
            toAccountId: Value(toAccountId),
            categoryId: Value(categoryId),
            frequency: frequency.dbValue,
            intervalCount: Value(intervalCount),
            startDate: startDate,
            endDate: Value(endDate),
            nextRunDate: startDate,
            autoCreate: Value(autoCreate),
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<void> toggleActive(String id, bool isActive) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.recurringTransactions)..where((r) => r.id.equals(id)))
        .write(
      RecurringTransactionsCompanion(
        isActive: Value(isActive),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteRecurring(String id) async {
    await (_db.delete(_db.recurringTransactions)..where((r) => r.id.equals(id)))
        .go();
  }

  /// Idempotent startup catch-up engine: generates all due auto-create recurring
  /// transactions up to [today] (preserving end-of-month anchor day e.g. Jan 31 -> Feb 28/29 -> Mar 31).
  Future<int> processDueRecurring({DateTime? today}) async {
    final refDate = today ?? DateTime.now();
    final todayIso = AppDateUtils.toIsoDate(refDate);
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;

    final dueRows = await (_db.select(_db.recurringTransactions)
          ..where((r) =>
              r.isActive.equals(true) &
              r.autoCreate.equals(true) &
              r.nextRunDate.isSmallerOrEqualValue(todayIso)))
        .get();

    if (dueRows.isEmpty) return 0;

    var createdCount = 0;

    await _db.transaction(() async {
      for (final rule in dueRows) {
        final anchorDay = AppDateUtils.parseIsoDate(rule.startDate).day;
        var nextDate = AppDateUtils.parseIsoDate(rule.nextRunDate);
        var active = true;
        var safetyGuard = 0;

        while (AppDateUtils.toIsoDate(nextDate).compareTo(todayIso) <= 0 &&
            safetyGuard < 120) {
          safetyGuard++;
          if (rule.endDate != null &&
              AppDateUtils.toIsoDate(nextDate).compareTo(rule.endDate!) > 0) {
            active = false;
            break;
          }

          final txEpochMs = nextDate.toUtc().millisecondsSinceEpoch;

          // Idempotency check: skip if this (recurring_id, transaction_date) already exists
          final existing = await (_db.select(_db.transactions)
                ..where((t) =>
                    t.recurringId.equals(rule.id) &
                    t.transactionDate.equals(txEpochMs)))
              .getSingleOrNull();

          if (existing == null) {
            await _db.into(_db.transactions).insert(
                  TransactionsCompanion.insert(
                    id: AppConstants.generateId(),
                    type: rule.type,
                    amount: rule.amount,
                    accountId: rule.accountId,
                    toAccountId: Value(rule.toAccountId),
                    categoryId: Value(rule.categoryId),
                    recurringId: Value(rule.id),
                    transactionDate: txEpochMs,
                    note: Value(rule.note ?? rule.title),
                    createdAt: nowMs,
                    updatedAt: nowMs,
                  ),
                );
            createdCount++;
          }

          nextDate = computeNextRunDate(
            current: nextDate,
            frequency: RecurringFrequency.fromDb(rule.frequency),
            interval: rule.intervalCount,
            anchorDay: anchorDay,
          );
        }

        if (rule.endDate != null &&
            AppDateUtils.toIsoDate(nextDate).compareTo(rule.endDate!) > 0) {
          active = false;
        }

        await (_db.update(_db.recurringTransactions)
              ..where((r) => r.id.equals(rule.id)))
            .write(
          RecurringTransactionsCompanion(
            nextRunDate: Value(AppDateUtils.toIsoDate(nextDate)),
            isActive: Value(active),
            updatedAt: Value(nowMs),
          ),
        );
      }
    });

    return createdCount;
  }

  /// Advances [current] by [frequency] * [interval], clamping monthly/yearly day to the
  /// last valid day of the target month while preserving [anchorDay] (e.g. 31).
  static DateTime computeNextRunDate({
    required DateTime current,
    required RecurringFrequency frequency,
    required int interval,
    required int anchorDay,
  }) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return DateTime(current.year, current.month, current.day + interval);
      case RecurringFrequency.weekly:
        return DateTime(current.year, current.month, current.day + 7 * interval);
      case RecurringFrequency.monthly:
        final totalMonths = current.year * 12 + (current.month - 1) + interval;
        final targetYear = totalMonths ~/ 12;
        final targetMonth = (totalMonths % 12) + 1;
        final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
        return DateTime(targetYear, targetMonth, anchorDay.clamp(1, lastDay));
      case RecurringFrequency.yearly:
        final targetYear = current.year + interval;
        final lastDay = DateTime(targetYear, current.month + 1, 0).day;
        return DateTime(targetYear, current.month, anchorDay.clamp(1, lastDay));
    }
  }
}
