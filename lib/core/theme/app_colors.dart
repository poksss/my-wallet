import 'package:material_ui/material_ui.dart';

/// Color tokens aligned with our approved modern fintech Teal–Indigo design system.
abstract final class AppColors {
  // Light Mode
  static const Color lightBackground = Color(0xFFF3F6FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEF2F8);
  static const Color lightTextPrimary = Color(0xFF0B1324);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE4E9F2);

  static const Color lightPrimary = Color(0xFF0D9488);
  static const Color lightSecondary = Color(0xFF4F46E5);
  static const Color lightPrimarySoft = Color(0x1F0D9488);

  static const Color lightIncome = Color(0xFF10B981);
  static const Color lightIncomeSoft = Color(0x1F10B981);
  static const Color lightExpense = Color(0xFFF43F5E);
  static const Color lightExpenseSoft = Color(0x1CF43F5E);
  static const Color lightTransfer = Color(0xFF3B82F6);
  static const Color lightTransferSoft = Color(0x1F3B82F6);
  static const Color lightWarning = Color(0xFFF59E0B);
  static const Color lightWarningSoft = Color(0x26F59E0B);

  // Dark Mode
  static const Color darkBackground = Color(0xFF070B14);
  static const Color darkSurface = Color(0xFF0F1626);
  static const Color darkSurfaceVariant = Color(0xFF182235);
  static const Color darkTextPrimary = Color(0xFFEEF2F8);
  static const Color darkTextSecondary = Color(0xFF8A99B4);
  static const Color darkBorder = Color(0xFF1E293F);

  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkSecondary = Color(0xFF818CF8);
  static const Color darkPrimarySoft = Color(0x242DD4BF);

  static const Color darkIncome = Color(0xFF34D399);
  static const Color darkIncomeSoft = Color(0x2434D399);
  static const Color darkExpense = Color(0xFFFB7185);
  static const Color darkExpenseSoft = Color(0x24FB7185);
  static const Color darkTransfer = Color(0xFF60A5FA);
  static const Color darkTransferSoft = Color(0x2660A5FA);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkWarningSoft = Color(0x24FBBF24);
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.income,
    required this.incomeSoft,
    required this.expense,
    required this.expenseSoft,
    required this.transfer,
    required this.transferSoft,
    required this.warning,
    required this.warningSoft,
    required this.border,
    required this.surfaceVariant,
    required this.textSecondary,
  });

  final Color income;
  final Color incomeSoft;
  final Color expense;
  final Color expenseSoft;
  final Color transfer;
  final Color transferSoft;
  final Color warning;
  final Color warningSoft;
  final Color border;
  final Color surfaceVariant;
  final Color textSecondary;

  static const AppSemanticColors light = AppSemanticColors(
    income: AppColors.lightIncome,
    incomeSoft: AppColors.lightIncomeSoft,
    expense: AppColors.lightExpense,
    expenseSoft: AppColors.lightExpenseSoft,
    transfer: AppColors.lightTransfer,
    transferSoft: AppColors.lightTransferSoft,
    warning: AppColors.lightWarning,
    warningSoft: AppColors.lightWarningSoft,
    border: AppColors.lightBorder,
    surfaceVariant: AppColors.lightSurfaceVariant,
    textSecondary: AppColors.lightTextSecondary,
  );

  static const AppSemanticColors dark = AppSemanticColors(
    income: AppColors.darkIncome,
    incomeSoft: AppColors.darkIncomeSoft,
    expense: AppColors.darkExpense,
    expenseSoft: AppColors.darkExpenseSoft,
    transfer: AppColors.darkTransfer,
    transferSoft: AppColors.darkTransferSoft,
    warning: AppColors.darkWarning,
    warningSoft: AppColors.darkWarningSoft,
    border: AppColors.darkBorder,
    surfaceVariant: AppColors.darkSurfaceVariant,
    textSecondary: AppColors.darkTextSecondary,
  );

  @override
  AppSemanticColors copyWith({
    Color? income,
    Color? incomeSoft,
    Color? expense,
    Color? expenseSoft,
    Color? transfer,
    Color? transferSoft,
    Color? warning,
    Color? warningSoft,
    Color? border,
    Color? surfaceVariant,
    Color? textSecondary,
  }) {
    return AppSemanticColors(
      income: income ?? this.income,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      expense: expense ?? this.expense,
      expenseSoft: expenseSoft ?? this.expenseSoft,
      transfer: transfer ?? this.transfer,
      transferSoft: transferSoft ?? this.transferSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      border: border ?? this.border,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      textSecondary: textSecondary ?? this.textSecondary,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      income: Color.lerp(income, other.income, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSoft: Color.lerp(expenseSoft, other.expenseSoft, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      transferSoft: Color.lerp(transferSoft, other.transferSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      border: Color.lerp(border, other.border, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
    );
  }
}

extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
