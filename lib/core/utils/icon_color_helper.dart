import 'package:material_ui/material_ui.dart';

import '../../features/accounts/domain/entities/account_entity.dart';

abstract final class IconColorHelper {
  static Color parseHex(String? hex, {Color fallback = const Color(0xFF0D9488)}) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '');
    final value = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
    return value == null ? fallback : Color(value);
  }

  static IconData accountIcon(AccountType type) {
    return switch (type) {
      AccountType.bank => Icons.account_balance_rounded,
      AccountType.ewallet => Icons.smartphone_rounded,
      AccountType.cash => Icons.payments_rounded,
      AccountType.savings => Icons.savings_rounded,
    };
  }

  static const Map<String, IconData> categoryIcons = {
    'restaurant': Icons.restaurant_rounded,
    'bolt': Icons.bolt_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'directions_car': Icons.directions_car_rounded,
    'movie': Icons.movie_rounded,
    'favorite': Icons.favorite_rounded,
    'school': Icons.school_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'credit_card': Icons.credit_card_rounded,
    'work': Icons.work_rounded,
    'laptop_mac': Icons.laptop_mac_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'trending_up': Icons.trending_up_rounded,
    'home': Icons.home_rounded,
    'flight': Icons.flight_rounded,
    'more_horiz': Icons.more_horiz_rounded,
  };

  static IconData categoryIcon(String? iconName) {
    return categoryIcons[iconName] ?? Icons.category_rounded;
  }

  static const List<String> paletteHexes = [
    '#0F766E',
    '#4338CA',
    '#0369A1',
    '#B45309',
    '#F43F5E',
    '#8B5CF6',
    '#10B981',
    '#EC4899',
  ];
}
