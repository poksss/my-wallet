import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/account_entity.dart';
import '../providers/account_providers.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final accountsAsync = ref.watch(allAccountsProvider);
    final totalBalance = ref.watch(totalActiveAccountBalanceProvider);
    final isPrivacy = ref.watch(privacyModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            tooltip: 'Tambah Rekening',
            onPressed: () => context.push(RouteNames.accountNew),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat rekening: $err')),
        data: (accounts) {
          if (accounts.isEmpty) {
            return EmptyStateView(
              icon: Icons.account_balance_wallet_rounded,
              title: 'Belum Ada Rekening',
              description:
                  'Tambahkan rekening pertama Anda (Bank, E-Wallet, Cash, atau Tabungan) untuk mulai mencatat transaksi.',
              actionLabel: 'Tambah Rekening',
              onAction: () => context.push(RouteNames.accountNew),
            );
          }

          final active = accounts.where((a) => a.isActive).toList();
          final archived = accounts.where((a) => !a.isActive).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Total Account Balance Hero
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.lightPrimary, AppColors.lightSecondary],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Saldo Rekening Aktif',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 6),
                    AmountText(
                      amount: totalBalance,
                      masked: isPrivacy,
                      colorOverride: Colors.white,
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${active.length} rekening aktif • Sumber utama Liquid Assets',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Quick Actions
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: active.length >= 2
                          ? () => context.push(
                                '${RouteNames.transactionNew}?type=transfer',
                              )
                          : null,
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: const Text('Transfer'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => context.push(RouteNames.accountNew),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Rekening Baru'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Assets & Liabilities Shortcut
              AppCard(
                onTap: () => context.push(RouteNames.netWorth),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                borderRadius: 16,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: semantic.transferSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_outlined,
                        color: semantic.transfer,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assets & Liabilities',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'Kelola aset non-likuid, utang & Net Worth',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: semantic.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'REKENING AKTIF (${active.length})',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 10),
              for (final acc in active) ...[
                _AccountListTile(
                  account: acc,
                  masked: isPrivacy,
                  onTap: () => context.push(RouteNames.accountDetail(acc.id)),
                ),
                const SizedBox(height: 10),
              ],

              if (archived.isNotEmpty) ...[
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Rekening Diarsipkan (${archived.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
                  children: [
                    for (final acc in archived) ...[
                      Opacity(
                        opacity: 0.72,
                        child: _AccountListTile(
                          account: acc,
                          masked: isPrivacy,
                          onTap: () =>
                              context.push(RouteNames.accountDetail(acc.id)),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AccountListTile extends StatelessWidget {
  const _AccountListTile({
    required this.account,
    required this.masked,
    required this.onTap,
  });

  final AccountEntity account;
  final bool masked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final color = IconColorHelper.parseHex(account.effectiveColorHex);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderRadius: 18,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              IconColorHelper.accountIcon(account.type),
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${account.type.label}${account.includeInNetWorth ? '' : ' • Di luar Net Worth'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AmountText(
            amount: account.currentBalance,
            masked: masked,
            colorOverride: account.currentBalance < 0 ? semantic.expense : null,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: semantic.textSecondary, size: 20),
        ],
      ),
    );
  }
}
