import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/transaction_entity.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.masked = false,
    this.onTap,
  });

  final TransactionEntity transaction;
  final bool masked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final isTransfer = transaction.type == TransactionType.transfer;
    final isIncome = transaction.type == TransactionType.income;

    final accentColor = isTransfer
        ? semantic.transfer
        : IconColorHelper.parseHex(
            transaction.categoryColorHex,
            fallback: isIncome ? semantic.income : semantic.expense,
          );

    final iconData = isTransfer
        ? Icons.swap_horiz_rounded
        : IconColorHelper.categoryIcon(transaction.categoryIcon);

    final subtitle = isTransfer
        ? '${transaction.accountName} → ${transaction.toAccountName ?? 'Rekening'}'
        : '${transaction.categoryName ?? transaction.type.label} • ${transaction.accountName}';

    final amountType = switch (transaction.type) {
      TransactionType.income => AmountSemanticType.income,
      TransactionType.expense => AmountSemanticType.expense,
      TransactionType.transfer => AmountSemanticType.transfer,
    };

    final signedAmount = switch (transaction.type) {
      TransactionType.income => transaction.amount,
      TransactionType.expense => -transaction.amount,
      TransactionType.transfer => transaction.amount,
    };

    final timeStr = DateFormat('HH:mm').format(transaction.transactionDate);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 16,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(iconData, color: accentColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AmountText(
                amount: signedAmount,
                type: amountType,
                showSign: !isTransfer,
                masked: masked,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(timeStr, style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}
