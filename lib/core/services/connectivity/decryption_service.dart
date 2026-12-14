import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart';
import 'package:pointycastle/export.dart';

class DecryptionService {
  /// Decrypts AES-256-CBC encrypted data using PBKDF2 key derivation
  /// Matches iOS implementation exactly (same algorithm, 10000 iterations)
  static String decrypt({
    required String encryptedBase64,
    required String password,
    required String saltBase64,
    required String ivBase64,
  }) {
    final encryptedData = base64.decode(encryptedBase64.trim());
    final salt = base64.decode(saltBase64);
    final iv = base64.decode(ivBase64);

    // Derive 32-byte key using PBKDF2 with HMAC-SHA256
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(Uint8List.fromList(salt), 10000, 32));

    final key = derivator.process(Uint8List.fromList(utf8.encode(password)));

    // Decrypt using AES-256-CBC
    final encrypter = Encrypter(AES(Key(key), mode: AESMode.cbc));
    final decrypted = encrypter.decrypt(
      Encrypted(Uint8List.fromList(encryptedData)),
      iv: IV(Uint8List.fromList(iv)),
    );

    return decrypted;
  }
}
