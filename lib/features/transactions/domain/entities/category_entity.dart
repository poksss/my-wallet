enum CategoryType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan');

  const CategoryType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static CategoryType fromDb(String value) {
    return CategoryType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CategoryType.expense,
    );
  }
}

class CategoryEntity {
  const CategoryEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    required this.isSystem,
    required this.isActive,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final CategoryType type;
  final String icon;
  final String colorHex;
  final bool isSystem;
  final bool isActive;
  final int sortOrder;
  final int createdAt;
  final int updatedAt;
}
