import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

/// Manages the 256-bit Data Encryption Key (DEK) for SQLCipher in Android Keystore.
/// Separated from the user's PIN so changing PIN never requires `PRAGMA rekey`.
class DatabaseKeyManager {
  DatabaseKeyManager({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<String> getOrCreateEncryptionKey() async {
    final existing = await _storage.read(key: AppConstants.secureDbKeyName);
    if (existing != null && existing.length == 64) {
      return existing;
    }

    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final hexKey = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    await _storage.write(
      key: AppConstants.secureDbKeyName,
      value: hexKey,
    );
    return hexKey;
  }
}
