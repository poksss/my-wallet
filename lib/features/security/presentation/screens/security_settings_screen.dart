import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../providers/security_providers.dart';

class SecuritySettingsScreen extends ConsumerWidget {
  const SecuritySettingsScreen({super.key});

  static const _autoLockOptions = [
    (seconds: 0, label: 'Segera'),
    (seconds: 30, label: '30 detik'),
    (seconds: 60, label: '1 menit'),
    (seconds: 300, label: '5 menit'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final sec = ref.watch(securityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan & Kunci')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Offline-first encryption banner
          AppCard(
            backgroundColor: semantic.incomeSoft,
            borderColor: Colors.transparent,
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined, color: semantic.income),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Database Terenkripsi SQLCipher',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: semantic.income,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kunci AES-256 disimpan terpisah di Android Keystore. Mengganti PIN aman dan tidak merusak data.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // PIN & Biometric Card
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.pin_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Kunci PIN (6 Digit)'),
                  subtitle: Text(
                    sec.pinEnabled
                        ? 'Aktif • Dilindungi PBKDF2-HMAC-SHA256'
                        : 'Lindungi akses aplikasi dengan PIN 6 digit',
                  ),
                  value: sec.pinEnabled,
                  onChanged: (enable) async {
                    if (enable) {
                      await _openSetupPinSheet(context);
                    } else {
                      await _openDisablePinSheet(context);
                    }
                  },
                ),
                if (sec.pinEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.password_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('Ubah PIN'),
                    subtitle: const Text('Perbarui PIN 6 digit aplikasi Anda'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openChangePinSheet(context),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      Icons.fingerprint_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('Autentikasi Biometrik'),
                    subtitle: Text(
                      sec.biometricSupported
                          ? 'Gunakan sidik jari / wajah untuk membuka kunci'
                          : 'Biometrik tidak tersedia atau belum terdaftar di perangkat ini',
                    ),
                    value: sec.biometricEnabled,
                    onChanged: sec.biometricSupported
                        ? (v) async {
                            try {
                              await ref
                                  .read(securityProvider.notifier)
                                  .setBiometricEnabled(v);
                            } on AppException catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.message)),
                                );
                              }
                            }
                          }
                        : null,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Auto-Lock & Screen Security Card
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sec.pinEnabled) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              color: theme.colorScheme.primary,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kunci Otomatis (Auto-Lock)',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Kunci aplikasi setelah berpindah ke background',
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
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final opt in _autoLockOptions)
                              ChoiceChip(
                                label: Text(opt.label),
                                selected: sec.autoLockSeconds == opt.seconds,
                                onSelected: (_) => ref
                                    .read(securityProvider.notifier)
                                    .setAutoLockSeconds(opt.seconds),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                ],
                SwitchListTile(
                  secondary: Icon(
                    Icons.screenshot_monitor_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Perlindungan Layar (FLAG_SECURE)'),
                  subtitle: const Text(
                    'Blokir screenshot dan sembunyikan tampilan di Recent Apps',
                  ),
                  value: sec.screenSecurityEnabled,
                  onChanged: (v) => ref
                      .read(securityProvider.notifier)
                      .setScreenSecurityEnabled(v),
                ),
                if (sec.pinEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.lock_rounded,
                      color: semantic.warning,
                    ),
                    title: const Text('Kunci Aplikasi Sekarang'),
                    subtitle: const Text('Uji layar kunci PIN segera'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => ref.read(securityProvider.notifier).lockNow(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSetupPinSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PinFormSheet(mode: _PinSheetMode.setup),
    );
  }

  Future<void> _openChangePinSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PinFormSheet(mode: _PinSheetMode.change),
    );
  }

  Future<void> _openDisablePinSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PinFormSheet(mode: _PinSheetMode.disable),
    );
  }
}

enum _PinSheetMode { setup, change, disable }

class _PinFormSheet extends ConsumerStatefulWidget {
  const _PinFormSheet({required this.mode});

  final _PinSheetMode mode;

  @override
  ConsumerState<_PinFormSheet> createState() => _PinFormSheetState();
}

class _PinFormSheetState extends ConsumerState<_PinFormSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isSaving = false;
  String? _errorText;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final notifier = ref.read(securityProvider.notifier);
      switch (widget.mode) {
        case _PinSheetMode.setup:
          final pin = _newCtrl.text.trim();
          final confirm = _confirmCtrl.text.trim();
          if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
            throw const ValidationException('PIN harus tepat 6 digit angka.');
          }
          if (pin != confirm) {
            throw const ValidationException('Konfirmasi PIN tidak cocok.');
          }
          await notifier.setupPin(pin);
        case _PinSheetMode.change:
          final current = _currentCtrl.text.trim();
          final pin = _newCtrl.text.trim();
          final confirm = _confirmCtrl.text.trim();
          if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
            throw const ValidationException('PIN baru harus tepat 6 digit angka.');
          }
          if (pin != confirm) {
            throw const ValidationException('Konfirmasi PIN baru tidak cocok.');
          }
          await notifier.changePin(currentPin: current, newPin: pin);
        case _PinSheetMode.disable:
          await notifier.disablePin(_currentCtrl.text.trim());
      }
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
          _errorText = 'Terjadi kesalahan: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final title = switch (widget.mode) {
      _PinSheetMode.setup => 'Buat PIN 6 Digit',
      _PinSheetMode.change => 'Ubah PIN Aplikasi',
      _PinSheetMode.disable => 'Nonaktifkan PIN Lock',
    };

    final pinFormatters = [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottomInset + 24),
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
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (widget.mode == _PinSheetMode.setup) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: semantic.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: semantic.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Aplikasi ini 100% offline. PIN tidak dapat di-reset melalui email. Pastikan Anda mengingat PIN dan rutin membuat Backup.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (widget.mode == _PinSheetMode.change ||
              widget.mode == _PinSheetMode.disable) ...[
            TextField(
              controller: _currentCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: pinFormatters,
              decoration: const InputDecoration(
                labelText: 'PIN Saat Ini (6 digit)',
                prefixIcon: Icon(Icons.key_outlined),
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (widget.mode != _PinSheetMode.disable) ...[
            TextField(
              controller: _newCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: pinFormatters,
              decoration: InputDecoration(
                labelText: widget.mode == _PinSheetMode.change
                    ? 'PIN Baru (6 digit)'
                    : 'PIN (6 digit)',
                prefixIcon: const Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _confirmCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: pinFormatters,
              decoration: const InputDecoration(
                labelText: 'Konfirmasi PIN (6 digit)',
                prefixIcon: Icon(Icons.check_circle_outline_rounded),
              ),
            ),
          ],

          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: semantic.expenseSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: semantic.expense,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(height: 22),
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
                      : Text(
                          widget.mode == _PinSheetMode.disable
                              ? 'Nonaktifkan PIN'
                              : 'Simpan PIN',
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
