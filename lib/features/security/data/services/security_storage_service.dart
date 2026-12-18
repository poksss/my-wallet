import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'pin_crypto_service.dart';

/// Minimal key-value storage contract so SecurityStorageService is cleanly testable in memory.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemorySecureKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _map = {};

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;

  @override
  Future<void> delete(String key) async => _map.remove(key);
}

class PinVerificationResult {
  const PinVerificationResult({
    required this.success,
    required this.failedAttempts,
    this.lockoutUntil,
    this.message,
  });

  final bool success;
  final int failedAttempts;
  final DateTime? lockoutUntil;
  final String? message;

  Duration get remainingLockout {
    if (lockoutUntil == null) return Duration.zero;
    final diff = lockoutUntil!.difference(DateTime.now().toUtc());
    return diff.isNegative ? Duration.zero : diff;
  }
}

/// Manages PIN hash, biometric toggle, auto-lock timeout, screen security flag,
/// and brute-force cooldown rules per `docs/07-security-and-backup.md`.
class SecurityStorageService {
  SecurityStorageService({
    SecureKeyValueStore? store,
    PinCryptoService? crypto,
  })  : _store = store ?? FlutterSecureKeyValueStore(),
        _crypto = crypto ?? const PinCryptoService();

  static const _kPinHash = 'mywallet_pin_hash_v1';
  static const _kBiometricEnabled = 'mywallet_biometric_enabled_v1';
  static const _kAutoLockSeconds = 'mywallet_auto_lock_seconds_v1';
  static const _kScreenSecurity = 'mywallet_screen_security_v1';
  static const _kFailedAttempts = 'mywallet_pin_failed_attempts_v1';
  static const _kLockoutUntilMs = 'mywallet_pin_lockout_until_ms_v1';

  final SecureKeyValueStore _store;
  final PinCryptoService _crypto;

  Future<bool> hasPin() async {
    final raw = await _store.read(_kPinHash);
    return raw != null && raw.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    final record = await _crypto.hashPin(pin);
    await _store.write(_kPinHash, jsonEncode(record.toJson()));
    await _resetFailures();
  }

  Future<void> clearPin() async {
    await _store.delete(_kPinHash);
    await _store.write(_kBiometricEnabled, 'false');
    await _resetFailures();
  }

  Future<bool> isBiometricEnabled() async {
    return (await _store.read(_kBiometricEnabled)) == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _store.write(_kBiometricEnabled, enabled ? 'true' : 'false');
  }

  /// Auto-lock timeout in seconds: 0 = immediately, 30, 60 (default), 300.
  Future<int> getAutoLockSeconds() async {
    final raw = await _store.read(_kAutoLockSeconds);
    return int.tryParse(raw ?? '') ?? 60;
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    await _store.write(_kAutoLockSeconds, seconds.toString());
  }

  Future<bool> isScreenSecurityEnabled() async {
    final raw = await _store.read(_kScreenSecurity);
    if (raw == null) return await hasPin();
    return raw == 'true';
  }

  Future<void> setScreenSecurityEnabled(bool enabled) async {
    await _store.write(_kScreenSecurity, enabled ? 'true' : 'false');
  }

  Future<int> getFailedAttempts() async {
    final raw = await _store.read(_kFailedAttempts);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<DateTime?> getLockoutUntil() async {
    final raw = await _store.read(_kLockoutUntilMs);
    final ms = int.tryParse(raw ?? '');
    if (ms == null) return null;
    final dt = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    if (dt.isBefore(DateTime.now().toUtc())) return null;
    return dt;
  }

  /// Verifies [pin] and enforces brute-force cooldown tiers:
  /// - 1..4 failed: standard error
  /// - 5..7 failed: 30 seconds cooldown
  /// - 8..9 failed: 5 minutes cooldown
  /// - >= 10 failed: 15 minutes cooldown
  Future<PinVerificationResult> verifyPin(
    String pin, {
    DateTime? now,
  }) async {
    final currentUtc = (now ?? DateTime.now()).toUtc();
    final rawLockout = await _store.read(_kLockoutUntilMs);
    final lockoutMs = int.tryParse(rawLockout ?? '');
    if (lockoutMs != null) {
      final lockoutUntil =
          DateTime.fromMillisecondsSinceEpoch(lockoutMs, isUtc: true);
      if (lockoutUntil.isAfter(currentUtc)) {
        final failed = await getFailedAttempts();
        return PinVerificationResult(
          success: false,
          failedAttempts: failed,
          lockoutUntil: lockoutUntil,
          message: 'Terlalu banyak percobaan salah. Silakan tunggu sebentar.',
        );
      }
    }

    final rawHash = await _store.read(_kPinHash);
    if (rawHash == null || rawHash.isEmpty) {
      return const PinVerificationResult(
        success: false,
        failedAttempts: 0,
        message: 'PIN belum dikonfigurasi.',
      );
    }

    final record = PinHashRecord.fromJson(
      jsonDecode(rawHash) as Map<String, dynamic>,
    );
    final matched = await _crypto.verifyPin(pin, record);
    if (matched) {
      await _resetFailures();
      return const PinVerificationResult(success: true, failedAttempts: 0);
    }

    final nextFailed = (await getFailedAttempts()) + 1;
    await _store.write(_kFailedAttempts, nextFailed.toString());

    final cooldown = _cooldownForAttempts(nextFailed);
    DateTime? lockoutUntil;
    String message;
    if (cooldown > Duration.zero) {
      lockoutUntil = currentUtc.add(cooldown);
      await _store.write(
        _kLockoutUntilMs,
        lockoutUntil.millisecondsSinceEpoch.toString(),
      );
      final label = cooldown.inMinutes >= 1
          ? '${cooldown.inMinutes} menit'
          : '${cooldown.inSeconds} detik';
      message = 'PIN salah ($nextFailed×). Coba lagi dalam $label.';
    } else {
      message = 'PIN salah. Percobaan ke-$nextFailed dari 5 sebelum jeda.';
    }

    return PinVerificationResult(
      success: false,
      failedAttempts: nextFailed,
      lockoutUntil: lockoutUntil,
      message: message,
    );
  }

  static Duration _cooldownForAttempts(int attempts) {
    if (attempts >= 10) return const Duration(minutes: 15);
    if (attempts >= 8) return const Duration(minutes: 5);
    if (attempts >= 5) return const Duration(seconds: 30);
    return Duration.zero;
  }

  Future<void> _resetFailures() async {
    await _store.delete(_kFailedAttempts);
    await _store.delete(_kLockoutUntilMs);
  }
}
