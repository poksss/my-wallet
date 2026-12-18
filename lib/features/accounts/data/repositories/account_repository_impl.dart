import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../domain/entities/account_entity.dart';
import '../../domain/repositories/account_repository.dart';

class AccountRepositoryImpl implements AccountRepository {
  const AccountRepositoryImpl(this._db);

  final AppDatabase _db;

  AccountEntity _mapRow(QueryRow row) {
    return AccountEntity(
      id: row.read<String>('id'),
      name: row.read<String>('name'),
      type: AccountType.fromDb(row.read<String>('type')),
      openingBalance: row.read<int>('opening_balance'),
      currentBalance: row.read<int>('current_balance'),
      icon: row.readNullable<String>('icon'),
      colorHex: row.readNullable<String>('color_hex'),
      includeInNetWorth: row.read<int>('include_in_net_worth') == 1,
      isActive: row.read<int>('is_active') == 1,
      sortOrder: row.read<int>('sort_order'),
      note: row.readNullable<String>('note'),
      createdAt: row.read<int>('created_at'),
      updatedAt: row.read<int>('updated_at'),
    );
  }

  static const String _selectWithBalanceSql = '''
    SELECT
      a.id,
      a.name,
      a.type,
      a.opening_balance,
      COALESCE(v.current_balance, a.opening_balance) AS current_balance,
      a.icon,
      a.color_hex,
      a.include_in_net_worth,
      a.is_active,
      a.sort_order,
      a.note,
      a.created_at,
      a.updated_at
    FROM accounts a
    LEFT JOIN v_account_balances v ON v.account_id = a.id
  ''';

  @override
  Stream<List<AccountEntity>> watchAccounts({bool includeInactive = true}) {
    final whereClause = includeInactive ? '' : 'WHERE a.is_active = 1';
    return _db
        .customSelect(
          '$_selectWithBalanceSql $whereClause ORDER BY a.is_active DESC, a.sort_order ASC, a.created_at ASC',
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watch()
        .map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Stream<AccountEntity?> watchAccountById(String id) {
    return _db
        .customSelect(
          '$_selectWithBalanceSql WHERE a.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapRow(row));
  }

  @override
  Future<AccountEntity?> getAccountById(String id) async {
    final row = await _db
        .customSelect(
          '$_selectWithBalanceSql WHERE a.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: {_db.accounts, _db.transactions},
        )
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<String> createAccount({
    required String name,
    required AccountType type,
    required int openingBalance,
    String? colorHex,
    String? icon,
    bool includeInNetWorth = true,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama rekening wajib diisi.');
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    try {
      await _db.into(_db.accounts).insert(
            AccountsCompanion.insert(
              id: id,
              name: trimmed,
              type: type.dbValue,
              openingBalance: Value(openingBalance),
              colorHex: Value(colorHex ?? type.defaultColorHex),
              icon: Value(icon),
              includeInNetWorth: Value(includeInNetWorth),
              note: Value(_normalizeOptional(note)),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return id;
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw const ValidationException('Nama rekening sudah digunakan.');
      }
      rethrow;
    }
  }

  @override
  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
    required int openingBalance,
    String? colorHex,
    String? icon,
    required bool includeInNetWorth,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama rekening wajib diisi.');
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    try {
      final updated = await (_db.update(_db.accounts)
            ..where((a) => a.id.equals(id)))
          .write(
        AccountsCompanion(
          name: Value(trimmed),
          type: Value(type.dbValue),
          openingBalance: Value(openingBalance),
          colorHex: Value(colorHex ?? type.defaultColorHex),
          icon: Value(icon),
          includeInNetWorth: Value(includeInNetWorth),
          note: Value(_normalizeOptional(note)),
          updatedAt: Value(now),
        ),
      );
      if (updated == 0) {
        throw const NotFoundException('Rekening tidak ditemukan.');
      }
    } catch (e) {
      if (e is AppException) rethrow;
      if (e.toString().contains('UNIQUE')) {
        throw const ValidationException('Nama rekening sudah digunakan.');
      }
      rethrow;
    }
  }

  @override
  Future<void> setAccountActive(String id, bool isActive) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final updated = await (_db.update(_db.accounts)
          ..where((a) => a.id.equals(id)))
        .write(
      AccountsCompanion(
        isActive: Value(isActive),
        updatedAt: Value(now),
      ),
    );
    if (updated == 0) {
      throw const NotFoundException('Rekening tidak ditemukan.');
    }
  }

  @override
  Future<bool> hasTransactions(String accountId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS cnt FROM transactions WHERE account_id = ? OR to_account_id = ?',
      variables: [
        Variable.withString(accountId),
        Variable.withString(accountId),
      ],
      readsFrom: {_db.transactions},
    ).getSingle();
    return row.read<int>('cnt') > 0;
  }

  @override
  Future<void> deleteAccountIfUnused(String id) async {
    final used = await hasTransactions(id);
    if (used) {
      throw const DatabaseIntegrityException(
        'Rekening ini masih memiliki riwayat transaksi sehingga tidak dapat dihapus. Anda dapat menonaktifkannya (arsip).',
      );
    }
    try {
      await (_db.delete(_db.accounts)..where((a) => a.id.equals(id))).go();
    } catch (e) {
      throw DatabaseIntegrityException(
        'Rekening tidak dapat dihapus karena masih digunakan oleh data lain.',
        e,
      );
    }
  }

  String? _normalizeOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
