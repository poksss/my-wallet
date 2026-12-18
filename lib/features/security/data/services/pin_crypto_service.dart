import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../../../core/error/app_exception.dart';

/// Stored hash record for the 6-digit application PIN.
class PinHashRecord {
  const PinHashRecord({
    required this.saltBase64,
    required this.hashBase64,
    required this.algorithm,
    required this.iterations,
  });

  final String saltBase64;
  final String hashBase64;
  final String algorithm;
  final int iterations;

  Map<String, dynamic> toJson() => {
        'salt_base64': saltBase64,
        'hash_base64': hashBase64,
        'algorithm': algorithm,
        'iterations': iterations,
      };

  factory PinHashRecord.fromJson(Map<String, dynamic> json) => PinHashRecord(
        saltBase64: json['salt_base64'] as String,
        hashBase64: json['hash_base64'] as String,
        algorithm: json['algorithm'] as String? ?? 'PBKDF2-HMAC-SHA256',
        iterations: (json['iterations'] as num).toInt(),
      );
}

/// Encrypted envelope payload components for AES-256-GCM backups.
class EncryptedBackupCipher {
  const EncryptedBackupCipher({
    required this.saltBase64,
    required this.iterations,
    required this.nonceBase64,
    required this.ciphertextBase64,
    required this.macBase64,
  });

  final String saltBase64;
  final int iterations;
  final String nonceBase64;
  final String ciphertextBase64;
  final String macBase64;
}

/// Cryptographic primitives following `docs/07-security-and-backup.md`:
/// - PIN: PBKDF2-HMAC-SHA256 (150,000 iterations) + 16-byte random salt + constant-time verify.
/// - Backup: PBKDF2-HMAC-SHA256 (200,000 iterations) + AES-256-GCM (12-byte nonce, 16-byte tag).
/// - Integrity: SHA-256 over canonical sorted-key JSON.
class PinCryptoService {
  const PinCryptoService({
    this.pinIterations = defaultPinIterations,
    this.backupIterations = defaultBackupIterations,
  });

  static const int defaultPinIterations = 150000;
  static const int defaultBackupIterations = 200000;
  static const String kdfAlgorithmName = 'PBKDF2-HMAC-SHA256';
  static const String cipherAlgorithmName = 'AES-256-GCM';

  final int pinIterations;
  final int backupIterations;

  static List<int> _randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  /// Constant-time byte slice equality to prevent timing attacks.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Hashes a 6-digit PIN with a unique 16-byte random salt using PBKDF2-HMAC-SHA256.
  Future<PinHashRecord> hashPin(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw const ValidationException('PIN harus terdiri dari tepat 6 digit angka.');
    }
    final salt = _randomBytes(16);
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: pinIterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final derivedBytes = await secretKey.extractBytes();
    return PinHashRecord(
      saltBase64: base64Encode(salt),
      hashBase64: base64Encode(derivedBytes),
      algorithm: kdfAlgorithmName,
      iterations: pinIterations,
    );
  }

  /// Verifies [pin] against [record] using constant-time byte comparison.
  Future<bool> verifyPin(String pin, PinHashRecord record) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return false;
    final salt = base64Decode(record.saltBase64);
    final expectedHash = base64Decode(record.hashBase64);
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: record.iterations,
      bits: expectedHash.length * 8,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    final actualHash = await secretKey.extractBytes();
    return constantTimeEquals(actualHash, expectedHash);
  }

  /// Encrypts UTF-8 [plaintext] using PBKDF2-HMAC-SHA256 + AES-256-GCM.
  Future<EncryptedBackupCipher> encryptBackupPayload({
    required String plaintext,
    required String passphrase,
  }) async {
    if (passphrase.length < 6) {
      throw const ValidationException(
        'Passphrase enkripsi minimal 6 karakter.',
      );
    }
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: backupIterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final aesGcm = AesGcm.with256bits();
    final secretBox = await aesGcm.encrypt(
      utf8.encode(plaintext),
      secretKey: secretKey,
      nonce: nonce,
    );

    return EncryptedBackupCipher(
      saltBase64: base64Encode(salt),
      iterations: backupIterations,
      nonceBase64: base64Encode(secretBox.nonce),
      ciphertextBase64: base64Encode(secretBox.cipherText),
      macBase64: base64Encode(secretBox.mac.bytes),
    );
  }

  /// Decrypts an AES-256-GCM backup payload. Throws [SecurityException] on wrong
  /// passphrase or tampered ciphertext/tag.
  Future<String> decryptBackupPayload({
    required EncryptedBackupCipher cipher,
    required String passphrase,
  }) async {
    if (passphrase.isEmpty) {
      throw const SecurityException('Passphrase wajib diisi untuk membuka backup terenkripsi.');
    }
    try {
      final salt = base64Decode(cipher.saltBase64);
      final nonce = base64Decode(cipher.nonceBase64);
      final ciphertext = base64Decode(cipher.ciphertextBase64);
      final macBytes = base64Decode(cipher.macBase64);

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: cipher.iterations,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: passphrase,
        nonce: salt,
      );
      final aesGcm = AesGcm.with256bits();
      final secretBox = SecretBox(
        ciphertext,
        nonce: nonce,
        mac: Mac(macBytes),
      );
      final clearBytes = await aesGcm.decrypt(
        secretBox,
        secretKey: secretKey,
      );
      return utf8.decode(clearBytes);
    } on SecretBoxAuthenticationError {
      throw const SecurityException(
        'Passphrase salah atau file backup telah rusak/dimodifikasi.',
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw const SecurityException(
        'Gagal mendekripsi file backup. Pastikan passphrase benar dan file tidak korup.',
      );
    }
  }

  /// Computes a deterministic SHA-256 hex digest over canonical sorted-key JSON.
  Future<String> computeCanonicalSha256(Object? data) async {
    final canonical = _canonicalJsonEncode(data);
    final digest = await Sha256().hash(utf8.encode(canonical));
    final bytes = Uint8List.fromList(digest.bytes);
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  static String _canonicalJsonEncode(Object? value) {
    if (value == null || value is bool || value is num || value is String) {
      return jsonEncode(value);
    }
    if (value is List) {
      final items = value.map(_canonicalJsonEncode).join(',');
      return '[$items]';
    }
    if (value is Map) {
      final sortedKeys = value.keys.map((k) => k.toString()).toList()..sort();
      final entries = sortedKeys
          .map((k) => '${jsonEncode(k)}:${_canonicalJsonEncode(value[k])}')
          .join(',');
      return '{$entries}';
    }
    return jsonEncode(value);
  }
}
