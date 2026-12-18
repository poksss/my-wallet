import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../security/presentation/providers/security_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final themeMode = ref.watch(themeModeProvider);
    final isPrivacy = ref.watch(privacyModeProvider);
    final security = ref.watch(securityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Section 1: Tampilan
          const _SectionLabel(label: 'TAMPILAN'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.brightness_6_outlined,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mode Tampilan',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  switch (themeMode) {
                                    ThemeMode.system => 'Mengikuti Sistem',
                                    ThemeMode.light => 'Light Mode',
                                    ThemeMode.dark => 'Dark Mode',
                                  },
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded, size: 16),
                              label: Text('Auto'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined, size: 16),
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined, size: 16),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (set) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(set.first),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.visibility_off_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Privacy Mode'),
                  subtitle: const Text('Sembunyikan nominal dengan Rp ••••••'),
                  value: isPrivacy,
                  onChanged: (v) =>
                      ref.read(privacyModeProvider.notifier).setEnabled(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Section 2: Manajemen Data
          const _SectionLabel(label: 'MANAJEMEN DATA'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.category_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Kelola Kategori'),
                  subtitle: const Text('Tambah, edit, atau arsipkan kategori'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RouteNames.categories),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.repeat_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Transaksi Berulang'),
                  subtitle: const Text('Atur gaji, tagihan, atau langganan rutin'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RouteNames.recurring),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.backup_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Backup & Restore'),
                  subtitle: const Text(
                    'Cadangkan terenkripsi (.mwbackup) atau pulihkan data',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RouteNames.backupRestore),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Section 3: Keamanan & Aplikasi
          const _SectionLabel(label: 'KEAMANAN & APLIKASI'),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.lock_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Keamanan & Kunci Aplikasi'),
                  subtitle: Text(
                    security.pinEnabled
                        ? 'PIN Lock aktif${security.biometricEnabled ? ' • Biometrik aktif' : ''}'
                        : 'Atur PIN 6 digit, Biometrik, Auto-Lock & FLAG_SECURE',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(RouteNames.securitySettings),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.shield_outlined,
                    color: semantic.income,
                  ),
                  title: const Text('Enkripsi Database'),
                  subtitle: const Text('SQLCipher AES-256 • Offline-first'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.incomeSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Aktif',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: semantic.income,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: semantic.textSecondary,
                  ),
                  title: const Text('Versi Aplikasi'),
                  subtitle: const Text(
                    'Schema DB v${AppConstants.databaseSchemaVersion}',
                  ),
                  trailing: Text(
                    AppConstants.appVersion,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: semantic.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: semantic.textSecondary,
          letterSpacing: 0.7,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
