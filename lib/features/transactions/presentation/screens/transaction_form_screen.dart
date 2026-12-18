import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../accounts/domain/entities/account_entity.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/transaction_providers.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.initialType,
    this.initialAccountId,
  });

  final String? transactionId;
  final TransactionType? initialType;
  final String? initialAccountId;

  bool get isEdit => transactionId != null;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amountController = TextEditingController();
  final _adminFeeController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  DateTime _transactionDate = DateTime.now();
  bool _isLoading = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType ?? TransactionType.expense;
    _accountId = widget.initialAccountId;
    if (widget.isEdit) {
      _loadExisting();
    } else {
      _initialized = true;
    }
  }

  Future<void> _loadExisting() async {
    final tx = await ref
        .read(transactionRepositoryProvider)
        .getTransactionById(widget.transactionId!);
    if (!mounted || tx == null) return;
    setState(() {
      _type = tx.type;
      _amountController.text = CurrencyFormatter.formatNumberOnly(tx.amount);
      _accountId = tx.accountId;
      _toAccountId = tx.toAccountId;
      _categoryId = tx.categoryId;
      _transactionDate = tx.transactionDate;
      _noteController.text = tx.note ?? '';
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _adminFeeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_transactionDate),
    );
    if (!mounted) return;

    setState(() {
      _transactionDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _transactionDate.hour,
        pickedTime?.minute ?? _transactionDate.minute,
      );
    });
  }

  Future<void> _save(List<AccountEntity> accounts) async {
    final amount = CurrencyFormatter.parseIdr(_amountController.text);
    final adminFee = _type == TransactionType.transfer && !widget.isEdit
        ? CurrencyFormatter.parseIdr(_adminFeeController.text)
        : 0;

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal transaksi harus lebih dari Rp0.')),
      );
      return;
    }

    // Soft warning when Expense or Transfer will make account balance negative (docs/05-business-logic.md).
    if (_accountId != null &&
        (_type == TransactionType.expense ||
            _type == TransactionType.transfer)) {
      final sourceAcc = accounts.where((a) => a.id == _accountId).firstOrNull;
      if (sourceAcc != null) {
        final totalOut = amount + adminFee;
        if (sourceAcc.currentBalance < totalOut && !widget.isEdit) {
          final projected = sourceAcc.currentBalance - totalOut;
          final proceed = await showConfirmDialog(
            context: context,
            title: 'Saldo Rekening Tidak Mencukupi',
            message:
                'Saldo "${sourceAcc.name}" saat ini ${CurrencyFormatter.formatIdr(sourceAcc.currentBalance)}. '
                'Setelah transaksi ini, saldo akan menjadi ${CurrencyFormatter.formatIdr(projected)}. Tetap simpan?',
            confirmLabel: 'Tetap Simpan',
          );
          if (!proceed || !mounted) return;
        }
      }
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(saveTransactionUseCaseProvider).execute(
            existingId: widget.transactionId,
            type: _type,
            amount: amount,
            accountId: _accountId ?? '',
            toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
            categoryId: _type == TransactionType.transfer ? null : _categoryId,
            transactionDate: _transactionDate,
            note: _noteController.text,
            adminFee: adminFee,
          );
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isEdit
                  ? 'Transaksi berhasil diperbarui.'
                  : '${_type.label} ${CurrencyFormatter.formatIdr(amount)} tersimpan.',
            ),
          ),
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final accountsAsync = ref.watch(activeAccountsProvider);
    final catType = _type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final categoriesAsync = ref.watch(activeCategoriesByTypeProvider(catType));

    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? 'Edit Transaksi' : 'Catat Transaksi'),
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat rekening: $err')),
        data: (accounts) {
          if (accounts.isEmpty) {
            return EmptyStateView(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Belum Ada Rekening Aktif',
              description:
                  'Buat minimal satu rekening terlebih dahulu sebelum mencatat transaksi.',
              actionLabel: 'Tambah Rekening',
              onAction: () => context.push(RouteNames.accountNew),
            );
          }

          // Auto-select default account if not set
          if (_accountId == null ||
              !accounts.any((a) => a.id == _accountId)) {
            _accountId = accounts.first.id;
          }

          // Auto-select valid destination account for transfer
          final destAccounts =
              accounts.where((a) => a.id != _accountId).toList();
          if (_type == TransactionType.transfer) {
            if (_toAccountId == null ||
                _toAccountId == _accountId ||
                !destAccounts.any((a) => a.id == _toAccountId)) {
              _toAccountId =
                  destAccounts.isNotEmpty ? destAccounts.first.id : null;
            }
          }

          final categories = categoriesAsync.value ?? const <CategoryEntity>[];
          if (_type != TransactionType.transfer && categories.isNotEmpty) {
            if (_categoryId == null ||
                !categories.any((c) => c.id == _categoryId)) {
              _categoryId = categories.first.id;
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Type Segmented Switch
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: TransactionType.transfer,
                    label: Text('Transfer'),
                    icon: Icon(Icons.swap_horiz_rounded, size: 16),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) {
                  setState(() {
                    _type = set.first;
                    _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: 16),

              AmountInputField(
                controller: _amountController,
                labelText: 'Nominal ${_type.label} (IDR)',
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _accountId,
                decoration: InputDecoration(
                  labelText: switch (_type) {
                    TransactionType.income => 'Rekening Tujuan',
                    TransactionType.expense => 'Rekening Sumber',
                    TransactionType.transfer => 'Rekening Asal',
                  },
                ),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(
                      value: a.id,
                      child: Text(
                        '${a.name} (${CurrencyFormatter.formatIdr(a.currentBalance)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _accountId = v),
              ),
              const SizedBox(height: 16),

              if (_type == TransactionType.transfer) ...[
                if (destAccounts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.warningSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Minimal diperlukan 2 rekening aktif untuk melakukan Transfer.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.warning,
                      ),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _toAccountId,
                    decoration: const InputDecoration(
                      labelText: 'Rekening Tujuan',
                    ),
                    items: [
                      for (final a in destAccounts)
                        DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.name} (${CurrencyFormatter.formatIdr(a.currentBalance)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _toAccountId = v),
                  ),
                if (!widget.isEdit) ...[
                  const SizedBox(height: 16),
                  AmountInputField(
                    controller: _adminFeeController,
                    labelText: 'Biaya Admin Transfer (Opsional)',
                    hintText: '0',
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.transferSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Transfer tidak dihitung sebagai Income atau Expense. Biaya admin (jika diisi) otomatis dicatat sebagai pengeluaran terpisah.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.transfer,
                    ),
                  ),
                ),
              ] else ...[
                Text('Kategori', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in categories)
                      ChoiceChip(
                        avatar: Icon(
                          IconColorHelper.categoryIcon(c.icon),
                          size: 16,
                          color: IconColorHelper.parseHex(c.colorHex),
                        ),
                        label: Text(c.name),
                        selected: _categoryId == c.id,
                        onSelected: (_) => setState(() => _categoryId = c.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),

              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: semantic.border),
                ),
                tileColor: theme.colorScheme.surface,
                leading: const Icon(Icons.calendar_today_rounded),
                title: const Text('Tanggal & Waktu'),
                subtitle: Text(
                  '${AppDateUtils.formatShortDate(_transactionDate)} • ${DateFormat('HH:mm').format(_transactionDate)}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _pickDateTime,
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _noteController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Mis. Kopi & makan siang bersama tim',
                ),
              ),
              const SizedBox(height: 24),

              FilledButton(
                onPressed: _isLoading ||
                        (_type == TransactionType.transfer &&
                            destAccounts.isEmpty)
                    ? null
                    : () => _save(accounts),
                child: Text(
                  _isLoading
                      ? 'Menyimpan...'
                      : (widget.isEdit
                          ? 'Simpan Perubahan'
                          : 'Simpan ${_type.label}'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
