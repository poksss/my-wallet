import '../../../../core/utils/financial_math.dart';

enum AssetCategory {
  gold('gold', 'Emas'),
  stock('stock', 'Saham'),
  mutualFund('mutual_fund', 'Reksa Dana'),
  crypto('crypto', 'Cryptocurrency'),
  vehicle('vehicle', 'Kendaraan'),
  property('property', 'Properti'),
  other('other', 'Aset Lainnya');

  const AssetCategory(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static AssetCategory fromDb(String value) => AssetCategory.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => AssetCategory.other,
      );
}

enum LiabilityType {
  loan('loan', 'Pinjaman'),
  installment('installment', 'Cicilan'),
  creditCard('credit_card', 'Kartu Kredit'),
  personalDebt('personal_debt', 'Utang Pribadi'),
  other('other', 'Kewajiban Lainnya');

  const LiabilityType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static LiabilityType fromDb(String value) => LiabilityType.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => LiabilityType.other,
      );
}

class AssetEntity {
  const AssetEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.purchaseValue,
    required this.currentValue,
    required this.includeInNetWorth,
    required this.isActive,
    this.quantity,
    this.unitLabel,
    this.acquiredDate,
    this.note,
  });

  final String id;
  final String name;
  final AssetCategory category;
  final int purchaseValue;
  final int currentValue;
  final double? quantity;
  final String? unitLabel;
  final String? acquiredDate;
  final bool includeInNetWorth;
  final bool isActive;
  final String? note;

  int get unrealizedGainLoss => currentValue - purchaseValue;

  double? get returnPercent => FinancialMath.percentageChange(
        current: currentValue,
        previous: purchaseValue,
      );
}

class AssetValuationEntity {
  const AssetValuationEntity({
    required this.id,
    required this.assetId,
    required this.valuationAmount,
    required this.valuationDate,
    this.note,
  });

  final String id;
  final String assetId;
  final int valuationAmount;
  final String valuationDate;
  final String? note;
}

class LiabilityEntity {
  const LiabilityEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.initialAmount,
    required this.remainingAmount,
    required this.includeInNetWorth,
    required this.isActive,
    this.interestRateBps,
    this.dueDate,
    this.note,
  });

  final String id;
  final String name;
  final LiabilityType type;
  final int initialAmount;
  final int remainingAmount;
  final int? interestRateBps;
  final String? dueDate;
  final bool includeInNetWorth;
  final bool isActive;
  final String? note;

  int get paidAmount => (initialAmount - remainingAmount).clamp(0, initialAmount);

  double get paidPercent =>
      initialAmount > 0 ? (paidAmount * 100.0) / initialAmount : 0.0;
}

class LiabilityPaymentEntity {
  const LiabilityPaymentEntity({
    required this.id,
    required this.liabilityId,
    required this.principalAmount,
    required this.interestAmount,
    required this.paymentDate,
    this.transactionId,
    this.note,
  });

  final String id;
  final String liabilityId;
  final String? transactionId;
  final int principalAmount;
  final int interestAmount;
  final String paymentDate;
  final String? note;

  int get totalPaid => principalAmount + interestAmount;
}

class NetWorthSummaryEntity {
  const NetWorthSummaryEntity({
    required this.liquidAssets,
    required this.otherAssets,
    required this.totalLiabilities,
  });

  final int liquidAssets;
  final int otherAssets;
  final int totalLiabilities;

  int get totalAssets => liquidAssets + otherAssets;

  int get netWorth => totalAssets - totalLiabilities;
}
