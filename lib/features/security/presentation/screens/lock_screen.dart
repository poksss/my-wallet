import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/security_providers.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _enteredPin = '';
  bool _isVerifying = false;
  String? _errorMessage;
  Timer? _countdownTimer;
  Duration _remainingLockout = Duration.zero;
  bool _biometricTriedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncLockoutFromState();
      _maybePromptBiometric();
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _syncLockoutFromState() {
    final lockout = ref.read(securityProvider).lockoutUntil;
    if (lockout != null) {
      _startCountdown(lockout);
    }
  }

  void _startCountdown(DateTime lockoutUntil) {
    _countdownTimer?.cancel();
    void tick() {
      final diff = lockoutUntil.difference(DateTime.now().toUtc());
      if (diff.isNegative || diff.inSeconds <= 0) {
        _countdownTimer?.cancel();
        if (mounted) {
          setState(() {
            _remainingLockout = Duration.zero;
            _errorMessage = null;
          });
        }
      } else if (mounted) {
        setState(() => _remainingLockout = diff);
      }
    }

    tick();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _maybePromptBiometric() async {
    if (_biometricTriedOnce) return;
    final sec = ref.read(securityProvider);
    if (sec.biometricEnabled && _remainingLockout == Duration.zero) {
      _biometricTriedOnce = true;
      await ref.read(securityProvider.notifier).unlockWithBiometric();
    }
  }

  Future<void> _onDigitPressed(String digit) async {
    if (_isVerifying || _remainingLockout > Duration.zero) return;
    if (_enteredPin.length >= 6) return;

    setState(() {
      _enteredPin += digit;
      _errorMessage = null;
    });

    if (_enteredPin.length == 6) {
      await _verify(_enteredPin);
    }
  }

  void _onBackspace() {
    if (_isVerifying || _enteredPin.isEmpty) return;
    setState(() {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _verify(String pin) async {
    setState(() => _isVerifying = true);
    final result = await ref.read(securityProvider.notifier).unlockWithPin(pin);
    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _isVerifying = false;
        _enteredPin = '';
        _errorMessage = result.message ?? 'PIN salah.';
      });
      if (result.lockoutUntil != null) {
        _startCountdown(result.lockoutUntil!);
      }
    } else {
      setState(() {
        _isVerifying = false;
        _enteredPin = '';
      });
    }
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes;
    final secs = d.inSeconds % 60;
    if (mins > 0) {
      return '${mins}m ${secs.toString().padLeft(2, '0')}d';
    }
    return '${secs}d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final sec = ref.watch(securityProvider);
    final isLockedOut = _remainingLockout > Duration.zero;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 32,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Masukkan PIN',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isLockedOut
                    ? 'Terkunci sementara (${_formatDuration(_remainingLockout)})'
                    : 'Buka kunci Personal Finance Dashboard',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isLockedOut ? semantic.expense : semantic.textSecondary,
                  fontWeight: isLockedOut ? FontWeight.w600 : null,
                ),
              ),
              const SizedBox(height: 28),

              // 6-digit PIN dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (index) {
                  final filled = index < _enteredPin.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      border: Border.all(
                        width: 2,
                        color: _errorMessage != null
                            ? semantic.expense
                            : filled
                                ? theme.colorScheme.primary
                                : semantic.border,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),

              // Status / error message area
              SizedBox(
                height: 40,
                child: Center(
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : _errorMessage != null
                          ? Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantic.expense,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : const SizedBox.shrink(),
                ),
              ),

              const Spacer(),

              // Numeric Keypad
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Column(
                  children: [
                    _KeypadRow(
                      digits: const ['1', '2', '3'],
                      onDigit: _onDigitPressed,
                      enabled: !isLockedOut && !_isVerifying,
                    ),
                    const SizedBox(height: 14),
                    _KeypadRow(
                      digits: const ['4', '5', '6'],
                      onDigit: _onDigitPressed,
                      enabled: !isLockedOut && !_isVerifying,
                    ),
                    const SizedBox(height: 14),
                    _KeypadRow(
                      digits: const ['7', '8', '9'],
                      onDigit: _onDigitPressed,
                      enabled: !isLockedOut && !_isVerifying,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: sec.biometricEnabled
                              ? IconButton(
                                  tooltip: 'Gunakan Biometrik',
                                  onPressed: _isVerifying
                                      ? null
                                      : () => ref
                                          .read(securityProvider.notifier)
                                          .unlockWithBiometric(),
                                  icon: Icon(
                                    Icons.fingerprint_rounded,
                                    size: 32,
                                    color: theme.colorScheme.primary,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        _DigitKey(
                          digit: '0',
                          enabled: !isLockedOut && !_isVerifying,
                          onTap: () => _onDigitPressed('0'),
                        ),
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: IconButton(
                            tooltip: 'Hapus',
                            onPressed: _enteredPin.isEmpty || _isVerifying
                                ? null
                                : _onBackspace,
                            icon: const Icon(Icons.backspace_outlined, size: 24),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({
    required this.digits,
    required this.onDigit,
    required this.enabled,
  });

  final List<String> digits;
  final ValueChanged<String> onDigit;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final d in digits)
          _DigitKey(
            digit: d,
            enabled: enabled,
            onTap: () => onDigit(d),
          ),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.enabled,
    required this.onTap,
  });

  final String digit;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: semantic.surfaceVariant.withValues(alpha: enabled ? 0.65 : 0.3),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Center(
            child: Text(
              digit,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: enabled
                    ? theme.colorScheme.onSurface
                    : semantic.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
