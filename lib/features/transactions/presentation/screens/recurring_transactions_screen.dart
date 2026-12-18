import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../accounts/domain/entities/account_entity.dart';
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
        const SnackBar(
          content: Text('Buat minimal 1 rekening terlebih dahulu.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _RecurringFormSheet(
        accounts: accounts,
        expenseCategories: expCats,
        incomeCategories: incCats,
      ),
    );
  }
}

class _RecurringFormSheet extends ConsumerStatefulWidget {
  const _RecurringFormSheet({
    required this.accounts,
    required this.expenseCategories,
    required this.incomeCategories,
  });

  final List<AccountEntity> accounts;
  final List<CategoryEntity> expenseCategories;
  final List<CategoryEntity> incomeCategories;

  @override
  ConsumerState<_RecurringFormSheet> createState() =>
      _RecurringFormSheetState();
}

class _RecurringFormSheetState extends ConsumerState<_RecurringFormSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  late String _accountId;
  late String _categoryId;
  DateTime _startDate = DateTime.now();
  bool _isSaving = false;
  String? _errorText;

  List<CategoryEntity> get _currentCategories => _type == TransactionType.income
      ? widget.incomeCategories
      : widget.expenseCategories;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.first.id;
    _categoryId = widget.expenseCategories.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType next) {
    setState(() {
      _type = next;
      final cats = _currentCategories;
      if (cats.isNotEmpty && !cats.any((c) => c.id == _categoryId)) {
        _categoryId = cats.first.id;
      }
      _errorText = null;
    });
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final amount = CurrencyFormatter.parseIdr(_amountController.text);

    if (title.isEmpty) {
      setState(() => _errorText = 'Judul jadwal wajib diisi.');
      return;
    }
    if (amount <= 0) {
      setState(() => _errorText = 'Nominal harus lebih dari Rp0.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await ref.read(recurringRepositoryProvider).createRecurring(
            title: title,
            type: _type,
            amount: amount,
            accountId: _accountId,
            categoryId: _categoryId,
            frequency: _frequency,
            startDate: AppDateUtils.toIsoDate(_startDate),
          );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Gagal menyimpan jadwal: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final cats = _currentCategories;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: semantic.transferSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.repeat_rounded,
                  color: semantic.transfer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jadwal Transaksi Berulang',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Otomatis dicatat saat tanggal jatuh tempo',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Type selector full-width
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<TransactionType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  label: Text('Pengeluaran'),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  label: Text('Pemasukan'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => _onTypeChanged(s.first),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            decoration: const InputDecoration(
              labelText: 'Judul Jadwal',
              hintText: 'Mis. Tagihan Internet, Gaji Bulanan',
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 14),

          // Amount
          AmountInputField(
            controller: _amountController,
            labelText: 'Nominal (IDR)',
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
          const SizedBox(height: 14),

          // Account selector
          DropdownButtonFormField<String>(
            initialValue: _accountId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Rekening',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
            items: [
              for (final a in widget.accounts)
                DropdownMenuItem(
                  value: a.id,
                  child: Row(
                    children: [
                      Icon(
                        IconColorHelper.accountIcon(a.type),
                        size: 18,
                        color: IconColorHelper.parseHex(a.effectiveColorHex),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _accountId = v);
            },
          ),
          const SizedBox(height: 14),

          // Category selector
          DropdownButtonFormField<String>(
            key: ValueKey('rec_cat_${_type.name}'),
            initialValue: _categoryId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategori',
              prefixIcon: Icon(Icons.label_outline_rounded),
            ),
            items: [
              for (final c in cats)
                DropdownMenuItem(
                  value: c.id,
                  child: Row(
                    children: [
                      Icon(
                        IconColorHelper.categoryIcon(c.icon),
                        size: 18,
                        color: IconColorHelper.parseHex(c.colorHex),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _categoryId = v);
            },
          ),
          const SizedBox(height: 14),

          // Frequency + Start Date side-by-side
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DropdownButtonFormField<RecurringFrequency>(
                  initialValue: _frequency,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Frekuensi',
                  ),
                  items: [
                    for (final f in RecurringFrequency.values)
                      DropdownMenuItem(value: f, child: Text(f.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _frequency = v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickStartDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Mulai',
                      suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                    ),
                    child: Text(
                      AppDateUtils.formatShortDate(_startDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: semantic.expenseSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: semantic.expense,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorText!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.expense,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Text('Simpan Jadwal'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
