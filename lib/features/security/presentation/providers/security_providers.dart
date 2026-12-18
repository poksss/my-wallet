import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/error/app_exception.dart';
import '../../data/services/screen_security_service.dart';
import '../../data/services/security_storage_service.dart';

class SecurityState {
  const SecurityState({
    this.isInitialized = false,
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.biometricSupported = false,
    this.screenSecurityEnabled = false,
    this.autoLockSeconds = 60,
    this.isLocked = false,
    this.lockoutUntil,
  });

  final bool isInitialized;
  final bool pinEnabled;
  final bool biometricEnabled;
  final bool biometricSupported;
  final bool screenSecurityEnabled;
  final int autoLockSeconds;
  final bool isLocked;
  final DateTime? lockoutUntil;

  SecurityState copyWith({
    bool? isInitialized,
    bool? pinEnabled,
    bool? biometricEnabled,
    bool? biometricSupported,
    bool? screenSecurityEnabled,
    int? autoLockSeconds,
    bool? isLocked,
    DateTime? lockoutUntil,
    bool clearLockout = false,
  }) {
    return SecurityState(
      isInitialized: isInitialized ?? this.isInitialized,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      biometricSupported: biometricSupported ?? this.biometricSupported,
      screenSecurityEnabled:
          screenSecurityEnabled ?? this.screenSecurityEnabled,
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
      isLocked: isLocked ?? this.isLocked,
      lockoutUntil: clearLockout ? null : (lockoutUntil ?? this.lockoutUntil),
    );
  }
}

final securityStorageProvider = Provider<SecurityStorageService>((ref) {
  return SecurityStorageService();
});

final screenSecurityServiceProvider = Provider<ScreenSecurityService>((ref) {
  return const ScreenSecurityService();
});

final localAuthProvider = Provider<LocalAuthentication>((ref) {
  return LocalAuthentication();
});

class SecurityNotifier extends Notifier<SecurityState> {
  DateTime? _lastBackgroundedAt;
  bool _suppressNextAutoLock = false;

  SecurityStorageService get _storage => ref.read(securityStorageProvider);
  ScreenSecurityService get _screenSecurity =>
      ref.read(screenSecurityServiceProvider);
  LocalAuthentication get _localAuth => ref.read(localAuthProvider);

  @override
  SecurityState build() {
    Future.microtask(_initialize);
    return const SecurityState();
  }

  Future<void> _initialize() async {
    try {
      final pinEnabled = await _storage.hasPin();
      final biometricEnabled =
          pinEnabled ? await _storage.isBiometricEnabled() : false;
      final autoLockSeconds = await _storage.getAutoLockSeconds();
      final screenSecurityEnabled = await _storage.isScreenSecurityEnabled();
      final lockoutUntil = await _storage.getLockoutUntil();

      var biometricSupported = false;
      try {
        final canCheck = await _localAuth.canCheckBiometrics;
        final enrolled = await _localAuth.getAvailableBiometrics();
        biometricSupported = canCheck && enrolled.isNotEmpty;
      } catch (_) {
        biometricSupported = false;
      }

      await _screenSecurity.setEnabled(screenSecurityEnabled);

      state = SecurityState(
        isInitialized: true,
        pinEnabled: pinEnabled,
        biometricEnabled: biometricEnabled,
        biometricSupported: biometricSupported,
        screenSecurityEnabled: screenSecurityEnabled,
        autoLockSeconds: autoLockSeconds,
        isLocked: pinEnabled,
        lockoutUntil: lockoutUntil,
      );
    } on MissingPluginException {
      // Unit/widget tests without secure storage plugin stay cleanly unlocked.
      state = const SecurityState(isInitialized: true, isLocked: false);
    } catch (_) {
      state = const SecurityState(isInitialized: true, isLocked: false);
    }
  }

  /// Temporarily suppresses auto-lock for the next lifecycle bounce (e.g. SAF file picker or BiometricPrompt).
  void suppressNextAutoLock() {
    _suppressNextAutoLock = true;
  }

  void onAppPaused() {
    if (!state.pinEnabled || state.isLocked) return;
    _lastBackgroundedAt = DateTime.now().toUtc();
  }

  void onAppResumed() {
    if (!state.pinEnabled) return;
    if (_suppressNextAutoLock) {
      _suppressNextAutoLock = false;
      _lastBackgroundedAt = null;
      return;
    }
    final bgAt = _lastBackgroundedAt;
    _lastBackgroundedAt = null;
    if (bgAt == null) return;

    final elapsedSeconds = DateTime.now().toUtc().difference(bgAt).inSeconds;
    if (elapsedSeconds >= state.autoLockSeconds) {
      state = state.copyWith(isLocked: true);
    }
  }

  Future<void> setupPin(String pin) async {
    await _storage.setPin(pin);
    await _storage.setScreenSecurityEnabled(true);
    await _screenSecurity.setEnabled(true);
    state = state.copyWith(
      pinEnabled: true,
      screenSecurityEnabled: true,
      isLocked: false,
      clearLockout: true,
    );
  }

  Future<void> disablePin(String currentPin) async {
    final result = await _storage.verifyPin(currentPin);
    if (!result.success) {
      throw ValidationException(result.message ?? 'PIN saat ini salah.');
    }
    await _storage.clearPin();
    await _storage.setScreenSecurityEnabled(false);
    await _screenSecurity.setEnabled(false);
    state = state.copyWith(
      pinEnabled: false,
      biometricEnabled: false,
      screenSecurityEnabled: false,
      isLocked: false,
      clearLockout: true,
    );
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final result = await _storage.verifyPin(currentPin);
    if (!result.success) {
      throw ValidationException(result.message ?? 'PIN lama salah.');
    }
    await _storage.setPin(newPin);
    state = state.copyWith(clearLockout: true);
  }

  Future<PinVerificationResult> unlockWithPin(String pin) async {
    final result = await _storage.verifyPin(pin);
    if (result.success) {
      state = state.copyWith(isLocked: false, clearLockout: true);
    } else if (result.lockoutUntil != null) {
      state = state.copyWith(lockoutUntil: result.lockoutUntil);
    }
    return result;
  }

  Future<bool> unlockWithBiometric() async {
    if (!state.biometricEnabled || !state.pinEnabled) return false;
    try {
      suppressNextAutoLock();
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Buka kunci Personal Finance dengan biometrik',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (authenticated) {
        state = state.copyWith(isLocked: false, clearLockout: true);
      }
      return authenticated;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled && !state.pinEnabled) {
      throw const ValidationException(
        'Aktifkan PIN Lock terlebih dahulu sebelum mengaktifkan Biometrik.',
      );
    }
    if (enabled) {
      suppressNextAutoLock();
      final ok = await _localAuth.authenticate(
        localizedReason: 'Konfirmasi biometrik untuk mengaktifkan fitur ini',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (!ok) return;
    }
    await _storage.setBiometricEnabled(enabled);
    state = state.copyWith(biometricEnabled: enabled);
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    await _storage.setAutoLockSeconds(seconds);
    state = state.copyWith(autoLockSeconds: seconds);
  }

  Future<void> setScreenSecurityEnabled(bool enabled) async {
    await _storage.setScreenSecurityEnabled(enabled);
    await _screenSecurity.setEnabled(enabled);
    state = state.copyWith(screenSecurityEnabled: enabled);
  }

  void lockNow() {
    if (state.pinEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }
}

final securityProvider = NotifierProvider<SecurityNotifier, SecurityState>(
  SecurityNotifier.new,
);
