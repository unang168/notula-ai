import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps Android AI MOM generation resilient in BOTH modes simultaneously:
/// 1. Starts a `dataSync` Foreground Service holding `PARTIAL_WAKE_LOCK` + `WifiLock`
///    so generation continues uninterrupted even if the user locks/turns off the screen.
/// 2. Optionally keeps the screen awake at a battery-saving dimmed brightness (~8%)
///    while the loading screen is open (`FLAG_KEEP_SCREEN_ON` + low `screenBrightness`),
///    restoring normal brightness immediately when finished or cancelled.
class MomBackgroundService {
  static const _channel = MethodChannel('id.notulaai/mom_processing');
  static int _activeOperations = 0;
  static Future<void>? _starting;
  static bool _screenDimmed = true;
  static String _lastStepSent = '';

  static bool get isScreenDimmed => _screenDimmed;

  static Future<void> acquire({
    bool keepScreenDim = true,
    String initialStep = 'Menyiapkan bahan rapat untuk AI...',
  }) async {
    _activeOperations++;
    _screenDimmed = keepScreenDim;
    await (_starting ??= _start(initialStep: initialStep));
    await _setScreenDim(keepOn: true, dimmed: keepScreenDim);
  }

  static Future<void> setScreenDimmed(bool dimmed) async {
    _screenDimmed = dimmed;
    if (_activeOperations <= 0) return;
    await _setScreenDim(keepOn: true, dimmed: dimmed);
  }

  static Future<void> updateStep(String step) async {
    final trimmed = step.trim();
    if (trimmed.isEmpty || trimmed == _lastStepSent) return;
    if (_activeOperations <= 0) return;
    _lastStepSent = trimmed;
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('updateStep', {'step': trimmed});
    } on MissingPluginException {
      // Android host unavailable in Dart-only tests.
    } catch (_) {}
  }

  static Future<void> release() async {
    if (_activeOperations <= 0) return;
    _activeOperations--;
    if (_activeOperations > 0) return;
    _starting = null;
    _lastStepSent = '';
    _screenDimmed = true;
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // The Android host is unavailable in Dart-only tests.
    } on PlatformException catch (error) {
      debugPrint('Could not stop the MOM processing service: $error');
    }
  }

  static Future<void> _setScreenDim({
    required bool keepOn,
    required bool dimmed,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      await _channel.invokeMethod<bool>('setScreenDim', {
        'keepOn': keepOn,
        'dimmed': dimmed,
      });
    } on MissingPluginException {
      // Android host unavailable in Dart-only tests.
    } catch (_) {}
  }

  static Future<void> _start({required String initialStep}) async {
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      final started = await _channel
          .invokeMethod<bool>('start', {'step': initialStep})
          .timeout(const Duration(seconds: 5));
      if (started != true) {
        debugPrint('The MOM processing service did not start.');
      }
    } on MissingPluginException {
      // The Android host is unavailable in Dart-only tests.
    } on PlatformException catch (error) {
      debugPrint('Could not start the MOM processing service: $error');
    } on TimeoutException {
      debugPrint('Timed out starting the MOM processing service.');
    }
  }
}
