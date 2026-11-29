import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class BackupCryptoService {
  BackupCryptoService._();

  static const String formatMagic = 'NOTULA_AI_BACKUP_V1';

  static final _cipher = AesGcm.with256bits();
  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );

  static Future<Uint8List> encryptPayload({
    required Map<String, dynamic> payload,
    required String password,
  }) async {
    if (password.trim().length < 4) {
      throw ArgumentError('Password backup minimal 4 karakter.');
    }
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final nonce = List<int>.generate(12, (_) => rng.nextInt(256));

    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final clearBytes = utf8.encode(jsonEncode(payload));
    final box = await _cipher.encrypt(
      clearBytes,
      secretKey: secretKey,
      nonce: nonce,
    );

    final envelope = {
      'magic': formatMagic,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  static Future<Map<String, dynamic>> decryptPayload({
    required Uint8List encryptedBytes,
    required String password,
  }) async {
    final decoded = jsonDecode(utf8.decode(encryptedBytes));
    if (decoded is! Map<String, dynamic> || decoded['magic'] != formatMagic) {
      throw const FormatException('File bukan format backup NotulaAI yang valid.');
    }

    final salt = base64Decode(decoded['salt'] as String);
    final nonce = base64Decode(decoded['nonce'] as String);
    final cipherText = base64Decode(decoded['ciphertext'] as String);
    final macBytes = base64Decode(decoded['mac'] as String);

    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final clearBytes = await _cipher.decrypt(box, secretKey: secretKey);
    final map = jsonDecode(utf8.decode(clearBytes));
    if (map is! Map<String, dynamic>) {
      throw const FormatException('Isi backup rusak.');
    }
    return map;
  }
}
