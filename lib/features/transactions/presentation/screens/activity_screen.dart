import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../domain/entities/transaction_entity.dart';
import '../providers/transaction_providers.dart';
import '../widgets/transaction_tile.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (mounted) {
        ref.read(transactionFilterProvider.notifier).setSearchQuery(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final filter = ref.watch(transactionFilterProvider);
    final txAsync = ref.watch(filteredTransactionsProvider);
    final isPrivacy = ref.watch(privacyModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          IconButton(
            tooltip: 'Transaksi Berulang',
            onPressed: () => context.push(RouteNames.recurring),
            icon: const Icon(Icons.repeat_rounded),
          ),
          IconButton(
            tooltip: 'Filter Lengkap',
            onPressed: () => _openFilterSheet(context),
            icon: Badge(
              isLabelVisible: filter.accountId != null ||
                  filter.categoryId != null ||
                  filter.startDateMs != null,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'activity_fab',
        onPressed: () => context.push(RouteNames.transactionNew),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari catatan, kategori, rekening...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(transactionFilterProvider.notifier)
                                  .setSearchQuery('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Semua'),
                        selected: filter.type == null,
                        onSelected: (_) => ref
                            .read(transactionFilterProvider.notifier)
                            .setType(null),
                      ),
                      const SizedBox(width: 8),
                      for (final t in TransactionType.values) ...[
                        FilterChip(
                          label: Text(t.label),
                          selected: filter.type == t,
                          onSelected: (_) => ref
                              .read(transactionFilterProvider.notifier)
                              .setType(filter.type == t ? null : t),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (filter.hasActiveFilters)
                        ActionChip(
                          avatar: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Reset'),
                          onPressed: () {
                            _searchController.clear();
                            ref
                                .read(transactionFilterProvider.notifier)
                                .reset();
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: txAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) =>
                  Center(child: Text('Gagal memuat transaksi: $err')),
              data: (transactions) {
                if (transactions.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.receipt_long_rounded,
                    title: filter.hasActiveFilters
                        ? 'Tidak Ada Hasil'
                        : 'Belum Ada Transaksi',
                    description: filter.hasActiveFilters
                        ? 'Coba ubah kata kunci pencarian atau reset filter aktif.'
                        : 'Catat pemasukan, pengeluaran, atau transfer pertama Anda.',
                    actionLabel: filter.hasActiveFilters
                        ? 'Reset Filter'
                        : 'Catat Transaksi',
                    onAction: filter.hasActiveFilters
                        ? () {
                            _searchController.clear();
                            ref
                                .read(transactionFilterProvider.notifier)
                                .reset();
                          }
                        : () => context.push(RouteNames.transactionNew),
                  );
                }

                // Group transactions by local ISO date
                final grouped = <String, List<TransactionEntity>>{};
                var totalIncome = 0;
                var totalExpense = 0;
                for (final tx in transactions) {
                  final key = AppDateUtils.toIsoDate(tx.transactionDate);
                  grouped.putIfAbsent(key, () => []).add(tx);
                  if (tx.type == TransactionType.income) {
                    totalIncome += tx.amount;
                  } else if (tx.type == TransactionType.expense) {
                    totalExpense += tx.amount;
                  }
                }
                final dateKeys = grouped.keys.toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    // Summary strip
                    Row(
                      children: [
                        Expanded(
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            borderRadius: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Masuk', style: theme.textTheme.labelSmall),
                                const SizedBox(height: 2),
                                AmountText(
                                  amount: totalIncome,
                                  type: AmountSemanticType.income,
                                  compact: true,
                                  masked: isPrivacy,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            borderRadius: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Keluar', style: theme.textTheme.labelSmall),
                                const SizedBox(height: 2),
                                AmountText(
                                  amount: totalExpense,
                                  type: AmountSemanticType.expense,
                                  compact: true,
                                  masked: isPrivacy,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            borderRadius: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Net', style: theme.textTheme.labelSmall),
                                const SizedBox(height: 2),
                                AmountText(
                                  amount: totalIncome - totalExpense,
                                  compact: true,
                                  masked: isPrivacy,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    for (final dateKey in dateKeys) ...[
                      Builder(
                        builder: (context) {
                          final dayTxs = grouped[dateKey]!;
                          final dayNet = dayTxs.fold<int>(0, (sum, tx) {
                            if (tx.type == TransactionType.income) {
                              return sum + tx.amount;
                            }
                            if (tx.type == TransactionType.expense) {
                              return sum - tx.amount;
                            }
                            return sum;
                          });
                          final dateLabel = AppDateUtils.formatShortDate(
                            AppDateUtils.parseIsoDate(dateKey),
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dateLabel.toUpperCase(),
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    if (dayNet != 0)
                                      AmountText(
                                        amount: dayNet,
                                        type: dayNet > 0
                                            ? AmountSemanticType.income
                                            : AmountSemanticType.expense,
                                        showSign: true,
                                        masked: isPrivacy,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: dayNet > 0
                                              ? semantic.income
                                              : semantic.expense,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              for (final tx in dayTxs) ...[
                                TransactionTile(
                                  transaction: tx,
                                  masked: isPrivacy,
                                  onTap: () => context.push(
                                    RouteNames.transactionDetail(tx.id),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              const SizedBox(height: 6),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterSheet(BuildContext context) async {
    final current = ref.read(transactionFilterProvider);
    final accounts = ref.read(allAccountsProvider).value ?? const [];
    final categories = ref.read(allCategoriesProvider).value ?? const [];

    String? selectedAccountId = current.accountId;
    String? selectedCategoryId = current.categoryId;
    DateTimeRange? selectedRange =
        (current.startDateMs != null && current.endDateMs != null)
            ? DateTimeRange(
                start: DateTime.fromMillisecondsSinceEpoch(
                  current.startDateMs!,
                  isUtc: true,
                ).toLocal(),
                end: DateTime.fromMillisecondsSinceEpoch(
                  current.endDateMs! - 1,
                  isUtc: true,
                ).toLocal(),
              )
            : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Filter Transaksi', style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            selectedAccountId = null;
                            selectedCategoryId = null;
                            selectedRange = null;
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.date_range_rounded),
                    title: const Text('Rentang Tanggal'),
                    subtitle: Text(
                      selectedRange == null
                          ? 'Semua tanggal'
                          : '${AppDateUtils.formatShortDate(selectedRange!.start)} – ${AppDateUtils.formatShortDate(selectedRange!.end)}',
                    ),
                    trailing: selectedRange != null
                        ? IconButton(
                            onPressed: () =>
                                setSheetState(() => selectedRange = null),
                            icon: const Icon(Icons.close_rounded),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final picked = await showDateRangePicker(
                        context: ctx,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDateRange: selectedRange,
                      );
                      if (picked != null) {
                        setSheetState(() => selectedRange = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: selectedAccountId,
                    decoration: const InputDecoration(labelText: 'Rekening'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua Rekening'),
                      ),
                      for (final a in accounts)
                        DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ],
                    onChanged: (v) =>
                        setSheetState(() => selectedAccountId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: selectedCategoryId,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua Kategori'),
                      ),
                      for (final c in categories)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) =>
                        setSheetState(() => selectedCategoryId = v),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      final startMs = selectedRange == null
                          ? null
                          : AppDateUtils.dayRangeUtcMs(selectedRange!.start)
                              .startMs;
                      final endMs = selectedRange == null
                          ? null
                          : AppDateUtils.dayRangeUtcMs(selectedRange!.end).endMs;
                      ref.read(transactionFilterProvider.notifier).setFilter(
                            current.copyWith(
                              accountId: selectedAccountId,
                              clearAccount: selectedAccountId == null,
                              categoryId: selectedCategoryId,
                              clearCategory: selectedCategoryId == null,
                              startDateMs: startMs,
                              endDateMs: endMs,
                              clearDateRange: selectedRange == null,
                            ),
                          );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Terapkan Filter'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
