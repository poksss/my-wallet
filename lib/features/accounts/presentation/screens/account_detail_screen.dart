import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';
import '../../domain/entities/account_entity.dart';
import '../providers/account_providers.dart';

class AccountDetailScreen extends ConsumerWidget {
  const AccountDetailScreen({
    super.key,
    required this.accountId,
  });

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final accountAsync = ref.watch(accountByIdProvider(accountId));
    final txAsync = ref.watch(accountTransactionsProvider(accountId));
    final isPrivacy = ref.watch(privacyModeProvider);

    return accountAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Detail Rekening')),
        body: Center(child: Text('Terjadi kesalahan: $err')),
      ),
      data: (account) {
        if (account == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Rekening')),
            body: const EmptyStateView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Rekening Tidak Ditemukan',
              description: 'Rekening mungkin telah dihapus.',
            ),
          );
        }

        final txs = txAsync.value ?? const <TransactionEntity>[];
        var totalIn = 0;
        var totalOut = 0;
        for (final t in txs) {
          if (t.type == TransactionType.income && t.accountId == account.id) {
            totalIn += t.amount;
          } else if (t.type == TransactionType.expense && t.accountId == account.id) {
            totalOut += t.amount;
          } else if (t.type == TransactionType.transfer) {
            if (t.toAccountId == account.id) totalIn += t.amount;
            if (t.accountId == account.id) totalOut += t.amount;
          }
        }

        final accent = IconColorHelper.parseHex(account.effectiveColorHex);

        return Scaffold(
          appBar: AppBar(
            title: Text(account.name),
            actions: [
              IconButton(
                tooltip: 'Edit Rekening',
                onPressed: () =>
                    context.push(RouteNames.accountEdit(account.id)),
                icon: const Icon(Icons.edit_outlined),
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'toggle') {
                    await _handleToggleActive(context, ref, account);
                  } else if (action == 'delete') {
                    await _handleDelete(context, ref, account);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      account.isActive ? 'Nonaktifkan (Arsip)' : 'Aktifkan Kembali',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus Rekening'),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Bank Card Hero
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, accent.withValues(alpha: 0.72)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${account.type.label} • ${account.isActive ? 'Aktif' : 'Arsip'}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Icon(
                          IconColorHelper.accountIcon(account.type),
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Saldo Saat Ini',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AmountText(
                      amount: account.currentBalance,
                      masked: isPrivacy,
                      colorOverride: Colors.white,
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Saldo Awal: ${CurrencyFormatter.formatIdr(account.openingBalance, masked: isPrivacy)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // In / Out Stats
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Masuk', style: theme.textTheme.bodySmall),
                          const SizedBox(height: 4),
                          AmountText(
                            amount: totalIn,
                            type: AmountSemanticType.income,
                            showSign: true,
                            masked: isPrivacy,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Keluar', style: theme.textTheme.bodySmall),
                          const SizedBox(height: 4),
                          AmountText(
                            amount: -totalOut,
                            type: AmountSemanticType.expense,
                            showSign: true,
                            masked: isPrivacy,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (account.isActive) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.push(
                          '${RouteNames.transactionNew}?type=transfer&accountId=${account.id}',
                        ),
                        icon: const Icon(Icons.swap_horiz_rounded),
                        label: const Text('Transfer'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => context.push(
                          '${RouteNames.transactionNew}?type=expense&accountId=${account.id}',
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Catat'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('RIWAYAT TRANSAKSI', style: theme.textTheme.labelSmall),
                  Text(
                    '${txs.length} transaksi',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (txs.isEmpty)
                const AppCard(
                  child: EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum Ada Transaksi',
                    description:
                        'Semua pemasukan, pengeluaran, dan transfer untuk rekening ini akan muncul di sini.',
                  ),
                )
              else
                for (final tx in txs) ...[
                  TransactionTile(
                    transaction: tx,
                    masked: isPrivacy,
                    onTap: () =>
                        context.push(RouteNames.transactionDetail(tx.id)),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleToggleActive(
    BuildContext context,
    WidgetRef ref,
    AccountEntity account,
  ) async {
    if (account.isActive && account.currentBalance != 0) {
      final confirmed = await showConfirmDialog(
        context: context,
        title: 'Nonaktifkan Rekening Bersaldo?',
        message:
            'Rekening "${account.name}" masih memiliki saldo ${CurrencyFormatter.formatIdr(account.currentBalance)}. '
            'Disarankan memindahkan saldo via Transfer terlebih dahulu. Tetap arsipkan?',
        confirmLabel: 'Tetap Arsipkan',
      );
      if (!confirmed) return;
    }

    await ref
        .read(accountRepositoryProvider)
        .setAccountActive(account.id, !account.isActive);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            account.isActive
                ? 'Rekening diarsipkan.'
                : 'Rekening diaktifkan kembali.',
          ),
        ),
      );
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    AccountEntity account,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus Rekening?',
      message:
          'Rekening "${account.name}" akan dihapus permanen jika belum memiliki transaksi.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(accountRepositoryProvider).deleteAccountIfUnused(account.id);
      if (context.mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekening berhasil dihapus.')),
        );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }
}
