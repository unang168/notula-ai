import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class MomBackgroundService {
  static const _channel = MethodChannel('id.notulaai/mom_processing');
  static int _activeOperations = 0;
  static Future<void>? _starting;

  static Future<void> acquire() {
    _activeOperations++;
    return _starting ??= _start();
  }

  static Future<void> release() async {
    if (--_activeOperations != 0) return;
    _starting = null;
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // The Android host is unavailable in Dart-only tests.
    } on PlatformException catch (error) {
      debugPrint('Could not stop the MOM processing service: $error');
    }
  }

  static Future<void> _start() async {
    if (defaultTargetPlatform != TargetPlatform.android || kIsWeb) return;
    try {
      final started = await _channel
          .invokeMethod<bool>('start')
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
