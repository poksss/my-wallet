import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../security/data/services/pin_crypto_service.dart';
import 'backup_migrator.dart';

class BackupEnvelopeInfo {
  const BackupEnvelopeInfo({
    required this.encrypted,
    required this.dbSchemaVersion,
    required this.exportedAtIso,
  });

  final bool encrypted;
  final int dbSchemaVersion;
  final String exportedAtIso;
}

class BackupPreview {
  const BackupPreview({
    required this.encrypted,
    required this.dbSchemaVersion,
    required this.appVersion,
    required this.exportedAt,
    required this.recordCounts,
    required this.tables,
  });

  final bool encrypted;
  final int dbSchemaVersion;
  final String appVersion;
  final DateTime exportedAt;
  final Map<String, int> recordCounts;
  final Map<String, List<Map<String, dynamic>>> tables;

  int get totalUserRecords =>
      (recordCounts['accounts'] ?? 0) +
      (recordCounts['transactions'] ?? 0) +
      (recordCounts['budgets'] ?? 0) +
      (recordCounts['assets'] ?? 0) +
      (recordCounts['liabilities'] ?? 0) +
      (recordCounts['financial_goals'] ?? 0);

  bool get isEmptyBackup => totalUserRecords == 0;
}

/// Full 13-table JSON Backup & 6-Stage Validated Atomic Restore Service
/// following `docs/07-security-and-backup.md`.
class BackupService {
  BackupService(
    this._db, {
    PinCryptoService? crypto,
    BackupPayloadMigrator? migrator,
  })  : _crypto = crypto ?? const PinCryptoService(),
        _migrator = migrator ?? BackupPayloadMigrator();

  static const String appId = 'personal_finance_dashboard';
  static const int formatVersion = 1;
  static const int maxBackupBytes = 50 * 1024 * 1024; // 50 MB safety limit
  static const String _lastBackupSettingKey = 'last_backup_at_ms';

  static const List<String> allTableKeys = [
    'accounts',
    'categories',
    'recurring_transactions',
    'transactions',
    'budgets',
    'assets',
    'asset_valuations',
    'liabilities',
    'liability_payments',
    'financial_goals',
    'goal_contributions',
    'net_worth_snapshots',
    'app_settings',
  ];

  final AppDatabase _db;
  final PinCryptoService _crypto;
  final BackupPayloadMigrator _migrator;

  Future<DateTime?> getLastBackupAt() async {
    final row = await (_db.select(_db.appSettings)
          ..where((s) => s.key.equals(_lastBackupSettingKey)))
        .getSingleOrNull();
    final ms = int.tryParse(row?.value ?? '');
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
  }

  Future<void> _recordLastBackupAt(DateTime when) async {
    final nowMs = when.toUtc().millisecondsSinceEpoch;
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _lastBackupSettingKey,
            value: nowMs.toString(),
            updatedAt: nowMs,
          ),
        );
  }

  /// Serializes all 13 tables into the documented JSON envelope (encrypted or plaintext).
  Future<String> createBackupJson({
    bool encrypted = true,
    String? passphrase,
  }) async {
    if (encrypted && (passphrase == null || passphrase.length < 6)) {
      throw const ValidationException(
        'Passphrase enkripsi minimal 6 karakter.',
      );
    }

    final now = DateTime.now().toUtc();
    final accounts = await _db.select(_db.accounts).get();
    final categories = await _db.select(_db.categories).get();
    final recurring = await _db.select(_db.recurringTransactions).get();
    final transactions = await _db.select(_db.transactions).get();
    final budgets = await _db.select(_db.budgets).get();
    final assets = await _db.select(_db.assets).get();
    final assetValuations = await _db.select(_db.assetValuations).get();
    final liabilities = await _db.select(_db.liabilities).get();
    final liabilityPayments = await _db.select(_db.liabilityPayments).get();
    final goals = await _db.select(_db.financialGoals).get();
    final goalContributions = await _db.select(_db.goalContributions).get();
    final snapshots = await _db.select(_db.netWorthSnapshots).get();
    final settings = await _db.select(_db.appSettings).get();

    final tables = <String, List<Map<String, dynamic>>>{
      'accounts': accounts.map((r) => r.toJson()).toList(),
      'categories': categories.map((r) => r.toJson()).toList(),
      'recurring_transactions': recurring.map((r) => r.toJson()).toList(),
      'transactions': transactions.map((r) => r.toJson()).toList(),
      'budgets': budgets.map((r) => r.toJson()).toList(),
      'assets': assets.map((r) => r.toJson()).toList(),
      'asset_valuations': assetValuations.map((r) => r.toJson()).toList(),
      'liabilities': liabilities.map((r) => r.toJson()).toList(),
      'liability_payments': liabilityPayments.map((r) => r.toJson()).toList(),
      'financial_goals': goals.map((r) => r.toJson()).toList(),
      'goal_contributions': goalContributions.map((r) => r.toJson()).toList(),
      'net_worth_snapshots': snapshots.map((r) => r.toJson()).toList(),
      'app_settings': settings.map((r) => r.toJson()).toList(),
    };

    final recordCounts = {
      for (final entry in tables.entries) entry.key: entry.value.length,
    };

    final checksum = await _crypto.computeCanonicalSha256(tables);

    final payload = <String, dynamic>{
      'metadata': {
        'format_version': formatVersion,
        'db_schema_version': _db.schemaVersion,
        'app_version': AppConstants.appVersion,
        'exported_at_epoch_ms': now.millisecondsSinceEpoch,
        'record_counts': recordCounts,
        'checksum_sha256': checksum,
      },
      'tables': tables,
    };

    final envelope = <String, dynamic>{
      'app_id': appId,
      'format_version': formatVersion,
      'db_schema_version': _db.schemaVersion,
      'exported_at': now.toIso8601String(),
      'encrypted': encrypted,
    };

    if (encrypted) {
      final cipher = await _crypto.encryptBackupPayload(
        plaintext: jsonEncode(payload),
        passphrase: passphrase!,
      );
      envelope['kdf'] = {
        'algorithm': PinCryptoService.kdfAlgorithmName,
        'iterations': cipher.iterations,
        'salt_base64': cipher.saltBase64,
      };
      envelope['cipher'] = {
        'algorithm': PinCryptoService.cipherAlgorithmName,
        'nonce_base64': cipher.nonceBase64,
        'ciphertext_base64': cipher.ciphertextBase64,
        'mac_base64': cipher.macBase64,
      };
    } else {
      envelope['payload'] = payload;
    }

    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Exports backup via Android SAF (`FilePicker.saveFile`). Returns saved URI or null if cancelled.
  Future<Uri?> exportBackupViaSaf({
    required bool encrypted,
    String? passphrase,
  }) async {
    final jsonContent = await createBackupJson(
      encrypted: encrypted,
      passphrase: passphrase,
    );
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    final dateSlug = AppDateUtils.toIsoDate(DateTime.now());
    final ext = encrypted ? 'mwbackup' : 'json';
    final fileName = 'mywallet_backup_$dateSlug.$ext';

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Simpan File Backup Personal Finance',
      fileName: fileName,
      bytes: bytes,
    );
    if (savedUri != null) {
      await _recordLastBackupAt(DateTime.now());
    }
    return savedUri;
  }

  /// Stage 1: Inspects envelope header without decrypting payload.
  BackupEnvelopeInfo inspectEnvelope(String rawJson) {
    final byteLen = utf8.encode(rawJson).length;
    if (byteLen > maxBackupBytes) {
      throw const ValidationException(
        'Ukuran file backup melebihi batas aman 50 MB.',
      );
    }

    final Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Root JSON bukan objek.');
      }
      envelope = decoded;
    } catch (_) {
      throw const ValidationException(
        'Format file tidak valid. Pastikan Anda memilih file backup JSON/.mwbackup yang benar.',
      );
    }

    if (envelope['app_id'] != appId) {
      throw const ValidationException(
        'File ini bukan file backup resmi Personal Finance Dashboard.',
      );
    }

    final encrypted = envelope['encrypted'] == true;
    final schemaVer = (envelope['db_schema_version'] as num?)?.toInt() ?? 0;
    final exportedAtIso = envelope['exported_at'] as String? ?? '';

    return BackupEnvelopeInfo(
      encrypted: encrypted,
      dbSchemaVersion: schemaVer,
      exportedAtIso: exportedAtIso,
    );
  }

  /// Stages 1–5: Parse -> Decrypt -> Version Check & Migrate -> Checksum -> Relational Integrity Pre-Check.
  Future<BackupPreview> prepareRestorePreview(
    String rawJson, {
    String? passphrase,
  }) async {
    final info = inspectEnvelope(rawJson);
    final envelope = jsonDecode(rawJson) as Map<String, dynamic>;

    // Stage 2: Decryption & GCM authentication
    Map<String, dynamic> payload;
    if (info.encrypted) {
      final kdf = envelope['kdf'] as Map<String, dynamic>?;
      final cipherMap = envelope['cipher'] as Map<String, dynamic>?;
      if (kdf == null || cipherMap == null) {
        throw const ValidationException(
          'Struktur enkripsi file backup tidak lengkap atau rusak.',
        );
      }
      final cipher = EncryptedBackupCipher(
        saltBase64: kdf['salt_base64'] as String? ?? '',
        iterations: (kdf['iterations'] as num?)?.toInt() ?? 0,
        nonceBase64: cipherMap['nonce_base64'] as String? ?? '',
        ciphertextBase64: cipherMap['ciphertext_base64'] as String? ?? '',
        macBase64: cipherMap['mac_base64'] as String? ?? '',
      );
      final decryptedJson = await _crypto.decryptBackupPayload(
        cipher: cipher,
        passphrase: passphrase ?? '',
      );
      final decodedPayload = jsonDecode(decryptedJson);
      if (decodedPayload is! Map<String, dynamic>) {
        throw const ValidationException('Payload backup terdekripsi tidak valid.');
      }
      payload = decodedPayload;
    } else {
      final rawPayload = envelope['payload'];
      if (rawPayload is! Map<String, dynamic>) {
        throw const ValidationException('Payload backup tidak ditemukan.');
      }
      payload = rawPayload;
    }

    final metadata = payload['metadata'] as Map<String, dynamic>?;
    final rawTables = payload['tables'] as Map<String, dynamic>?;
    if (metadata == null || rawTables == null) {
      throw const ValidationException('Metadata atau tabel backup tidak lengkap.');
    }

    // Stage 3: Version compatibility & migration
    final schemaVersion =
        (metadata['db_schema_version'] as num?)?.toInt() ?? info.dbSchemaVersion;
    payload = _migrator.migrateIfNeeded(
      payload: payload,
      backupSchemaVersion: schemaVersion,
    );

    final migratedMeta = payload['metadata'] as Map<String, dynamic>;
    final migratedTablesRaw = payload['tables'] as Map<String, dynamic>;

    // Stage 4: SHA-256 Checksum integrity verification
    final expectedChecksum = migratedMeta['checksum_sha256'] as String? ?? '';
    final actualChecksum =
        await _crypto.computeCanonicalSha256(migratedTablesRaw);
    if (expectedChecksum.isEmpty || expectedChecksum != actualChecksum) {
      throw const SecurityException(
        'Checksum integritas gagal! File backup mungkin korup atau telah diubah.',
      );
    }

    // Stage 5: Relational & Domain Integrity Pre-Check
    final typedTables = <String, List<Map<String, dynamic>>>{};
    for (final key in allTableKeys) {
      final list = migratedTablesRaw[key];
      if (list == null) {
        typedTables[key] = const [];
        continue;
      }
      if (list is! List) {
        throw ValidationException('Struktur tabel "$key" tidak valid.');
      }
      typedTables[key] = list
          .map((item) {
            if (item is! Map) {
              throw ValidationException('Baris pada tabel "$key" tidak valid.');
            }
            return Map<String, dynamic>.from(item);
          })
          .toList();
    }

    _validateDomainAndRelationalIntegrity(typedTables);

    final recordCounts = {
      for (final key in allTableKeys) key: typedTables[key]!.length,
    };

    final exportedMs =
        (migratedMeta['exported_at_epoch_ms'] as num?)?.toInt() ??
            DateTime.now().toUtc().millisecondsSinceEpoch;

    return BackupPreview(
      encrypted: info.encrypted,
      dbSchemaVersion: schemaVersion,
      appVersion: migratedMeta['app_version'] as String? ?? '1.0.0',
      exportedAt: DateTime.fromMillisecondsSinceEpoch(exportedMs, isUtc: true)
          .toLocal(),
      recordCounts: recordCounts,
      tables: typedTables,
    );
  }

  void _validateDomainAndRelationalIntegrity(
    Map<String, List<Map<String, dynamic>>> tables,
  ) {
    final accountIds = <String>{};
    for (final row in tables['accounts']!) {
      final acc = AccountRow.fromJson(row);
      accountIds.add(acc.id);
    }

    final categoryIds = <String>{};
    for (final row in tables['categories']!) {
      final cat = CategoryRow.fromJson(row);
      categoryIds.add(cat.id);
    }

    final recurringIds = <String>{};
    for (final row in tables['recurring_transactions']!) {
      final rec = RecurringTransactionRow.fromJson(row);
      if (rec.amount <= 0) {
        throw const ValidationException(
          'Data tidak valid: nominal transaksi berulang harus > 0.',
        );
      }
      if (!accountIds.contains(rec.accountId)) {
        throw const ValidationException(
          'Integritas relasi rusak: rekening pada transaksi berulang tidak ditemukan.',
        );
      }
      recurringIds.add(rec.id);
    }

    for (final row in tables['transactions']!) {
      final tx = TransactionRow.fromJson(row);
      if (tx.amount <= 0) {
        throw const ValidationException(
          'Data tidak valid: nominal transaksi harus > 0.',
        );
      }
      if (!const {'income', 'expense', 'transfer'}.contains(tx.type)) {
        throw ValidationException('Tipe transaksi tidak valid: ${tx.type}.');
      }
      if (!accountIds.contains(tx.accountId)) {
        throw const ValidationException(
          'Integritas relasi rusak: account_id transaksi tidak ditemukan.',
        );
      }
      if (tx.type == 'transfer') {
        if (tx.toAccountId == null ||
            tx.toAccountId == tx.accountId ||
            !accountIds.contains(tx.toAccountId)) {
          throw const ValidationException(
            'Integritas relasi rusak: rekening tujuan transfer tidak valid.',
          );
        }
      }
      if (tx.categoryId != null && !categoryIds.contains(tx.categoryId)) {
        throw const ValidationException(
          'Integritas relasi rusak: category_id transaksi tidak ditemukan.',
        );
      }
      if (tx.recurringId != null && !recurringIds.contains(tx.recurringId)) {
        throw const ValidationException(
          'Integritas relasi rusak: recurring_id transaksi tidak ditemukan.',
        );
      }
    }

    for (final row in tables['budgets']!) {
      final b = BudgetRow.fromJson(row);
      if (b.limitAmount <= 0 || b.month < 1 || b.month > 12) {
        throw const ValidationException('Data anggaran tidak valid.');
      }
      if (b.categoryId != null && !categoryIds.contains(b.categoryId)) {
        throw const ValidationException(
          'Integritas relasi rusak: kategori anggaran tidak ditemukan.',
        );
      }
    }

    final assetIds = {
      for (final row in tables['assets']!) AssetRow.fromJson(row).id,
    };
    for (final row in tables['asset_valuations']!) {
      final v = AssetValuationRow.fromJson(row);
      if (!assetIds.contains(v.assetId)) {
        throw const ValidationException(
          'Integritas relasi rusak: aset pada riwayat valuasi tidak ditemukan.',
        );
      }
    }

    final liabilityIds = {
      for (final row in tables['liabilities']!) LiabilityRow.fromJson(row).id,
    };
    for (final row in tables['liability_payments']!) {
      final p = LiabilityPaymentRow.fromJson(row);
      if (!liabilityIds.contains(p.liabilityId)) {
        throw const ValidationException(
          'Integritas relasi rusak: liabilitas pada pembayaran tidak ditemukan.',
        );
      }
    }

    final goalIds = {
      for (final row in tables['financial_goals']!)
        FinancialGoalRow.fromJson(row).id,
    };
    for (final row in tables['goal_contributions']!) {
      final c = GoalContributionRow.fromJson(row);
      if (!goalIds.contains(c.goalId)) {
        throw const ValidationException(
          'Integritas relasi rusak: target pada kontribusi goal tidak ditemukan.',
        );
      }
    }
  }

  /// Stage 6: Atomic Restore Transaction (child -> parent delete, parent -> child insert,
  /// followed by `PRAGMA foreign_key_check` which rolls back the entire transaction on any violation).
  Future<void> executeAtomicRestore(BackupPreview preview) async {
    final t = preview.tables;

    await _db.transaction(() async {
      // 1. Delete existing rows in child -> parent order
      await _db.delete(_db.goalContributions).go();
      await _db.delete(_db.liabilityPayments).go();
      await _db.delete(_db.assetValuations).go();
      await _db.delete(_db.transactions).go();
      await _db.delete(_db.budgets).go();
      await _db.delete(_db.recurringTransactions).go();
      await _db.delete(_db.financialGoals).go();
      await _db.delete(_db.liabilities).go();
      await _db.delete(_db.assets).go();
      await _db.delete(_db.netWorthSnapshots).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.accounts).go();
      await _db.delete(_db.appSettings).go();

      // 2. Insert restored rows in parent -> child order
      await _db.batch((b) {
        if (t['accounts']!.isNotEmpty) {
          b.insertAll(
            _db.accounts,
            t['accounts']!.map(AccountRow.fromJson).toList(),
          );
        }
        if (t['categories']!.isNotEmpty) {
          b.insertAll(
            _db.categories,
            t['categories']!.map(CategoryRow.fromJson).toList(),
          );
        }
        if (t['recurring_transactions']!.isNotEmpty) {
          b.insertAll(
            _db.recurringTransactions,
            t['recurring_transactions']!
                .map(RecurringTransactionRow.fromJson)
                .toList(),
          );
        }
        if (t['transactions']!.isNotEmpty) {
          b.insertAll(
            _db.transactions,
            t['transactions']!.map(TransactionRow.fromJson).toList(),
          );
        }
        if (t['budgets']!.isNotEmpty) {
          b.insertAll(
            _db.budgets,
            t['budgets']!.map(BudgetRow.fromJson).toList(),
          );
        }
        if (t['assets']!.isNotEmpty) {
          b.insertAll(
            _db.assets,
            t['assets']!.map(AssetRow.fromJson).toList(),
          );
        }
        if (t['asset_valuations']!.isNotEmpty) {
          b.insertAll(
            _db.assetValuations,
            t['asset_valuations']!.map(AssetValuationRow.fromJson).toList(),
          );
        }
        if (t['liabilities']!.isNotEmpty) {
          b.insertAll(
            _db.liabilities,
            t['liabilities']!.map(LiabilityRow.fromJson).toList(),
          );
        }
        if (t['liability_payments']!.isNotEmpty) {
          b.insertAll(
            _db.liabilityPayments,
            t['liability_payments']!.map(LiabilityPaymentRow.fromJson).toList(),
          );
        }
        if (t['financial_goals']!.isNotEmpty) {
          b.insertAll(
            _db.financialGoals,
            t['financial_goals']!.map(FinancialGoalRow.fromJson).toList(),
          );
        }
        if (t['goal_contributions']!.isNotEmpty) {
          b.insertAll(
            _db.goalContributions,
            t['goal_contributions']!.map(GoalContributionRow.fromJson).toList(),
          );
        }
        if (t['net_worth_snapshots']!.isNotEmpty) {
          b.insertAll(
            _db.netWorthSnapshots,
            t['net_worth_snapshots']!.map(NetWorthSnapshotRow.fromJson).toList(),
          );
        }
        if (t['app_settings']!.isNotEmpty) {
          b.insertAll(
            _db.appSettings,
            t['app_settings']!.map(AppSettingRow.fromJson).toList(),
          );
        }
      });

      // 3. Enforce PRAGMA foreign_key_check inside the transaction
      final fkErrors = await _db.customSelect('PRAGMA foreign_key_check;').get();
      if (fkErrors.isNotEmpty) {
        throw const ValidationException(
          'Restore dibatalkan otomatis karena ditemukan pelanggaran Foreign Key.',
        );
      }
    });
  }
}
