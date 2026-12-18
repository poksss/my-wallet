import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';

enum AmountSemanticType { neutral, income, expense, transfer }

class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.type = AmountSemanticType.neutral,
    this.showSign = false,
    this.compact = false,
    this.masked = false,
    this.style,
    this.colorOverride,
  });

  final int amount;
  final AmountSemanticType type;
  final bool showSign;
  final bool compact;
  final bool masked;
  final TextStyle? style;
  final Color? colorOverride;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final resolvedColor = colorOverride ??
        switch (type) {
          AmountSemanticType.income => semantic.income,
          AmountSemanticType.expense => semantic.expense,
          AmountSemanticType.transfer => semantic.transfer,
          AmountSemanticType.neutral => theme.colorScheme.onSurface,
        };

    final formatted = compact
        ? CurrencyFormatter.formatCompactIdr(amount, masked: masked)
        : showSign
            ? CurrencyFormatter.formatSignedIdr(amount, masked: masked)
            : CurrencyFormatter.formatIdr(amount, masked: masked);

    return Text(
      formatted,
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        color: resolvedColor,
        fontFeatures: AppTypography.tabularFigures,
      ),
    );
  }
}
