import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/default_categories.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/net_worth_entities.dart';

class NetWorthRepository {
  const NetWorthRepository(this._db);

  final AppDatabase _db;

  AssetEntity _mapAsset(AssetRow r) => AssetEntity(
        id: r.id,
        name: r.name,
        category: AssetCategory.fromDb(r.category),
        purchaseValue: r.purchaseValue,
        currentValue: r.currentValue,
        quantity: r.quantity,
        unitLabel: r.unitLabel,
        acquiredDate: r.acquiredDate,
        includeInNetWorth: r.includeInNetWorth,
        isActive: r.isActive,
        note: r.note,
      );

  LiabilityEntity _mapLiability(LiabilityRow r) => LiabilityEntity(
        id: r.id,
        name: r.name,
        type: LiabilityType.fromDb(r.type),
        initialAmount: r.initialAmount,
        remainingAmount: r.remainingAmount,
        interestRateBps: r.interestRateBps,
        dueDate: r.dueDate,
        includeInNetWorth: r.includeInNetWorth,
        isActive: r.isActive,
        note: r.note,
      );

  /// Live Net Worth = Liquid Assets (accounts) + Other Assets (assets) - Total Liabilities.
  Stream<NetWorthSummaryEntity> watchNetWorthSummary() {
    return _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.accounts,
            _db.transactions,
            _db.assets,
            _db.liabilities,
          },
        )
        .watch()
        .asyncMap((_) => getNetWorthSummary());
  }

  Future<NetWorthSummaryEntity> getNetWorthSummary() async {
    final liquidRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(v.current_balance), 0) AS total_liquid
      FROM accounts a
      INNER JOIN v_account_balances v ON v.account_id = a.id
      WHERE a.include_in_net_worth = 1
      ''',
      readsFrom: {_db.accounts, _db.transactions},
    ).getSingle();

    final otherRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(current_value), 0) AS total_other
      FROM assets
      WHERE is_active = 1 AND include_in_net_worth = 1
      ''',
      readsFrom: {_db.assets},
    ).getSingle();

    final liabRow = await _db.customSelect(
      '''
      SELECT COALESCE(SUM(remaining_amount), 0) AS total_liabilities
      FROM liabilities
      WHERE is_active = 1 AND include_in_net_worth = 1
      ''',
      readsFrom: {_db.liabilities},
    ).getSingle();

    return NetWorthSummaryEntity(
      liquidAssets: liquidRow.read<int>('total_liquid'),
      otherAssets: otherRow.read<int>('total_other'),
      totalLiabilities: liabRow.read<int>('total_liabilities'),
    );
  }

  Stream<List<AssetEntity>> watchAssets() {
    return (_db.select(_db.assets)
          ..orderBy([
            (a) => OrderingTerm.desc(a.isActive),
            (a) => OrderingTerm.desc(a.currentValue),
          ]))
        .watch()
        .map((rows) => rows.map(_mapAsset).toList());
  }

  Stream<AssetEntity?> watchAssetById(String id) {
    return (_db.select(_db.assets)..where((a) => a.id.equals(id)))
        .watchSingleOrNull()
        .map((r) => r == null ? null : _mapAsset(r));
  }

  Stream<List<AssetValuationEntity>> watchAssetValuations(String assetId) {
    return (_db.select(_db.assetValuations)
          ..where((v) => v.assetId.equals(assetId))
          ..orderBy([
            (v) => OrderingTerm.desc(v.valuationDate),
            (v) => OrderingTerm.desc(v.createdAt),
          ]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => AssetValuationEntity(
                  id: r.id,
                  assetId: r.assetId,
                  valuationAmount: r.valuationAmount,
                  valuationDate: r.valuationDate,
                  note: r.note,
                ),
              )
              .toList(),
        );
  }

  Future<String> createAsset({
    required String name,
    required AssetCategory category,
    required int purchaseValue,
    required int currentValue,
    double? quantity,
    String? unitLabel,
    String? acquiredDate,
    bool includeInNetWorth = true,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama aset wajib diisi.');
    }
    if (purchaseValue < 0 || currentValue < 0) {
      throw const ValidationException('Nilai aset tidak boleh negatif.');
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final valDate = acquiredDate ?? AppDateUtils.toIsoDate(DateTime.now());

    return _db.transaction(() async {
      await _db.into(_db.assets).insert(
            AssetsCompanion.insert(
              id: id,
              name: trimmed,
              category: category.dbValue,
              purchaseValue: Value(purchaseValue),
              currentValue: Value(currentValue),
              quantity: Value(quantity),
              unitLabel: Value(unitLabel),
              acquiredDate: Value(valDate),
              includeInNetWorth: Value(includeInNetWorth),
              note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await _db.into(_db.assetValuations).insert(
            AssetValuationsCompanion.insert(
              id: AppConstants.generateId(),
              assetId: id,
              valuationAmount: currentValue,
              valuationDate: valDate,
              note: const Value('Valuasi awal'),
              createdAt: now,
            ),
          );

      return id;
    });
  }

  /// Inserts a valuation history row and recomputes `assets.current_value` from the
  /// chronologically latest valuation so backdated entries never overwrite newer values.
  Future<void> addAssetValuation({
    required String assetId,
    required int valuationAmount,
    required String valuationDate,
    String? note,
  }) async {
    if (valuationAmount < 0) {
      throw const ValidationException('Nilai valuasi tidak boleh negatif.');
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    await _db.transaction(() async {
      await _db.into(_db.assetValuations).insert(
            AssetValuationsCompanion.insert(
              id: AppConstants.generateId(),
              assetId: assetId,
              valuationAmount: valuationAmount,
              valuationDate: valuationDate,
              note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              createdAt: now,
            ),
          );

      final latest = await (_db.select(_db.assetValuations)
            ..where((v) => v.assetId.equals(assetId))
            ..orderBy([
              (v) => OrderingTerm.desc(v.valuationDate),
              (v) => OrderingTerm.desc(v.createdAt),
            ])
            ..limit(1))
          .getSingle();

      await (_db.update(_db.assets)..where((a) => a.id.equals(assetId))).write(
        AssetsCompanion(
          currentValue: Value(latest.valuationAmount),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> deleteAsset(String id) async {
    await (_db.delete(_db.assets)..where((a) => a.id.equals(id))).go();
  }

  Stream<List<LiabilityEntity>> watchLiabilities() {
    return (_db.select(_db.liabilities)
          ..orderBy([
            (l) => OrderingTerm.desc(l.isActive),
            (l) => OrderingTerm.desc(l.remainingAmount),
          ]))
        .watch()
        .map((rows) => rows.map(_mapLiability).toList());
  }

  Stream<LiabilityEntity?> watchLiabilityById(String id) {
    return (_db.select(_db.liabilities)..where((l) => l.id.equals(id)))
        .watchSingleOrNull()
        .map((r) => r == null ? null : _mapLiability(r));
  }

  Stream<List<LiabilityPaymentEntity>> watchLiabilityPayments(
    String liabilityId,
  ) {
    return (_db.select(_db.liabilityPayments)
          ..where((p) => p.liabilityId.equals(liabilityId))
          ..orderBy([
            (p) => OrderingTerm.desc(p.paymentDate),
            (p) => OrderingTerm.desc(p.createdAt),
          ]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => LiabilityPaymentEntity(
                  id: r.id,
                  liabilityId: r.liabilityId,
                  transactionId: r.transactionId,
                  principalAmount: r.principalAmount,
                  interestAmount: r.interestAmount,
                  paymentDate: r.paymentDate,
                  note: r.note,
                ),
              )
              .toList(),
        );
  }

  Future<String> createLiability({
    required String name,
    required LiabilityType type,
    required int initialAmount,
    int? remainingAmount,
    String? dueDate,
    bool includeInNetWorth = true,
    String? note,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama kewajiban wajib diisi.');
    }
    if (initialAmount <= 0) {
      throw const ValidationException('Nominal utang awal harus lebih dari Rp0.');
    }
    final rem = remainingAmount ?? initialAmount;
    if (rem < 0 || rem > initialAmount) {
      throw const ValidationException(
        'Sisa utang harus berada antara Rp0 dan nominal awal.',
      );
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.into(_db.liabilities).insert(
          LiabilitiesCompanion.insert(
            id: id,
            name: trimmed,
            type: type.dbValue,
            initialAmount: initialAmount,
            remainingAmount: rem,
            dueDate: Value(dueDate),
            includeInNetWorth: Value(includeInNetWorth),
            isActive: Value(rem > 0),
            note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  /// Atomically records a partial or full liability payment.
  /// If [payFromAccountId] is provided, also inserts an expense transaction on
  /// `DefaultCategories.systemDebtPaymentId` for `principal + interest`.
  Future<void> recordLiabilityPayment({
    required String liabilityId,
    required int principalAmount,
    int interestAmount = 0,
    String? payFromAccountId,
    required DateTime paymentDate,
    String? note,
  }) async {
    if (principalAmount <= 0) {
      throw const ValidationException('Nominal pembayaran pokok harus > Rp0.');
    }
    if (interestAmount < 0) {
      throw const ValidationException('Nominal bunga tidak boleh negatif.');
    }

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final dateIso = AppDateUtils.toIsoDate(paymentDate);

    await _db.transaction(() async {
      final liability = await (_db.select(_db.liabilities)
            ..where((l) => l.id.equals(liabilityId)))
          .getSingleOrNull();
      if (liability == null) {
        throw const NotFoundException('Data kewajiban tidak ditemukan.');
      }
      if (principalAmount > liability.remainingAmount) {
        throw const ValidationException(
          'Pembayaran pokok melebihi sisa utang saat ini.',
        );
      }

      String? linkedTxId;
      if (payFromAccountId != null && payFromAccountId.isNotEmpty) {
        linkedTxId = AppConstants.generateId();
        await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                id: linkedTxId,
                type: 'expense',
                amount: principalAmount + interestAmount,
                accountId: payFromAccountId,
                categoryId: const Value(DefaultCategories.systemDebtPaymentId),
                transactionDate: paymentDate.toUtc().millisecondsSinceEpoch,
                note: Value(
                  note?.trim().isNotEmpty == true
                      ? 'Bayar ${liability.name}: ${note!.trim()}'
                      : 'Pembayaran ${liability.name}',
                ),
                createdAt: now,
                updatedAt: now,
              ),
            );
      }

      await _db.into(_db.liabilityPayments).insert(
            LiabilityPaymentsCompanion.insert(
              id: AppConstants.generateId(),
              liabilityId: liabilityId,
              transactionId: Value(linkedTxId),
              principalAmount: principalAmount,
              interestAmount: Value(interestAmount),
              paymentDate: dateIso,
              note: Value(note?.trim().isEmpty == true ? null : note?.trim()),
              createdAt: now,
            ),
          );

      final newRemaining = liability.remainingAmount - principalAmount;
      await (_db.update(_db.liabilities)
            ..where((l) => l.id.equals(liabilityId)))
          .write(
        LiabilitiesCompanion(
          remainingAmount: Value(newRemaining),
          isActive: Value(newRemaining > 0),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> deleteLiability(String id) async {
    await (_db.delete(_db.liabilities)..where((l) => l.id.equals(id))).go();
  }

  /// Upserts today's Net Worth snapshot for historical trend charts.
  Future<void> captureSnapshot({String source = 'manual'}) async {
    final summary = await getNetWorthSummary();
    final todayIso = AppDateUtils.toIsoDate(DateTime.now());
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    final existing = await (_db.select(_db.netWorthSnapshots)
          ..where((s) => s.snapshotDate.equals(todayIso)))
        .getSingleOrNull();

    if (existing != null) {
      await (_db.update(_db.netWorthSnapshots)
            ..where((s) => s.id.equals(existing.id)))
          .write(
        NetWorthSnapshotsCompanion(
          liquidAssets: Value(summary.liquidAssets),
          otherAssets: Value(summary.otherAssets),
          totalAssets: Value(summary.totalAssets),
          totalLiabilities: Value(summary.totalLiabilities),
          netWorth: Value(summary.netWorth),
          source: Value(source),
        ),
      );
    } else {
      await _db.into(_db.netWorthSnapshots).insert(
            NetWorthSnapshotsCompanion.insert(
              id: AppConstants.generateId(),
              snapshotDate: todayIso,
              liquidAssets: Value(summary.liquidAssets),
              otherAssets: Value(summary.otherAssets),
              totalAssets: Value(summary.totalAssets),
              totalLiabilities: Value(summary.totalLiabilities),
              netWorth: Value(summary.netWorth),
              source: Value(source),
              createdAt: now,
            ),
          );
    }
  }
}
