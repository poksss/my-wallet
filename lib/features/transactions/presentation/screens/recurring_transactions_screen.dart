import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../data/repositories/recurring_repository.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/recurring_transaction_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/transaction_providers.dart';

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepository(ref.watch(appDatabaseProvider));
});

final recurringListProvider =
    StreamProvider<List<RecurringTransactionEntity>>((ref) {
  return ref.watch(recurringRepositoryProvider).watchRecurring();
});

class RecurringTransactionsScreen extends ConsumerWidget {
  const RecurringTransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final listAsync = ref.watch(recurringListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi Berulang'),
        actions: [
          IconButton(
            tooltip: 'Jalankan Jadwal Jatuh Tempo Sekarang',
            onPressed: () async {
              final count = await ref
                  .read(recurringRepositoryProvider)
                  .processDueRecurring();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? '$count transaksi berulang berhasil dicatat.'
                          : 'Tidak ada jadwal yang jatuh tempo hari ini.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Jadwal Baru'),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          if (items.isEmpty) {
            return EmptyStateView(
              icon: Icons.repeat_rounded,
              title: 'Belum Ada Transaksi Berulang',
              description:
                  'Jadwalkan gaji bulanan, tagihan internet, atau langganan rutin agar otomatis tercatat saat jatuh tempo.',
              actionLabel: 'Buat Jadwal',
              onAction: () => _openCreateDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: theme.textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            '${item.frequency.label} • ${item.accountName} • Berikutnya: ${item.nextRunDate}',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          AmountText(
                            amount: item.type == TransactionType.expense
                                ? -item.amount
                                : item.amount,
                            type: item.type == TransactionType.income
                                ? AmountSemanticType.income
                                : AmountSemanticType.expense,
                            showSign: true,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: item.isActive,
                      onChanged: (v) => ref
                          .read(recurringRepositoryProvider)
                          .toggleActive(item.id, v),
                    ),
                    IconButton(
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context: context,
                          title: 'Hapus Jadwal?',
                          message:
                              'Jadwal "${item.title}" akan dihapus (transaksi yang sudah tercatat tetap utuh).',
                          confirmLabel: 'Hapus',
                          isDestructive: true,
                        );
                        if (!ok) return;
                        await ref
                            .read(recurringRepositoryProvider)
                            .deleteRecurring(item.id);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openCreateDialog(BuildContext context, WidgetRef ref) async {
    final accounts = await ref.read(activeAccountsProvider.future);
    final expCats = await ref
        .read(categoryRepositoryProvider)
        .watchCategories(type: CategoryType.expense)
        .first;
    final incCats = await ref
        .read(categoryRepositoryProvider)
        .watchCategories(type: CategoryType.income)
        .first;
    if (!context.mounted) return;

    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Buat minimal 1 rekening terlebih dahulu.')),
      );
      return;
    }

    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    var type = TransactionType.expense;
    var frequency = RecurringFrequency.monthly;
    var accountId = accounts.first.id;
    var categoryId = expCats.first.id;
    var startDate = DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final cats = type == TransactionType.income ? incCats : expCats;
          if (!cats.any((c) => c.id == categoryId)) {
            categoryId = cats.first.id;
          }
          return AlertDialog(
            title: const Text('Jadwal Transaksi Berulang'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Judul Jadwal',
                      hintText: 'Mis. Tagihan Internet',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                          value: TransactionType.expense, label: Text('Expense')),
                      ButtonSegment(
                          value: TransactionType.income, label: Text('Income')),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) => setState(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                  AmountInputField(controller: amtCtrl, labelText: 'Nominal'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: const InputDecoration(labelText: 'Rekening'),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ],
                    onChanged: (v) => setState(() => accountId = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: categoryId,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      for (final c in cats)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() => categoryId = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<RecurringFrequency>(
                    initialValue: frequency,
                    decoration: const InputDecoration(labelText: 'Frekuensi'),
                    items: [
                      for (final f in RecurringFrequency.values)
                        DropdownMenuItem(value: f, child: Text(f.label)),
                    ],
                    onChanged: (v) => setState(() => frequency = v!),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_rounded),
                    title: const Text('Tanggal Mulai'),
                    subtitle: Text(AppDateUtils.toIsoDate(startDate)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: startDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => startDate = picked);
                    },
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
                    await ref.read(recurringRepositoryProvider).createRecurring(
                          title: titleCtrl.text,
                          type: type,
                          amount: CurrencyFormatter.parseIdr(amtCtrl.text),
                          accountId: accountId,
                          categoryId: categoryId,
                          frequency: frequency,
                          startDate: AppDateUtils.toIsoDate(startDate),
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
          );
        },
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      titleCtrl.dispose();
      amtCtrl.dispose();
    });
  }
}
