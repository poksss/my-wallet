class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    required this.sortOrder,
    this.isSystem = false,
  });

  final String id;
  final String name;
  final String type; // 'income' | 'expense'
  final String icon;
  final String colorHex;
  final int sortOrder;
  final bool isSystem;
}

abstract final class DefaultCategories {
  static const String systemAdminFeeId = 'cat_sys_admin_fee';
  static const String systemDebtPaymentId = 'cat_sys_debt_payment';

  static const List<DefaultCategorySeed> all = [
    // Expense categories
    DefaultCategorySeed(
      id: 'cat_exp_food',
      name: 'Makanan & Minuman',
      type: 'expense',
      icon: 'restaurant',
      colorHex: '#F43F5E',
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_bills',
      name: 'Tagihan & Utilitas',
      type: 'expense',
      icon: 'bolt',
      colorHex: '#F59E0B',
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_shopping',
      name: 'Belanja',
      type: 'expense',
      icon: 'shopping_bag',
      colorHex: '#8B5CF6',
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_transport',
      name: 'Transportasi',
      type: 'expense',
      icon: 'directions_car',
      colorHex: '#0EA5E9',
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_entertainment',
      name: 'Hiburan',
      type: 'expense',
      icon: 'movie',
      colorHex: '#EC4899',
      sortOrder: 5,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_health',
      name: 'Kesehatan',
      type: 'expense',
      icon: 'favorite',
      colorHex: '#14B8A6',
      sortOrder: 6,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_education',
      name: 'Pendidikan',
      type: 'expense',
      icon: 'school',
      colorHex: '#6366F1',
      sortOrder: 7,
    ),
    DefaultCategorySeed(
      id: systemAdminFeeId,
      name: 'Biaya Admin',
      type: 'expense',
      icon: 'receipt_long',
      colorHex: '#64748B',
      sortOrder: 8,
      isSystem: true,
    ),
    DefaultCategorySeed(
      id: systemDebtPaymentId,
      name: 'Pembayaran Utang',
      type: 'expense',
      icon: 'credit_card',
      colorHex: '#475569',
      sortOrder: 9,
      isSystem: true,
    ),
    DefaultCategorySeed(
      id: 'cat_exp_other',
      name: 'Pengeluaran Lainnya',
      type: 'expense',
      icon: 'more_horiz',
      colorHex: '#94A3B8',
      sortOrder: 10,
    ),

    // Income categories
    DefaultCategorySeed(
      id: 'cat_inc_salary',
      name: 'Gaji',
      type: 'income',
      icon: 'work',
      colorHex: '#10B981',
      sortOrder: 1,
    ),
    DefaultCategorySeed(
      id: 'cat_inc_freelance',
      name: 'Freelance',
      type: 'income',
      icon: 'laptop_mac',
      colorHex: '#06B6D4',
      sortOrder: 2,
    ),
    DefaultCategorySeed(
      id: 'cat_inc_bonus',
      name: 'Bonus & Hadiah',
      type: 'income',
      icon: 'card_giftcard',
      colorHex: '#22C55E',
      sortOrder: 3,
    ),
    DefaultCategorySeed(
      id: 'cat_inc_investment',
      name: 'Investasi & Dividen',
      type: 'income',
      icon: 'trending_up',
      colorHex: '#0D9488',
      sortOrder: 4,
    ),
    DefaultCategorySeed(
      id: 'cat_inc_other',
      name: 'Pemasukan Lainnya',
      type: 'income',
      icon: 'more_horiz',
      colorHex: '#64748B',
      sortOrder: 5,
    ),
  ];
}
