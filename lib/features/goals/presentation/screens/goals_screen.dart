import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/widgets/amount_input_field.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../accounts/presentation/providers/account_providers.dart';
import '../../domain/entities/goal_entities.dart';
import '../providers/goal_providers.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final goalsAsync = ref.watch(allGoalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Financial Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateGoalDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Target Baru'),
      ),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyStateView(
              icon: Icons.flag_outlined,
              title: 'Belum Ada Target Keuangan',
              description:
                  'Buat target tabungan seperti Dana Darurat, DP Rumah, atau Liburan. Target bersifat pelacakan virtual sehingga tidak dihitung ganda ke Total Assets.',
              actionLabel: 'Buat Target',
              onAction: () => _openCreateGoalDialog(context, ref),
            );
          }

          final active =
              goals.where((g) => g.status == GoalStatus.active).toList();
          final completed =
              goals.where((g) => g.status == GoalStatus.completed).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              AppCard(
                padding: const EdgeInsets.all(12),
                backgroundColor: theme.colorScheme.primaryContainer,
                borderColor: Colors.transparent,
                child: Text(
                  'Target tabungan bersifat pelacakan virtual — dana tetap berada di rekening/aset Anda sehingga tidak terjadi double counting pada Net Worth.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (active.isNotEmpty) ...[
                Text('TARGET AKTIF (${active.length})',
                    style: theme.textTheme.labelSmall),
                const SizedBox(height: 10),
                for (final g in active) ...[
                  _GoalCard(
                    goal: g,
                    masked: isPrivacy,
                    onTap: () => context.push(RouteNames.goalDetail(g.id)),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              if (completed.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'RIWAYAT PENCAPAIAN (${completed.length})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: semantic.income,
                  ),
                ),
                const SizedBox(height: 10),
                for (final g in completed) ...[
                  _GoalCard(
                    goal: g,
                    masked: isPrivacy,
                    onTap: () => context.push(RouteNames.goalDetail(g.id)),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _openCreateGoalDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final accounts = await ref.read(activeAccountsProvider.future);
    if (!context.mounted) return;

    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    DateTime? targetDate;
    String? linkedAccountId;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Buat Target Keuangan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Target',
                    hintText: 'Mis. Dana Darurat',
                  ),
                ),
                const SizedBox(height: 12),
                AmountInputField(
                  controller: targetCtrl,
                  labelText: 'Nominal Target (IDR)',
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_rounded),
                  title: const Text('Target Tanggal (Opsional)'),
                  subtitle: Text(
                    targetDate == null
                        ? 'Belum ditentukan'
                        : AppDateUtils.toIsoDate(targetDate!),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate:
                          DateTime.now().add(const Duration(days: 180)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => targetDate = picked);
                  },
                ),
                if (accounts.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: linkedAccountId,
                    decoration: const InputDecoration(
                      labelText: 'Rekening Terkait (Opsional)',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tanpa rekening terkait'),
                      ),
                      for (final a in accounts)
                        DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ],
                    onChanged: (v) => setState(() => linkedAccountId = v),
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
                  await ref.read(goalRepositoryProvider).createGoal(
                        name: nameCtrl.text,
                        targetAmount: CurrencyFormatter.parseIdr(targetCtrl.text),
                        targetDate: targetDate == null
                            ? null
                            : AppDateUtils.toIsoDate(targetDate!),
                        linkedAccountId: linkedAccountId,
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
      targetCtrl.dispose();
    });
  }
}

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isPrivacy = ref.watch(privacyModeProvider);
    final goalAsync = ref.watch(goalByIdProvider(goalId));
    final contribsAsync = ref.watch(goalContributionsProvider(goalId));

    return goalAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (goal) {
        if (goal == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Target')),
            body: const Center(child: Text('Target tidak ditemukan.')),
          );
        }

        final monthlyNeeded = goal.requiredMonthlySaving();

        return Scaffold(
          appBar: AppBar(
            title: Text(goal.name),
            actions: [
              if (goal.status == GoalStatus.active)
                IconButton(
                  tooltip: 'Tandai Selesai',
                  onPressed: () =>
                      ref.read(goalRepositoryProvider).markCompleted(goal.id),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                ),
              IconButton(
                onPressed: () async {
                  final ok = await showConfirmDialog(
                    context: context,
                    title: 'Hapus Target?',
                    message: 'Target "${goal.name}" akan dihapus.',
                    confirmLabel: 'Hapus',
                    isDestructive: true,
                  );
                  if (!ok) return;
                  await ref.read(goalRepositoryProvider).deleteGoal(goal.id);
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(goal.status.label.toUpperCase(),
                            style: theme.textTheme.labelSmall),
                        Text(
                          FinancialMath.formatPercent(goal.progressPercent),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AmountText(
                      amount: goal.collectedAmount,
                      masked: isPrivacy,
                      style: theme.textTheme.displaySmall,
                    ),
                    Text(
                      'dari Target ${CurrencyFormatter.formatIdr(goal.targetAmount, masked: isPrivacy)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: (goal.progressPercent / 100).clamp(0.0, 1.0),
                        color: goal.status == GoalStatus.completed
                            ? semantic.income
                            : theme.colorScheme.primary,
                        backgroundColor: semantic.surfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (goal.targetDate != null)
                      Text(
                        monthlyNeeded == null
                            ? 'Target tanggal: ${goal.targetDate} (Melewati tenggat)'
                            : 'Target: ${goal.targetDate} • Estimasi ${CurrencyFormatter.formatIdr(monthlyNeeded, masked: isPrivacy)}/bulan',
                        style: theme.textTheme.bodySmall,
                      ),
                    if (goal.linkedAccountName != null)
                      Text(
                        'Rekening terkait: ${goal.linkedAccountName}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _openContribDialog(context, ref, goal),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah Kontribusi'),
              ),
              const SizedBox(height: 20),
              Text('RIWAYAT KONTRIBUSI', style: theme.textTheme.labelSmall),
              const SizedBox(height: 8),
              contribsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
                data: (list) {
                  if (list.isEmpty) {
                    return const AppCard(
                      child: Text('Belum ada kontribusi tercatat.'),
                    );
                  }
                  return Column(
                    children: [
                      for (final c in list) ...[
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
                                  Text(c.contributionDate,
                                      style: theme.textTheme.titleSmall),
                                  if (c.note != null)
                                    Text(c.note!,
                                        style: theme.textTheme.bodySmall),
                                ],
                              ),
                              AmountText(
                                amount: c.amount,
                                type: c.amount >= 0
                                    ? AmountSemanticType.income
                                    : AmountSemanticType.expense,
                                showSign: true,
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

  Future<void> _openContribDialog(
    BuildContext context,
    WidgetRef ref,
    FinancialGoalEntity goal,
  ) async {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Kontribusi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AmountInputField(
              controller: amtCtrl,
              labelText: 'Nominal Kontribusi (IDR)',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                hintText: 'Mis. Alokasi gaji bulan ini',
              ),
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
                await ref.read(goalRepositoryProvider).addContribution(
                      goalId: goal.id,
                      amount: CurrencyFormatter.parseIdr(amtCtrl.text),
                      contributionDate: DateTime.now(),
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
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      amtCtrl.dispose();
      noteCtrl.dispose();
    });
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.masked,
    required this.onTap,
  });

  final FinancialGoalEntity goal;
  final bool masked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final isDone = goal.status == GoalStatus.completed;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(goal.name, style: theme.textTheme.titleMedium),
              ),
              Text(
                FinancialMath.formatPercent(goal.progressPercent, decimals: 0),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isDone ? semantic.income : theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: (goal.progressPercent / 100).clamp(0.0, 1.0),
              color: isDone ? semantic.income : theme.colorScheme.primary,
              backgroundColor: semantic.surfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${CurrencyFormatter.formatCompactIdr(goal.collectedAmount, masked: masked)} / ${CurrencyFormatter.formatCompactIdr(goal.targetAmount, masked: masked)}',
                style: theme.textTheme.bodySmall,
              ),
              if (goal.targetDate != null)
                Text('Target ${goal.targetDate}',
                    style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
