import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/transaction_providers.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final txAsync = ref.watch(transactionByIdProvider(transactionId));
    final isPrivacy = ref.watch(privacyModeProvider);

    return txAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Detail Transaksi')),
        body: Center(child: Text('Terjadi kesalahan: $err')),
      ),
      data: (tx) {
        if (tx == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Transaksi')),
            body: const EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'Transaksi Tidak Ditemukan',
              description: 'Transaksi ini mungkin sudah dihapus.',
            ),
          );
        }

        final isTransfer = tx.type == TransactionType.transfer;
        final amountType = switch (tx.type) {
          TransactionType.income => AmountSemanticType.income,
          TransactionType.expense => AmountSemanticType.expense,
          TransactionType.transfer => AmountSemanticType.transfer,
        };
        final accent = switch (tx.type) {
          TransactionType.income => semantic.income,
          TransactionType.expense => semantic.expense,
          TransactionType.transfer => semantic.transfer,
        };
        final signedAmount = switch (tx.type) {
          TransactionType.income => tx.amount,
          TransactionType.expense => -tx.amount,
          TransactionType.transfer => tx.amount,
        };

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Transaksi'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                onPressed: () =>
                    context.push(RouteNames.transactionEdit(tx.id)),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        isTransfer
                            ? Icons.swap_horiz_rounded
                            : IconColorHelper.categoryIcon(tx.categoryIcon),
                        color: accent,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tx.type.label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(color: accent),
                    ),
                    const SizedBox(height: 6),
                    AmountText(
                      amount: signedAmount,
                      type: amountType,
                      showSign: !isTransfer,
                      masked: isPrivacy,
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tx.displayTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                child: Column(
                  children: [
                    _DetailRow(
                      label: isTransfer ? 'Dari → Ke' : 'Rekening',
                      value: isTransfer
                          ? '${tx.accountName} → ${tx.toAccountName ?? '-'}'
                          : tx.accountName,
                    ),
                    if (!isTransfer) ...[
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Kategori',
                        value: tx.categoryName ?? '-',
                      ),
                    ],
                    const Divider(height: 20),
                    _DetailRow(
                      label: 'Tanggal & Waktu',
                      value:
                          '${AppDateUtils.formatShortDate(tx.transactionDate)} • ${DateFormat('HH:mm').format(tx.transactionDate)}',
                    ),
                    if (tx.note != null && tx.note!.isNotEmpty) ...[
                      const Divider(height: 20),
                      _DetailRow(label: 'Catatan', value: tx.note!),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () =>
                          context.push(RouteNames.transactionEdit(tx.id)),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        foregroundColor: theme.colorScheme.onError,
                      ),
                      onPressed: () => _handleDelete(context, ref, tx),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    TransactionEntity tx,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus Transaksi Ini?',
      message:
          '${tx.displayTitle} (${CurrencyFormatter.formatIdr(tx.amount)}) akan dihapus dan saldo rekening terkait otomatis diperbarui.',
      confirmLabel: 'Ya, Hapus',
      isDestructive: true,
    );
    if (!confirmed) return;

    await ref.read(transactionRepositoryProvider).deleteTransaction(tx.id);
    if (context.mounted) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi dihapus dan saldo diperbarui.')),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: theme.textTheme.bodySmall),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
