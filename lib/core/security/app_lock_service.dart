import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:local_auth/local_auth.dart';
import 'package:notula_ai/core/security/secure_storage_service.dart';

class AppLockService {
  AppLockService({
    required this.keyStore,
    LocalAuthentication? localAuth,
  }) : _localAuth = localAuth ?? LocalAuthentication();

  final SecureKeyStore keyStore;
  final LocalAuthentication _localAuth;

  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 60000,
    bits: 256,
  );

  Future<bool> isLockEnabled() async {
    final enabled = await keyStore.read(StorageKeys.appLockEnabled);
    final hash = await keyStore.read(StorageKeys.pinHash);
    return enabled == 'true' && hash != null && hash.isNotEmpty;
  }

  Future<bool> isBiometricEnabled() async {
    return (await keyStore.read(StorageKeys.biometricEnabled)) == 'true';
  }

  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    final rng = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: saltBytes,
    );
    final keyBytes = await key.extractBytes();
    await keyStore.write(StorageKeys.pinSalt, base64Encode(saltBytes));
    await keyStore.write(StorageKeys.pinHash, base64Encode(keyBytes));
    await keyStore.write(StorageKeys.appLockEnabled, 'true');
  }

  Future<bool> verifyPin(String pin) async {
    final saltB64 = await keyStore.read(StorageKeys.pinSalt);
    final expectedB64 = await keyStore.read(StorageKeys.pinHash);
    if (saltB64 == null || expectedB64 == null) return false;
    final saltBytes = base64Decode(saltB64);
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: saltBytes,
    );
    final actualB64 = base64Encode(await key.extractBytes());
    return actualB64 == expectedB64;
  }

  Future<void> disableLock() async {
    await keyStore.write(StorageKeys.appLockEnabled, 'false');
    await keyStore.write(StorageKeys.biometricEnabled, 'false');
    await keyStore.delete(StorageKeys.pinHash);
    await keyStore.delete(StorageKeys.pinSalt);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await keyStore.write(
      StorageKeys.biometricEnabled,
      enabled ? 'true' : 'false',
    );
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Buka kunci NotulaAI untuk mengakses catatan rapat rahasia',
      );
    } catch (_) {
      return false;
    }
  }
}
