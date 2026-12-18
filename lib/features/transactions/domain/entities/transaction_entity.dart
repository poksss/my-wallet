enum TransactionType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan'),
  transfer('transfer', 'Transfer');

  const TransactionType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static TransactionType fromDb(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => TransactionType.expense,
    );
  }
}

class TransactionEntity {
  const TransactionEntity({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.accountName,
    required this.transactionDate,
    required this.createdAt,
    required this.updatedAt,
    this.toAccountId,
    this.toAccountName,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColorHex,
    this.recurringId,
    this.note,
  });

  final String id;
  final TransactionType type;
  final int amount;
  final String accountId;
  final String accountName;
  final String? toAccountId;
  final String? toAccountName;
  final String? categoryId;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColorHex;
  final String? recurringId;
  final DateTime transactionDate;
  final String? note;
  final int createdAt;
  final int updatedAt;

  String get displayTitle {
    if (note != null && note!.trim().isNotEmpty) return note!.trim();
    if (type == TransactionType.transfer) {
      return 'Transfer ke ${toAccountName ?? 'Rekening'}';
    }
    return categoryName ?? type.label;
  }
}

class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.accountId,
    this.categoryId,
    this.startDateMs,
    this.endDateMs,
    this.searchQuery = '',
    this.limit,
  });

  final TransactionType? type;
  final String? accountId;
  final String? categoryId;
  final int? startDateMs;
  final int? endDateMs;
  final String searchQuery;
  final int? limit;

  bool get hasActiveFilters =>
      type != null ||
      accountId != null ||
      categoryId != null ||
      startDateMs != null ||
      endDateMs != null ||
      searchQuery.trim().isNotEmpty;

  TransactionFilter copyWith({
    TransactionType? type,
    bool clearType = false,
    String? accountId,
    bool clearAccount = false,
    String? categoryId,
    bool clearCategory = false,
    int? startDateMs,
    int? endDateMs,
    bool clearDateRange = false,
    String? searchQuery,
    int? limit,
  }) {
    return TransactionFilter(
      type: clearType ? null : (type ?? this.type),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      startDateMs: clearDateRange ? null : (startDateMs ?? this.startDateMs),
      endDateMs: clearDateRange ? null : (endDateMs ?? this.endDateMs),
      searchQuery: searchQuery ?? this.searchQuery,
      limit: limit ?? this.limit,
    );
  }
}
