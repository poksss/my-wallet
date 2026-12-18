import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/app_card.dart';

final _categoryCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.categories).watch().map((rows) => rows.length);
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isPrivacy = ref.watch(privacyModeProvider);
    final categoryCount = ref.watch(_categoryCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: isPrivacy ? 'Tampilkan saldo' : 'Sembunyikan saldo',
            onPressed: () => ref.read(privacyModeProvider.notifier).toggle(),
            icon: Icon(
              isPrivacy ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Ganti tema',
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(theme.brightness),
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.lightPrimary,
                  AppColors.lightSecondary,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Kekayaan Bersih',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 8),
                AmountText(
                  amount: 0,
                  masked: isPrivacy,
                  colorOverride: Colors.white,
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Phase 1 Foundation aktif • Database SQLCipher lokal siap',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status Fondasi Aplikasi', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                categoryCount.when(
                  data: (count) => Text(
                    '13 tabel Drift + view v_account_balances aktif • $count kategori default tersimpan lokal.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  loading: () => const Text('Memuat database lokal...'),
                  error: (err, _) => Text('Gagal memuat database: $err'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
