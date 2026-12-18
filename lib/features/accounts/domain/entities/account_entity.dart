enum AccountType {
  bank('bank', 'Rekening Bank', '#0F766E'),
  ewallet('ewallet', 'E-Wallet', '#0369A1'),
  cash('cash', 'Uang Tunai', '#B45309'),
  savings('savings', 'Tabungan', '#4338CA');

  const AccountType(this.dbValue, this.label, this.defaultColorHex);

  final String dbValue;
  final String label;
  final String defaultColorHex;

  static AccountType fromDb(String value) {
    return AccountType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => AccountType.bank,
    );
  }
}

class AccountEntity {
  const AccountEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
    required this.currentBalance,
    required this.includeInNetWorth,
    required this.isActive,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.icon,
    this.colorHex,
    this.note,
  });

  final String id;
  final String name;
  final AccountType type;
  final int openingBalance;
  final int currentBalance;
  final String? icon;
  final String? colorHex;
  final bool includeInNetWorth;
  final bool isActive;
  final int sortOrder;
  final String? note;
  final int createdAt;
  final int updatedAt;

  String get effectiveColorHex => colorHex ?? type.defaultColorHex;
}
