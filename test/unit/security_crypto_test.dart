import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/core/error/app_exception.dart';
import 'package:my_wallet/features/security/data/services/pin_crypto_service.dart';
import 'package:my_wallet/features/security/data/services/security_storage_service.dart';

void main() {
  // Use lower PBKDF2 iterations in unit tests so the suite runs in milliseconds
  // while exercising the exact same PBKDF2-HMAC-SHA256 & AES-256-GCM code paths.
  const fastCrypto = PinCryptoService(pinIterations: 1000, backupIterations: 1000);

  group('PinCryptoService', () {
    test('hashes 6-digit PIN with unique random salt and verifies in constant time', () async {
      final rec1 = await fastCrypto.hashPin('123456');
      final rec2 = await fastCrypto.hashPin('123456');

      expect(rec1.saltBase64, isNot(rec2.saltBase64));
      expect(rec1.hashBase64, isNot(rec2.hashBase64));

      expect(await fastCrypto.verifyPin('123456', rec1), isTrue);
      expect(await fastCrypto.verifyPin('123456', rec2), isTrue);
      expect(await fastCrypto.verifyPin('654321', rec1), isFalse);
      expect(await fastCrypto.verifyPin('12345', rec1), isFalse);
    });

    test('rejects non-6-digit PIN on hashPin', () async {
      expect(
        () => fastCrypto.hashPin('12345'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => fastCrypto.hashPin('abcdef'),
        throwsA(isA<ValidationException>()),
      );
    });

    test('AES-256-GCM backup roundtrip succeeds and rejects wrong passphrase or 1-bit tamper', () async {
      const plaintext = '{"hello":"world","amount":12500000}';
      final cipher = await fastCrypto.encryptBackupPayload(
        plaintext: plaintext,
        passphrase: 'super-secret-passphrase',
      );

      final decrypted = await fastCrypto.decryptBackupPayload(
        cipher: cipher,
        passphrase: 'super-secret-passphrase',
      );
      expect(decrypted, plaintext);

      // Wrong passphrase
      expect(
        () => fastCrypto.decryptBackupPayload(
          cipher: cipher,
          passphrase: 'wrong-passphrase',
        ),
        throwsA(isA<SecurityException>()),
      );

      // 1-bit tamper in ciphertext
      final tamperedBytes = base64Decode(cipher.ciphertextBase64);
      tamperedBytes[0] ^= 0x01;
      final tamperedCipher = EncryptedBackupCipher(
        saltBase64: cipher.saltBase64,
        iterations: cipher.iterations,
        nonceBase64: cipher.nonceBase64,
        ciphertextBase64: base64Encode(tamperedBytes),
        macBase64: cipher.macBase64,
      );
      expect(
        () => fastCrypto.decryptBackupPayload(
          cipher: tamperedCipher,
          passphrase: 'super-secret-passphrase',
        ),
        throwsA(isA<SecurityException>()),
      );
    });
  });

  group('SecurityStorageService brute-force cooldown', () {
    test('enforces 30s at 5 fails, 5m at 8 fails, 15m at 10 fails, and resets on success', () async {
      final storage = SecurityStorageService(
        store: InMemorySecureKeyValueStore(),
        crypto: fastCrypto,
      );
      await storage.setPin('246810');

      var t = DateTime.utc(2026, 12, 18, 10, 0, 0);

      // 1..4 failures -> no lockout
      for (var i = 1; i <= 4; i++) {
        final res = await storage.verifyPin('000000', now: t);
        expect(res.success, isFalse);
        expect(res.failedAttempts, i);
        expect(res.lockoutUntil, isNull);
      }

      // 5th failure -> 30s cooldown
      final res5 = await storage.verifyPin('000000', now: t);
      expect(res5.failedAttempts, 5);
      expect(res5.lockoutUntil, t.add(const Duration(seconds: 30)));

      // Attempt during lockout is blocked even with correct PIN
      final blocked = await storage.verifyPin(
        '246810',
        now: t.add(const Duration(seconds: 10)),
      );
      expect(blocked.success, isFalse);
      expect(blocked.lockoutUntil, isNotNull);

      // Advance past 30s -> 6th & 7th still 30s, 8th -> 5 minutes
      t = t.add(const Duration(seconds: 31));
      await storage.verifyPin('000000', now: t); // 6
      t = t.add(const Duration(seconds: 31));
      await storage.verifyPin('000000', now: t); // 7
      t = t.add(const Duration(seconds: 31));
      final res8 = await storage.verifyPin('000000', now: t); // 8
      expect(res8.failedAttempts, 8);
      expect(res8.lockoutUntil, t.add(const Duration(minutes: 5)));

      // Advance past 5m -> 9th (5m), then 10th -> 15 minutes
      t = t.add(const Duration(minutes: 6));
      await storage.verifyPin('000000', now: t); // 9
      t = t.add(const Duration(minutes: 6));
      final res10 = await storage.verifyPin('000000', now: t); // 10
      expect(res10.failedAttempts, 10);
      expect(res10.lockoutUntil, t.add(const Duration(minutes: 15)));

      // Advance past 15m -> correct PIN succeeds and resets failed_attempts to 0
      t = t.add(const Duration(minutes: 16));
      final ok = await storage.verifyPin('246810', now: t);
      expect(ok.success, isTrue);
      expect(ok.failedAttempts, 0);
      expect(await storage.getFailedAttempts(), 0);
    });
  });
}
