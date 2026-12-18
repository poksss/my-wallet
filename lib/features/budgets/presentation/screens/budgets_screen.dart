import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../transactions/domain/entities/category_entity.dart';
import '../../../transactions/presentation/providers/transaction_providers.dart';
import '../../domain/entities/budget_progress_entity.dart';
import '../providers/budget_providers.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  late DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );

  void _stepMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final budgetsAsync = ref.watch(
      budgetsForMonthProvider(
        (year: _selectedMonth.year, month: _selectedMonth.month),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            tooltip: 'Salin dari Bulan Lalu',
            onPressed: _copyFromPreviousMonth,
            icon: const Icon(Icons.copy_all_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBudgetDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Anggaran'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Month stepper
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _stepMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  AppDateUtils.formatMonthYear(
                    _selectedMonth.year,
                    _selectedMonth.month,
                  ),
                  style: theme.textTheme.titleMedium,
                ),
                IconButton(
                  onPressed: () => _stepMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          budgetsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => AppCard(child: Text('Gagal memuat anggaran: $err')),
            data: (items) {
              if (items.isEmpty) {
                return EmptyStateView(
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'Belum Ada Anggaran',
                  description:
                      'Tetapkan batas pengeluaran bulanan atau per kategori agar pengeluaran tetap terkendali.',
                  actionLabel: 'Buat Anggaran',
                  onAction: () => _openBudgetDialog(),
                );
              }

              final overall = items.where((b) => b.isOverall).firstOrNull;
              final categoryBudgets = items.where((b) => !b.isOverall).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (overall != null) ...[
                    _BudgetCard(
                      item: overall,
                      masked: isPrivacy,
                      isHero: true,
                      onTap: () => _openBudgetDialog(existing: overall),
                      onDelete: () => _deleteBudget(overall),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (categoryBudgets.isNotEmpty) ...[
                    Text(
                      'ANGGARAN PER KATEGORI (${categoryBudgets.length})',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final b in categoryBudgets) ...[
                      _BudgetCard(
                        item: b,
                        masked: isPrivacy,
                        onTap: () => _openBudgetDialog(existing: b),
                        onDelete: () => _deleteBudget(b),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _copyFromPreviousMonth() async {
    final copied = await ref
        .read(budgetRepositoryProvider)
        .copyFromPreviousMonth(_selectedMonth.year, _selectedMonth.month);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copied > 0
              ? 'Berhasil menyalin $copied anggaran dari bulan lalu.'
              : 'Tidak ada anggaran baru untuk disalin dari bulan lalu.',
        ),
      ),
    );
  }

  Future<void> _deleteBudget(BudgetProgressEntity item) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus Anggaran?',
      message:
          'Anggaran "${item.isOverall ? 'Monthly Overall Budget' : item.categoryName}" akan dihapus.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed) return;
    await ref.read(budgetRepositoryProvider).deleteBudget(item.id);
  }

  Future<void> _openBudgetDialog({BudgetProgressEntity? existing}) async {
    final categories = await ref
        .read(categoryRepositoryProvider)
        .watchCategories(type: CategoryType.expense, includeInactive: false)
        .first;
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _BudgetFormSheet(
        existing: existing,
        categories: categories,
        year: _selectedMonth.year,
        month: _selectedMonth.month,
      ),
    );
  }
}

class _BudgetFormSheet extends ConsumerStatefulWidget {
  const _BudgetFormSheet({
    required this.categories,
    required this.year,
    required this.month,
    this.existing,
  });

  final BudgetProgressEntity? existing;
  final List<CategoryEntity> categories;
  final int year;
  final int month;

  @override
  ConsumerState<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<_BudgetFormSheet> {
  late final TextEditingController _amountController;
  String? _selectedCategoryId;
  late bool _isOverall;
  bool _isSaving = false;
  String? _errorText;

  static const _quickPresets = [
    (label: 'Rp500rb', amount: 500000),
    (label: 'Rp1jt', amount: 1000000),
    (label: 'Rp2jt', amount: 2000000),
    (label: 'Rp5jt', amount: 5000000),
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : CurrencyFormatter.formatNumberOnly(existing.limitAmount),
    );
    _isOverall = existing == null ? false : existing.isOverall;
    _selectedCategoryId = existing?.categoryId;
    if (!_isOverall &&
        _selectedCategoryId == null &&
        widget.categories.isNotEmpty) {
      _selectedCategoryId = widget.categories.first.id;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final limit = CurrencyFormatter.parseIdr(_amountController.text);
    if (limit <= 0) {
      setState(() => _errorText = 'Batas pengeluaran harus lebih dari Rp0.');
      return;
    }
    if (!_isOverall && _selectedCategoryId == null) {
      setState(() => _errorText = 'Pilih kategori pengeluaran terlebih dahulu.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await ref.read(budgetRepositoryProvider).upsertBudget(
            categoryId: _isOverall ? null : _selectedCategoryId,
            year: widget.year,
            month: widget.month,
            limitAmount: limit,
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
          _errorText = 'Gagal menyimpan anggaran: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existing != null;
    final periodLabel = AppDateUtils.formatMonthYear(widget.year, widget.month);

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
                  color: semantic.warningSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.pie_chart_outline_rounded,
                  color: semantic.warning,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Anggaran' : 'Buat Anggaran',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Periode $periodLabel',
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

          // Type selector (only for create)
          if (!isEdit) ...[
            Text(
              'JENIS ANGGARAN',
              style: theme.textTheme.labelSmall?.copyWith(
                color: semantic.textSecondary,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.category_outlined, size: 18),
                    label: Text('Per Kategori'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text('Total Bulanan'),
                  ),
                ],
                selected: {_isOverall},
                onSelectionChanged: (s) => setState(() {
                  _isOverall = s.first;
                  _errorText = null;
                }),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Category selector
          if (!_isOverall) ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedCategoryId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kategori Pengeluaran',
                prefixIcon: Icon(Icons.label_outline_rounded),
              ),
              items: [
                for (final c in widget.categories)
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
              onChanged: isEdit
                  ? null
                  : (v) => setState(() {
                        _selectedCategoryId = v;
                        _errorText = null;
                      }),
            ),
            const SizedBox(height: 16),
          ],

          // Amount input
          AmountInputField(
            controller: _amountController,
            labelText: 'Batas Pengeluaran (IDR)',
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
          const SizedBox(height: 10),

          // Quick nominal presets
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in _quickPresets)
                ActionChip(
                  label: Text(preset.label),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _amountController.text =
                        CurrencyFormatter.formatNumberOnly(preset.amount);
                    if (_errorText != null) setState(() => _errorText = null);
                  },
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
                      : Text(isEdit ? 'Simpan Perubahan' : 'Simpan Anggaran'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.item,
    required this.masked,
    required this.onTap,
    required this.onDelete,
    this.isHero = false,
  });

  final BudgetProgressEntity item;
  final bool masked;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isHero;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    final (statusColor, statusBg, statusLabel) = switch (item.status) {
      BudgetStatus.onTrack => (semantic.income, semantic.incomeSoft, 'Aman'),
      BudgetStatus.warning =>
        (semantic.warning, semantic.warningSoft, 'Mendekati Batas'),
      BudgetStatus.exceeded => (
          semantic.expense,
          semantic.expenseSoft,
          'Melebihi ${CurrencyFormatter.formatCompactIdr(item.overBudgetAmount, masked: masked)}',
        ),
    };

    return AppCard(
      onTap: onTap,
      borderColor: item.status == BudgetStatus.exceeded ? semantic.expense : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!item.isOverall) ...[
                Icon(
                  IconColorHelper.categoryIcon(item.categoryIcon),
                  size: 18,
                  color: IconColorHelper.parseHex(item.categoryColorHex),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.isOverall
                      ? 'Monthly Overall Budget'
                      : (item.categoryName ?? 'Kategori'),
                  style: isHero
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.titleSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: semantic.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: isHero ? 10 : 8,
              value: (item.usagePercent / 100).clamp(0.0, 1.0),
              color: statusColor,
              backgroundColor: semantic.surfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AmountText(
                    amount: item.spentAmount,
                    masked: masked,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(' / ', style: theme.textTheme.bodySmall),
                  AmountText(
                    amount: item.limitAmount,
                    masked: masked,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Text(
                FinancialMath.formatPercent(item.usagePercent),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: statusColor,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
