import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../security/presentation/providers/security_providers.dart';
import '../../data/services/backup_service.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});

final lastBackupAtProvider = FutureProvider<DateTime?>((ref) {
  return ref.watch(backupServiceProvider).getLastBackupAt();
});

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _isBusy = false;

  Future<void> _startExport({required bool encrypted}) async {
    String? passphrase;
    if (encrypted) {
      passphrase = await _openPassphraseSheet(
        title: 'Enkripsi File Backup',
        subtitle:
            'File akan dienkripsi dengan AES-256-GCM. Simpan passphrase dengan aman karena tidak bisa dipulihkan.',
        requireConfirmation: true,
        confirmLabel: 'Lanjutkan Export',
      );
      if (passphrase == null) return;
    } else {
      final ok = await _confirmPlaintextWarning();
      if (!ok) return;
    }

    if (!mounted) return;
    setState(() => _isBusy = true);
    try {
      ref.read(securityProvider.notifier).suppressNextAutoLock();
      final uri = await ref.read(backupServiceProvider).exportBackupViaSaf(
            encrypted: encrypted,
            passphrase: passphrase,
          );
      if (!mounted) return;
      if (uri != null) {
        ref.invalidate(lastBackupAtProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              encrypted
                  ? 'Backup terenkripsi (.mwbackup) berhasil disimpan.'
                  : 'Backup JSON berhasil disimpan.',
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat backup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _startRestore() async {
    setState(() => _isBusy = true);
    try {
      ref.read(securityProvider.notifier).suppressNextAutoLock();
      final file = await FilePicker.pickFile(
        dialogTitle: 'Pilih File Backup (.mwbackup / .json)',
      );
      if (file == null) return;

      final fileBytes = await file.readAsBytes();
      final rawJson = utf8.decode(fileBytes);

      final service = ref.read(backupServiceProvider);
      final info = service.inspectEnvelope(rawJson);

      String? passphrase;
      if (info.encrypted) {
        if (!mounted) return;
        setState(() => _isBusy = false);
        passphrase = await _openPassphraseSheet(
          title: 'Masukkan Passphrase Backup',
          subtitle:
              'File ini terenkripsi dengan AES-256-GCM. Masukkan passphrase yang digunakan saat membuat backup.',
          requireConfirmation: false,
          confirmLabel: 'Buka & Validasi',
        );
        if (passphrase == null) return;
        if (!mounted) return;
        setState(() => _isBusy = true);
      }

      final preview = await service.prepareRestorePreview(
        rawJson,
        passphrase: passphrase,
      );
      if (!mounted) return;
      setState(() => _isBusy = false);

      final confirmed = await _openRestorePreviewSheet(preview);
      if (confirmed != true || !mounted) return;

      setState(() => _isBusy = true);
      await service.executeAtomicRestore(preview);
      ref.invalidate(lastBackupAtProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data berhasil dipulihkan sepenuhnya dari backup!'),
          ),
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<bool> _confirmPlaintextWarning() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export JSON Tanpa Enkripsi?'),
        content: const Text(
          'File backup JSON tidak terenkripsi dapat dibaca oleh aplikasi lain jika disimpan di folder publik atau cloud. Gunakan format terenkripsi (.mwbackup) untuk keamanan maksimal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Tetap Export JSON'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<String?> _openPassphraseSheet({
    required String title,
    required String subtitle,
    required bool requireConfirmation,
    required String confirmLabel,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PassphraseSheet(
        title: title,
        subtitle: subtitle,
        requireConfirmation: requireConfirmation,
        confirmLabel: confirmLabel,
      ),
    );
  }

  Future<bool?> _openRestorePreviewSheet(BackupPreview preview) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final semantic = ctx.semanticColors;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                      Icons.restore_rounded,
                      color: semantic.transfer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preview Pemulihan Data',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Diekspor ${AppDateUtils.formatShortDate(preview.exportedAt)} • Schema v${preview.dbSchemaVersion}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (preview.isEmptyBackup) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.warningSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Perhatian: File backup ini kosong (0 rekening & 0 transaksi). Melanjutkan restore akan mengosongkan data lokal Anda.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _CountRow('Rekening', preview.recordCounts['accounts'] ?? 0),
                    _CountRow(
                      'Transaksi',
                      preview.recordCounts['transactions'] ?? 0,
                    ),
                    _CountRow('Anggaran', preview.recordCounts['budgets'] ?? 0),
                    _CountRow('Aset', preview.recordCounts['assets'] ?? 0),
                    _CountRow(
                      'Liabilitas',
                      preview.recordCounts['liabilities'] ?? 0,
                    ),
                    _CountRow(
                      'Target Keuangan',
                      preview.recordCounts['financial_goals'] ?? 0,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantic.expenseSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Seluruh data lokal saat ini akan diganti secara atomik dengan isi file backup di atas. Jika terjadi kesalahan, data lama otomatis dipertahankan (rollback).',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: semantic.expense,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 20),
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
                      onPressed: () => Navigator.of(ctx).pop(false),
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
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Pulihkan Sekarang'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final lastBackupAsync = ref.watch(lastBackupAtProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Last backup status banner
              lastBackupAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (lastAt) {
                  final daysAgo = lastAt == null
                      ? null
                      : DateTime.now().difference(lastAt).inDays;
                  final needsReminder = daysAgo == null || daysAgo >= 14;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppCard(
                      backgroundColor: needsReminder
                          ? semantic.warningSoft
                          : semantic.incomeSoft,
                      borderColor: Colors.transparent,
                      child: Row(
                        children: [
                          Icon(
                            needsReminder
                                ? Icons.cloud_off_rounded
                                : Icons.check_circle_outline_rounded,
                            color: needsReminder
                                ? semantic.warning
                                : semantic.income,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lastAt == null
                                      ? 'Belum Pernah Backup'
                                      : 'Backup Terakhir: ${AppDateUtils.formatShortDate(lastAt)}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  needsReminder
                                      ? 'Disarankan membuat backup terenkripsi secara berkala di folder eksternal atau cloud pribadi.'
                                      : 'Cadangan data Anda masih tergolong baru.',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Export Section
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Buat Backup (Export)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mencadangkan seluruh 13 tabel (rekening, transaksi, anggaran, aset, liabilitas, target) ke file eksternal via Android SAF.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed:
                          _isBusy ? null : () => _startExport(encrypted: true),
                      icon: const Icon(Icons.enhanced_encryption_outlined),
                      label: const Text('Backup Terenkripsi (.mwbackup)'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed:
                          _isBusy ? null : () => _startExport(encrypted: false),
                      icon: const Icon(Icons.code_rounded),
                      label: const Text('Export JSON Biasa (Tanpa Enkripsi)'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Restore Section
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Pulihkan Backup (Restore)',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Memvalidasi enkripsi AES-256-GCM, checksum SHA-256, kompatibilitas skema, dan integritas relasi sebelum menimpa data lokal secara atomik.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _isBusy ? null : _startRestore,
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('Pilih File Backup untuk Restore'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isBusy)
            Container(
              color: Colors.black.withValues(alpha: 0.25),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow(this.label, this.count);

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            '$count data',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PassphraseSheet extends StatefulWidget {
  const _PassphraseSheet({
    required this.title,
    required this.subtitle,
    required this.requireConfirmation,
    required this.confirmLabel,
  });

  final String title;
  final String subtitle;
  final bool requireConfirmation;
  final String confirmLabel;

  @override
  State<_PassphraseSheet> createState() => _PassphraseSheetState();
}

class _PassphraseSheetState extends State<_PassphraseSheet> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final pass = _passCtrl.text;
    if (widget.requireConfirmation) {
      if (pass.length < 6) {
        setState(() => _error = 'Passphrase minimal 6 karakter.');
        return;
      }
      if (pass != _confirmCtrl.text) {
        setState(() => _error = 'Konfirmasi passphrase tidak cocok.');
        return;
      }
    } else if (pass.isEmpty) {
      setState(() => _error = 'Masukkan passphrase backup.');
      return;
    }
    Navigator.of(context).pop(pass);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: semantic.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passCtrl,
            obscureText: _obscure,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              labelText: 'Passphrase',
              prefixIcon: const Icon(Icons.key_outlined),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (widget.requireConfirmation) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmCtrl,
              obscureText: _obscure,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: const InputDecoration(
                labelText: 'Konfirmasi Passphrase',
                prefixIcon: Icon(Icons.check_circle_outline_rounded),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.expense,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 20),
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
                  onPressed: () => Navigator.of(context).pop(),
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
                  onPressed: _submit,
                  child: Text(widget.confirmLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
