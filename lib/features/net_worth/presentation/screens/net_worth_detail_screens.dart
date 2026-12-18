import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../domain/entities/net_worth_entities.dart';
import '../providers/net_worth_providers.dart';

class AssetDetailScreen extends ConsumerWidget {
  const AssetDetailScreen({super.key, required this.assetId});

  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final assetAsync = ref.watch(assetByIdProvider(assetId));
    final valsAsync = ref.watch(assetValuationsProvider(assetId));

    return assetAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (asset) {
        if (asset == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Aset')),
            body: const Center(child: Text('Aset tidak ditemukan.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(asset.name),
            actions: [
              IconButton(
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context: context,
                    title: 'Hapus Aset?',
                    message: 'Aset "${asset.name}" dan seluruh riwayat valuasinya akan dihapus.',
                    confirmLabel: 'Hapus',
                    isDestructive: true,
                  );
                  if (!ok) return;
                  await ref.read(netWorthRepositoryProvider).deleteAsset(asset.id);
                  if (context.mounted) context.pop();
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(asset.category.label.toUpperCase(),
                        style: theme.textTheme.labelSmall),
                    const SizedBox(height: 6),
                    AmountText(
                      amount: asset.currentValue,
                      masked: isPrivacy,
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Modal: ${CurrencyFormatter.formatIdr(asset.purchaseValue, masked: isPrivacy)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (asset.returnPercent != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Unrealized Gain/Loss: ${CurrencyFormatter.formatSignedIdr(asset.unrealizedGainLoss, masked: isPrivacy)} (${FinancialMath.formatPercent(asset.returnPercent)})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: asset.unrealizedGainLoss >= 0
                              ? semantic.income
                              : semantic.expense,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _openValuationDialog(context, ref, asset),
                icon: const Icon(Icons.trending_up_rounded),
                label: const Text('Perbarui Valuasi Aset'),
              ),
              const SizedBox(height: 20),
              Text('RIWAYAT VALUASI (ASSET HISTORY)',
                  style: theme.textTheme.labelSmall),
              const SizedBox(height: 8),
              valsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (vals) => Column(
                  children: [
                    for (final v in vals) ...[
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v.valuationDate,
                                    style: theme.textTheme.titleSmall),
                                if (v.note != null)
                                  Text(v.note!,
                                      style: theme.textTheme.bodySmall),
                              ],
                            ),
                            AmountText(
                              amount: v.valuationAmount,
                              masked: isPrivacy,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openValuationDialog(
    BuildContext context,
    WidgetRef ref,
    AssetEntity asset,
  ) async {
    final valCtrl = TextEditingController(
      text: CurrencyFormatter.formatNumberOnly(asset.currentValue),
    );
    final noteCtrl = TextEditingController();
    var date = DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Perbarui Valuasi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AmountInputField(
                controller: valCtrl,
                labelText: 'Nilai Valuasi Baru (IDR)',
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_rounded),
                title: const Text('Tanggal Valuasi'),
                subtitle: Text(AppDateUtils.toIsoDate(date)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => date = picked);
                },
              ),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () async {
                try {
                  await ref.read(netWorthRepositoryProvider).addAssetValuation(
                        assetId: asset.id,
                        valuationAmount: CurrencyFormatter.parseIdr(valCtrl.text),
                        valuationDate: AppDateUtils.toIsoDate(date),
                        note: noteCtrl.text,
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
      valCtrl.dispose();
      noteCtrl.dispose();
    });
  }
}

class LiabilityDetailScreen extends ConsumerWidget {
  const LiabilityDetailScreen({super.key, required this.liabilityId});

  final String liabilityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final liabAsync = ref.watch(liabilityByIdProvider(liabilityId));
    final paymentsAsync = ref.watch(liabilityPaymentsProvider(liabilityId));

    return liabAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (liab) {
        if (liab == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Kewajiban')),
            body: const Center(child: Text('Data kewajiban tidak ditemukan.')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(liab.name),
            actions: [
              IconButton(
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context: context,
                    title: 'Hapus Kewajiban?',
                    message: 'Kewajiban "${liab.name}" akan dihapus.',
                    confirmLabel: 'Hapus',
                    isDestructive: true,
                  );
                  if (!ok) return;
                  await ref
                      .read(netWorthRepositoryProvider)
                      .deleteLiability(liab.id);
                  if (context.mounted) context.pop();
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${liab.type.label.toUpperCase()} • SISA UTANG',
                        style: theme.textTheme.labelSmall),
                    const SizedBox(height: 6),
                    AmountText(
                      amount: liab.remainingAmount,
                      type: AmountSemanticType.expense,
                      masked: isPrivacy,
                      style: theme.textTheme.displaySmall,
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: (liab.paidPercent / 100).clamp(0.0, 1.0),
                        color: semantic.income,
                        backgroundColor: semantic.surfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Terbayar ${CurrencyFormatter.formatIdr(liab.paidAmount, masked: isPrivacy)} dari ${CurrencyFormatter.formatIdr(liab.initialAmount, masked: isPrivacy)} (${FinancialMath.formatPercent(liab.paidPercent, decimals: 0)})',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (liab.remainingAmount > 0) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _openPaymentDialog(context, ref, liab),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Catat Pembayaran Sebagian / Lunas'),
                ),
              ],
              const SizedBox(height: 20),
              Text('RIWAYAT PEMBAYARAN', style: theme.textTheme.labelSmall),
              const SizedBox(height: 8),
              paymentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (payments) {
                  if (payments.isEmpty) {
                    return const AppCard(
                      child: Text('Belum ada catatan pembayaran.'),
                    );
                  }
                  return Column(
                    children: [
                      for (final p in payments) ...[
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.paymentDate,
                                      style: theme.textTheme.titleSmall),
                                  Text(
                                    p.interestAmount > 0
                                        ? 'Pokok ${CurrencyFormatter.formatCompactIdr(p.principalAmount)} + Bunga ${CurrencyFormatter.formatCompactIdr(p.interestAmount)}'
                                        : 'Pokok utang',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              AmountText(
                                amount: p.totalPaid,
                                masked: isPrivacy,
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
        );
      },
    );
  }

  Future<void> _openPaymentDialog(
    BuildContext context,
    WidgetRef ref,
    LiabilityEntity liab,
  ) async {
    final accounts = await ref.read(activeAccountsProvider.future);
    if (!context.mounted) return;

    final principalCtrl = TextEditingController();
    final interestCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var deductFromAccount = accounts.isNotEmpty;
    String? selectedAccountId = accounts.isNotEmpty ? accounts.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Catat Pembayaran Utang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AmountInputField(
                  controller: principalCtrl,
                  labelText: 'Nominal Pokok (Maks. ${CurrencyFormatter.formatCompactIdr(liab.remainingAmount)})',
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: interestCtrl,
                  labelText: 'Bunga / Biaya (Opsional)',
                ),
                if (accounts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Potong dari Rekening'),
                    value: deductFromAccount,
                    onChanged: (v) => setState(() => deductFromAccount = v),
                  ),
                  if (deductFromAccount)
                    DropdownButtonFormField<String>(
                      initialValue: selectedAccountId,
                      decoration: const InputDecoration(labelText: 'Rekening'),
                      items: [
                        for (final a in accounts)
                          DropdownMenuItem(value: a.id, child: Text(a.name)),
                      ],
                      onChanged: (v) => setState(() => selectedAccountId = v),
                    ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan'),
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
                try {
                  await ref
                      .read(netWorthRepositoryProvider)
                      .recordLiabilityPayment(
                        liabilityId: liab.id,
                        principalAmount:
                            CurrencyFormatter.parseIdr(principalCtrl.text),
                        interestAmount:
                            CurrencyFormatter.parseIdr(interestCtrl.text),
                        payFromAccountId:
                            deductFromAccount ? selectedAccountId : null,
                        paymentDate: DateTime.now(),
                        note: noteCtrl.text,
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
      principalCtrl.dispose();
      interestCtrl.dispose();
      noteCtrl.dispose();
    });
  }
}
