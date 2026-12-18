import 'package:uuid/uuid.dart';

abstract final class AppConstants {
  static const String appName = 'Personal Finance';
  static const String appVersion = '1.0.0';

  // Database
  static const String databaseFileName = 'mywallet_encrypted.db';
  static const int databaseSchemaVersion = 1;
  static const int backupFormatVersion = 1;

  // Secure Storage Keys (Android Keystore)
  static const String secureDbKeyName = 'mywallet_sqlcipher_dek_v1';
  static const String securePinHashKey = 'mywallet_pin_hash_v1';

  // app_settings Keys (non-sensitive preferences)
  static const String settingThemeMode = 'theme_mode';
  static const String settingPrivacyMode = 'privacy_mode';
  static const String settingCurrencyCode = 'currency_code';
  static const String settingAutoLockSeconds = 'auto_lock_seconds';
  static const String settingAutoBackupEnabled = 'auto_backup_enabled';
  static const String settingLastBackupAt = 'last_backup_at';

  static const String defaultCurrencyCode = 'IDR';
  static const String defaultLocale = 'id_ID';

  static const Uuid _uuid = Uuid();

  /// Generates a time-ordered UUID v7 for optimal SQLite B-Tree index locality.
  static String generateId() => _uuid.v7();
}
