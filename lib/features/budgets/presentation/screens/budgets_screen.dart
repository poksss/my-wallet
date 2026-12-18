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

    final amountController = TextEditingController(
      text: existing == null
          ? ''
          : CurrencyFormatter.formatNumberOnly(existing.limitAmount),
    );
    String? selectedCategoryId = existing?.categoryId;
    var isOverall = existing == null ? false : existing.isOverall;

    if (!isOverall && selectedCategoryId == null && categories.isNotEmpty) {
      selectedCategoryId = categories.first.id;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(existing == null ? 'Buat Anggaran' : 'Edit Anggaran'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (existing == null) ...[
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Kategori')),
                        ButtonSegment(value: true, label: Text('Total Bulan')),
                      ],
                      selected: {isOverall},
                      onSelectionChanged: (s) =>
                          setDialogState(() => isOverall = s.first),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!isOverall) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategoryId,
                      decoration:
                          const InputDecoration(labelText: 'Kategori Expense'),
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: existing == null
                          ? (v) => setDialogState(() => selectedCategoryId = v)
                          : null,
                    ),
                    const SizedBox(height: 14),
                  ],
                  AmountInputField(
                    controller: amountController,
                    labelText: 'Batas Pengeluaran (IDR)',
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
                  final limit = CurrencyFormatter.parseIdr(amountController.text);
                  try {
                    await ref.read(budgetRepositoryProvider).upsertBudget(
                          categoryId: isOverall ? null : selectedCategoryId,
                          year: _selectedMonth.year,
                          month: _selectedMonth.month,
                          limitAmount: limit,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } on AppException catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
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
    amountController.dispose();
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
