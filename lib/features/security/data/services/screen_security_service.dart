import 'package:flutter/services.dart';

/// Controls Android `WindowManager.LayoutParams.FLAG_SECURE` via MethodChannel
/// to block screenshots and hide sensitive financial data in Recent Apps.
class ScreenSecurityService {
  const ScreenSecurityService();

  static const _channel = MethodChannel('com.mywallet.my_wallet/security');

  Future<void> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<bool>(
        'setScreenSecurity',
        {'enabled': enabled},
      );
    } on MissingPluginException {
      // Safe no-op in unit/widget tests or non-Android platforms.
    } on PlatformException {
      // Non-fatal if OS window is not attached yet.
    }
  }
}
