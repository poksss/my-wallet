import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/repositories/net_worth_repository.dart';
import '../../domain/entities/net_worth_entities.dart';

final netWorthRepositoryProvider = Provider<NetWorthRepository>((ref) {
  return NetWorthRepository(ref.watch(appDatabaseProvider));
});

final netWorthSummaryProvider = StreamProvider<NetWorthSummaryEntity>((ref) {
  return ref.watch(netWorthRepositoryProvider).watchNetWorthSummary();
});

final allAssetsProvider = StreamProvider<List<AssetEntity>>((ref) {
  return ref.watch(netWorthRepositoryProvider).watchAssets();
});

final assetByIdProvider =
    StreamProvider.family<AssetEntity?, String>((ref, id) {
  return ref.watch(netWorthRepositoryProvider).watchAssetById(id);
});

final assetValuationsProvider =
    StreamProvider.family<List<AssetValuationEntity>, String>((ref, assetId) {
  return ref.watch(netWorthRepositoryProvider).watchAssetValuations(assetId);
});

final allLiabilitiesProvider = StreamProvider<List<LiabilityEntity>>((ref) {
  return ref.watch(netWorthRepositoryProvider).watchLiabilities();
});

final liabilityByIdProvider =
    StreamProvider.family<LiabilityEntity?, String>((ref, id) {
  return ref.watch(netWorthRepositoryProvider).watchLiabilityById(id);
});

final liabilityPaymentsProvider =
    StreamProvider.family<List<LiabilityPaymentEntity>, String>((ref, id) {
  return ref.watch(netWorthRepositoryProvider).watchLiabilityPayments(id);
});
