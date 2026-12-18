import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../domain/entities/net_worth_entities.dart';
import '../providers/net_worth_providers.dart';

class AssetsLiabilitiesScreen extends ConsumerWidget {
  const AssetsLiabilitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final summaryAsync = ref.watch(netWorthSummaryProvider);
    final assetsAsync = ref.watch(allAssetsProvider);
    final liabilitiesAsync = ref.watch(allLiabilitiesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Assets & Liabilities'),
          actions: [
            IconButton(
              tooltip: 'Rekam Snapshot Net Worth Hari Ini',
              onPressed: () async {
                await ref.read(netWorthRepositoryProvider).captureSnapshot();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Snapshot Net Worth hari ini tersimpan.'),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.camera_alt_outlined),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Assets'),
              Tab(text: 'Liabilities'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: summaryAsync.when(
                loading: () => const AppCard(
                  child: SizedBox(
                    height: 90,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (err, _) => AppCard(child: Text('Error: $err')),
                data: (s) => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [AppColors.lightPrimary, AppColors.lightSecondary],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Net Worth = Total Assets − Total Liabilities',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 6),
                      AmountText(
                        amount: s.netWorth,
                        masked: isPrivacy,
                        colorOverride: Colors.white,
                        style: theme.textTheme.displaySmall,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Assets: ${CurrencyFormatter.formatCompactIdr(s.totalAssets, masked: isPrivacy)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Liabilities: ${CurrencyFormatter.formatCompactIdr(s.totalLiabilities, masked: isPrivacy)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Assets Tab
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      // Read-only Liquid Assets card (Anti double-counting!)
                      AppCard(
                        onTap: () => context.go(RouteNames.accounts),
                        backgroundColor: theme.colorScheme.primaryContainer,
                        borderColor: Colors.transparent,
                        child: Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Liquid Assets (Otomatis dari Accounts)',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  Text(
                                    'Dikelola di tab Accounts agar tidak terjadi double counting.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            AmountText(
                              amount: summaryAsync.value?.liquidAssets ?? 0,
                              masked: isPrivacy,
                              colorOverride: theme.colorScheme.primary,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('OTHER ASSETS (NON-LIKUID)',
                              style: theme.textTheme.labelSmall),
                          TextButton.icon(
                            onPressed: () => _openAddAssetDialog(context, ref),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah Aset'),
                          ),
                        ],
                      ),
                      assetsAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Text('Error: $e'),
                        data: (assets) {
                          if (assets.isEmpty) {
                            return EmptyStateView(
                              icon: Icons.diamond_outlined,
                              title: 'Belum Ada Aset Non-Likuid',
                              description:
                                  'Catat emas, saham, reksa dana, kripto, kendaraan, atau properti Anda.',
                              actionLabel: 'Tambah Aset',
                              onAction: () => _openAddAssetDialog(context, ref),
                            );
                          }
                          return Column(
                            children: [
                              for (final a in assets) ...[
                                AppCard(
                                  onTap: () => context
                                      .push(RouteNames.assetDetail(a.id)),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(a.name,
                                                style:
                                                    theme.textTheme.titleSmall),
                                            Text(
                                              a.category.label,
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          AmountText(
                                            amount: a.currentValue,
                                            masked: isPrivacy,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (a.returnPercent != null)
                                            Text(
                                              '${a.unrealizedGainLoss >= 0 ? '+' : ''}${FinancialMath.formatPercent(a.returnPercent)}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color:
                                                    a.unrealizedGainLoss >= 0
                                                        ? semantic.income
                                                        : semantic.expense,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),

                  // Liabilities Tab
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('OUTSTANDING LIABILITIES',
                              style: theme.textTheme.labelSmall),
                          TextButton.icon(
                            onPressed: () =>
                                _openAddLiabilityDialog(context, ref),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah Utang'),
                          ),
                        ],
                      ),
                      liabilitiesAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Text('Error: $e'),
                        data: (liabilities) {
                          if (liabilities.isEmpty) {
                            return EmptyStateView(
                              icon: Icons.credit_card_off_outlined,
                              title: 'Tidak Ada Kewajiban',
                              description:
                                  'Catat pinjaman, cicilan, atau tagihan kartu kredit untuk menghitung Net Worth akurat.',
                              actionLabel: 'Tambah Kewajiban',
                              onAction: () =>
                                  _openAddLiabilityDialog(context, ref),
                            );
                          }
                          return Column(
                            children: [
                              for (final l in liabilities) ...[
                                AppCard(
                                  onTap: () => context
                                      .push(RouteNames.liabilityDetail(l.id)),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(l.name,
                                                    style: theme
                                                        .textTheme.titleSmall),
                                                Text(
                                                  l.type.label,
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          AmountText(
                                            amount: l.remainingAmount,
                                            type: AmountSemanticType.expense,
                                            masked: isPrivacy,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        child: LinearProgressIndicator(
                                          minHeight: 7,
                                          value: (l.paidPercent / 100)
                                              .clamp(0.0, 1.0),
                                          color: semantic.income,
                                          backgroundColor:
                                              semantic.surfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        l.remainingAmount == 0
                                            ? 'Lunas 100%'
                                            : 'Terbayar ${FinancialMath.formatPercent(l.paidPercent, decimals: 0)} dari ${CurrencyFormatter.formatCompactIdr(l.initialAmount, masked: isPrivacy)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddAssetDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final purchaseCtrl = TextEditingController();
    final currentCtrl = TextEditingController();
    var category = AssetCategory.gold;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Aset Non-Likuid'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Aset',
                    hintText: 'Mis. Emas Antam 10g',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AssetCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    for (final c in AssetCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) => setState(() => category = v!),
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: purchaseCtrl,
                  labelText: 'Nilai Beli / Modal (IDR)',
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: currentCtrl,
                  labelText: 'Nilai Valuasi Saat Ini (IDR)',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () async {
                final purchase = CurrencyFormatter.parseIdr(purchaseCtrl.text);
                final current = currentCtrl.text.trim().isEmpty
                    ? purchase
                    : CurrencyFormatter.parseIdr(currentCtrl.text);
                try {
                  await ref.read(netWorthRepositoryProvider).createAsset(
                        name: nameCtrl.text,
                        category: category,
                        purchaseValue: purchase,
                        currentValue: current,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } on AppException catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameCtrl.dispose();
      purchaseCtrl.dispose();
      currentCtrl.dispose();
    });
  }

  Future<void> _openAddLiabilityDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final initialCtrl = TextEditingController();
    final remainingCtrl = TextEditingController();
    var type = LiabilityType.installment;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Kewajiban / Utang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kewajiban',
                    hintText: 'Mis. Cicilan Laptop 0%',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<LiabilityType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Jenis'),
                  items: [
                    for (final t in LiabilityType.values)
                      DropdownMenuItem(value: t, child: Text(t.label)),
                  ],
                  onChanged: (v) => setState(() => type = v!),
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: initialCtrl,
                  labelText: 'Pokok Utang Awal (IDR)',
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: remainingCtrl,
                  labelText: 'Sisa Utang Saat Ini (Opsional)',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () async {
                final initial = CurrencyFormatter.parseIdr(initialCtrl.text);
                final rem = remainingCtrl.text.trim().isEmpty
                    ? initial
                    : CurrencyFormatter.parseIdr(remainingCtrl.text);
                try {
                  await ref.read(netWorthRepositoryProvider).createLiability(
                        name: nameCtrl.text,
                        type: type,
                        initialAmount: initial,
                        remainingAmount: rem,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } on AppException catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameCtrl.dispose();
      initialCtrl.dispose();
      remainingCtrl.dispose();
    });
  }
}
