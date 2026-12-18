import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/default_categories.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  const TransactionRepositoryImpl(this._db);

  final AppDatabase _db;

  static const String _baseSelectSql = '''
    SELECT
      t.id,
      t.type,
      t.amount,
      t.account_id,
      a1.name AS account_name,
      t.to_account_id,
      a2.name AS to_account_name,
      t.category_id,
      c.name AS category_name,
      c.icon AS category_icon,
      c.color_hex AS category_color_hex,
      t.recurring_id,
      t.transaction_date,
      t.note,
      t.created_at,
      t.updated_at
    FROM transactions t
    INNER JOIN accounts a1 ON a1.id = t.account_id
    LEFT JOIN accounts a2 ON a2.id = t.to_account_id
    LEFT JOIN categories c ON c.id = t.category_id
  ''';

  TransactionEntity _mapRow(QueryRow row) {
    return TransactionEntity(
      id: row.read<String>('id'),
      type: TransactionType.fromDb(row.read<String>('type')),
      amount: row.read<int>('amount'),
      accountId: row.read<String>('account_id'),
      accountName: row.read<String>('account_name'),
      toAccountId: row.readNullable<String>('to_account_id'),
      toAccountName: row.readNullable<String>('to_account_name'),
      categoryId: row.readNullable<String>('category_id'),
      categoryName: row.readNullable<String>('category_name'),
      categoryIcon: row.readNullable<String>('category_icon'),
      categoryColorHex: row.readNullable<String>('category_color_hex'),
      recurringId: row.readNullable<String>('recurring_id'),
      transactionDate: DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('transaction_date'),
        isUtc: true,
      ).toLocal(),
      note: row.readNullable<String>('note'),
      createdAt: row.read<int>('created_at'),
      updatedAt: row.read<int>('updated_at'),
    );
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions(TransactionFilter filter) {
    final whereParts = <String>[];
    final variables = <Variable<Object>>[];

    if (filter.type != null) {
      whereParts.add('t.type = ?');
      variables.add(Variable.withString(filter.type!.dbValue));
    }
    if (filter.accountId != null) {
      whereParts.add('(t.account_id = ? OR t.to_account_id = ?)');
      variables.add(Variable.withString(filter.accountId!));
      variables.add(Variable.withString(filter.accountId!));
    }
    if (filter.categoryId != null) {
      whereParts.add('t.category_id = ?');
      variables.add(Variable.withString(filter.categoryId!));
    }
    if (filter.startDateMs != null) {
      whereParts.add('t.transaction_date >= ?');
      variables.add(Variable.withInt(filter.startDateMs!));
    }
    if (filter.endDateMs != null) {
      whereParts.add('t.transaction_date < ?');
      variables.add(Variable.withInt(filter.endDateMs!));
    }
    final search = filter.searchQuery.trim().toLowerCase();
    if (search.isNotEmpty) {
      final likePattern = '%$search%';
      whereParts.add(
        '(LOWER(COALESCE(t.note, \'\')) LIKE ? '
        'OR LOWER(COALESCE(c.name, \'\')) LIKE ? '
        'OR LOWER(a1.name) LIKE ? '
        'OR LOWER(COALESCE(a2.name, \'\')) LIKE ?)',
      );
      variables.addAll([
        Variable.withString(likePattern),
        Variable.withString(likePattern),
        Variable.withString(likePattern),
        Variable.withString(likePattern),
      ]);
    }

    final whereClause =
        whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    final limitClause = filter.limit != null ? 'LIMIT ${filter.limit}' : '';

    return _db
        .customSelect(
          '$_baseSelectSql $whereClause ORDER BY t.transaction_date DESC, t.created_at DESC $limitClause',
          variables: variables,
          readsFrom: {_db.transactions, _db.accounts, _db.categories},
        )
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Stream<TransactionEntity?> watchTransactionById(String id) {
    return _db
        .customSelect(
          '$_baseSelectSql WHERE t.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: {_db.transactions, _db.accounts, _db.categories},
        )
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapRow(row));
  }

  @override
  Future<TransactionEntity?> getTransactionById(String id) async {
    final row = await _db
        .customSelect(
          '$_baseSelectSql WHERE t.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: {_db.transactions, _db.accounts, _db.categories},
        )
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<String> createTransaction({
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required DateTime transactionDate,
    String? note,
    int adminFee = 0,
  }) async {
    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final txDateMs = transactionDate.toUtc().millisecondsSinceEpoch;
    final normalizedNote = _normalizeOptional(note);

    return _db.transaction(() async {
      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              id: id,
              type: type.dbValue,
              amount: amount,
              accountId: accountId,
              toAccountId: Value(toAccountId),
              categoryId: Value(categoryId),
              transactionDate: txDateMs,
              note: Value(normalizedNote),
              createdAt: now,
              updatedAt: now,
            ),
          );

      // Atomic transfer admin fee recorded as a separate system expense (docs/05-business-logic.md).
      if (type == TransactionType.transfer && adminFee > 0) {
        await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                id: AppConstants.generateId(),
                type: TransactionType.expense.dbValue,
                amount: adminFee,
                accountId: accountId,
                categoryId: const Value(DefaultCategories.systemAdminFeeId),
                transactionDate: txDateMs,
                note: Value(
                  normalizedNote == null
                      ? 'Biaya admin transfer'
                      : 'Biaya admin: $normalizedNote',
                ),
                createdAt: now + 1,
                updatedAt: now + 1,
              ),
            );
      }

      return id;
    });
  }

  @override
  Future<void> updateTransaction({
    required String id,
    required TransactionType type,
    required int amount,
    required String accountId,
    String? toAccountId,
    String? categoryId,
    required DateTime transactionDate,
    String? note,
  }) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final txDateMs = transactionDate.toUtc().millisecondsSinceEpoch;

    final updated = await (_db.update(_db.transactions)
          ..where((t) => t.id.equals(id)))
        .write(
      TransactionsCompanion(
        type: Value(type.dbValue),
        amount: Value(amount),
        accountId: Value(accountId),
        toAccountId: Value(toAccountId),
        categoryId: Value(categoryId),
        transactionDate: Value(txDateMs),
        note: Value(_normalizeOptional(note)),
        updatedAt: Value(now),
      ),
    );
    if (updated == 0) {
      throw const NotFoundException('Transaksi tidak ditemukan.');
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final deleted = await (_db.delete(_db.transactions)
          ..where((t) => t.id.equals(id)))
        .go();
    if (deleted == 0) {
      throw const NotFoundException('Transaksi tidak ditemukan.');
    }
  }

  String? _normalizeOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
