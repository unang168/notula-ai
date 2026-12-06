import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageKeys {
  StorageKeys._();

  // AI Configuration (BYOK)
  static const String aiProvider = 'ai_provider'; // 'gemini' | 'nine_router'
  static const String geminiApiKey = 'gemini_api_key';
  static const String geminiModel = 'gemini_model';
  static const String nineRouterBaseUrl = 'nine_router_base_url';
  static const String nineRouterApiKey = 'nine_router_api_key';
  static const String nineRouterModel = 'nine_router_model';
  static const String nineRouterFastModel = 'nine_router_fast_model';
  static const String nineRouterAudioMode = 'nine_router_audio_mode'; // 'auto' | 'direct_audio' | 'whisper_then_llm'
  static const String nineRouterSttModel = 'nine_router_stt_model';

  // Company / Letterhead Settings (for BOD PDF)
  static const String companyName = 'company_name';
  static const String companySubtitle = 'company_subtitle';
  static const String companyLogoPath = 'company_logo_path';
  static const String letterheadVersion = 'letterhead_version';
  static const String managerName = 'manager_name';
  static const String managerDepartment = 'manager_department';

  // Privacy & Security
  static const String autoDeleteAudioPolicy = 'auto_delete_audio_policy'; // 'never' | 'after_final' | 'after_7_days'
  static const String appLockEnabled = 'app_lock_enabled';
  static const String biometricEnabled = 'biometric_enabled';
  static const String pinHash = 'pin_hash';
  static const String pinSalt = 'pin_salt';

  // Notifications
  static const String notificationsEnabled = 'notifications_enabled';
  static const String reminderHour = 'reminder_hour';
  static const String morningBriefEnabled = 'morning_brief_enabled';

  // Appearance
  static const String themeMode = 'theme_mode'; // 'system' | 'light' | 'dark'
}

abstract class SecureKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyStore implements SecureKeyStore {
  FlutterSecureKeyStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemoryKeyStore implements SecureKeyStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}
