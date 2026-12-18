import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../../transactions/domain/entities/transaction_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../../transactions/presentation/widgets/transaction_tile.dart';

final _recentTransactionsProvider = StreamProvider<List<TransactionEntity>>((ref) {
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(const TransactionFilter(limit: 5));
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPrivacy = ref.watch(privacyModeProvider);
    final liquidNetWorth = ref.watch(totalLiquidNetWorthProvider);
    final totalAccountBalance = ref.watch(totalActiveAccountBalanceProvider);
    final recentAsync = ref.watch(_recentTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: isPrivacy ? 'Tampilkan saldo' : 'Sembunyikan saldo',
            onPressed: () => ref.read(privacyModeProvider.notifier).toggle(),
            icon: Icon(
              isPrivacy ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Ganti tema',
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(theme.brightness),
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home_fab',
        onPressed: () => context.push(RouteNames.transactionNew),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.lightPrimary,
                  AppColors.lightSecondary,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Kekayaan Bersih',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 8),
                AmountText(
                  amount: liquidNetWorth,
                  masked: isPrivacy,
                  colorOverride: Colors.white,
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'Total Saldo Rekening: ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    AmountText(
                      amount: totalAccountBalance,
                      masked: isPrivacy,
                      colorOverride: Colors.white,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      context.push('${RouteNames.transactionNew}?type=income'),
                  icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                  label: const Text('Income'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      context.push('${RouteNames.transactionNew}?type=expense'),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                  label: const Text('Expense'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      context.push('${RouteNames.transactionNew}?type=transfer'),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Transfer'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Transaksi Terbaru', style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: () => context.go(RouteNames.activity),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          recentAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => AppCard(child: Text('Error: $err')),
            data: (txs) {
              if (txs.isEmpty) {
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Belum Ada Transaksi', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        'Tambahkan rekening di tab Accounts lalu catat transaksi pertama Anda.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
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
              );
            },
          ),
        ],
      ),
    );
  }
}
