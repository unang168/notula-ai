import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class RecordingStatusSnapshot {
  const RecordingStatusSnapshot({
    required this.isRecording,
    required this.isPaused,
    required this.elapsedSec,
    required this.amplitude,
    this.path,
    this.title,
    this.lastError,
  });

  final bool isRecording;
  final bool isPaused;
  final int elapsedSec;
  final double amplitude;
  final String? path;
  final String? title;
  final String? lastError;

  static const idle = RecordingStatusSnapshot(
    isRecording: false,
    isPaused: false,
    elapsedSec: 0,
    amplitude: 0,
  );
}

class StoppedRecordingResult {
  const StoppedRecordingResult({
    required this.path,
    required this.durationSec,
    required this.sizeBytes,
  });

  final String? path;
  final int durationSec;
  final int sizeBytes;
}

class PlaybackStatusSnapshot {
  const PlaybackStatusSnapshot({
    required this.isPlaying,
    this.path,
    required this.positionMs,
    required this.durationMs,
    this.speed = 1.0,
  });

  final bool isPlaying;
  final String? path;
  final int positionMs;
  final int durationMs;
  final double speed;

  static const idle = PlaybackStatusSnapshot(
    isPlaying: false,
    positionMs: 0,
    durationMs: 0,
    speed: 1.0,
  );
}

/// Bridges Flutter to native Android `MeetingRecorderService` (Foreground Service
/// with `FOREGROUND_SERVICE_TYPE_MICROPHONE`) and `MediaPlayer` playback.
class AudioEngineService {
  static const MethodChannel _channel = MethodChannel('id.notulaai/audio');
  static const _uuid = Uuid();

  Future<Directory> _ensureMediaDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'notula_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> createAudioOutputPath({String prefix = 'meeting'}) async {
    final dir = await _ensureMediaDir();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return p.join(dir.path, '${prefix}_${stamp}_${_uuid.v4().substring(0, 6)}.m4a');
  }

  Future<({String path, int sizeBytes, String mimeType})> saveCompressedImage(
    String sourcePath,
  ) async {
    final dir = await _ensureMediaDir();
    final target = p.join(
      dir.path,
      'scan_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 6)}.jpg',
    );
    try {
      final compressed = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        target,
        quality: 82,
        minWidth: 1600,
        minHeight: 1600,
        format: CompressFormat.jpeg,
      );
      if (compressed != null) {
        final f = File(compressed.path);
        return (
          path: compressed.path,
          sizeBytes: await f.length(),
          mimeType: 'image/jpeg',
        );
      }
    } catch (_) {}

    final copied = await File(sourcePath).copy(target);
    return (
      path: copied.path,
      sizeBytes: await copied.length(),
      mimeType: 'image/jpeg',
    );
  }

  /// Saves a company logo image for PDF letterhead into private app storage,
  /// preserving PNG transparency when uploading PNGs.
  Future<String> saveCompanyLogo(String sourcePath) async {
    final dir = await _ensureMediaDir();
    final ext = p.extension(sourcePath).toLowerCase();
    final isPng = ext == '.png';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final target = p.join(dir.path, 'company_logo_$stamp${isPng ? '.png' : '.jpg'}');

    try {
      final compressed = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        target,
        quality: 90,
        minWidth: 512,
        minHeight: 512,
        format: isPng ? CompressFormat.png : CompressFormat.jpeg,
      );
      if (compressed != null) {
        return compressed.path;
      }
    } catch (_) {}

    final copied = await File(sourcePath).copy(target);
    return copied.path;
  }

  Future<({String path, int sizeBytes, String mimeType})> copyImportedAudio(
    String sourcePath,
  ) async {
    final dir = await _ensureMediaDir();
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = ext.isEmpty ? '.m4a' : ext;
    final target = p.join(
      dir.path,
      'import_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 6)}$safeExt',
    );
    final copied = await File(sourcePath).copy(target);
    final mime = switch (safeExt) {
      '.mp3' => 'audio/mp3',
      '.wav' => 'audio/wav',
      '.aac' => 'audio/aac',
      '.ogg' => 'audio/ogg',
      '.flac' => 'audio/flac',
      '.webm' => 'audio/webm',
      _ => 'audio/m4a',
    };
    return (
      path: copied.path,
      sizeBytes: await copied.length(),
      mimeType: mime,
    );
  }

  Future<bool> hasMicPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasMicPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> requestMicPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestMicPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> startRecording({
    required String path,
    required String title,
  }) async {
    final ok = await _channel.invokeMethod<bool>('startRecording', {
      'path': path,
      'title': title,
    });
    return ok ?? false;
  }

  Future<void> pauseRecording() async {
    try {
      await _channel.invokeMethod<bool>('pauseRecording');
    } catch (_) {}
  }

  Future<void> resumeRecording() async {
    try {
      await _channel.invokeMethod<bool>('resumeRecording');
    } catch (_) {}
  }

  Future<StoppedRecordingResult> stopRecording() async {
    final res = await _channel.invokeMapMethod<String, dynamic>('stopRecording');
    return StoppedRecordingResult(
      path: res?['path'] as String?,
      durationSec: (res?['durationSec'] as num?)?.toInt() ?? 0,
      sizeBytes: (res?['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  Future<RecordingStatusSnapshot> getRecordingStatus() async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('getRecordingStatus');
      if (res == null) return RecordingStatusSnapshot.idle;
      return RecordingStatusSnapshot(
        isRecording: res['isRecording'] == true,
        isPaused: res['isPaused'] == true,
        elapsedSec: (res['elapsedSec'] as num?)?.toInt() ?? 0,
        amplitude: (res['amplitude'] as num?)?.toDouble() ?? 0.0,
        path: res['path'] as String?,
        title: res['title'] as String?,
        lastError: res['lastError'] as String?,
      );
    } on MissingPluginException {
      return RecordingStatusSnapshot.idle;
    } catch (_) {
      return RecordingStatusSnapshot.idle;
    }
  }

  Future<({int durationMs, int positionMs})> playAudio(
    String path, {
    int? seekMs,
    double? speed,
  }) async {
    final res = await _channel.invokeMapMethod<String, dynamic>('playAudio', {
      'path': path,
      'seekMs': ?seekMs,
      'speed': ?speed,
    });
    return (
      durationMs: (res?['durationMs'] as num?)?.toInt() ?? 0,
      positionMs: (res?['positionMs'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> pausePlayback() async {
    try {
      await _channel.invokeMethod<bool>('pausePlayback');
    } catch (_) {}
  }

  Future<({int positionMs, int durationMs})?> seekPlayback(int positionMs) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('seekPlayback', {
        'positionMs': positionMs,
      });
      if (res == null) return null;
      return (
        positionMs: (res['positionMs'] as num?)?.toInt() ?? positionMs,
        durationMs: (res['durationMs'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    try {
      await _channel.invokeMethod<bool>('setPlaybackSpeed', {'speed': speed});
    } catch (_) {}
  }

  Future<int> getAudioDurationMs(String path) async {
    try {
      return await _channel.invokeMethod<int>('getAudioDurationMs', {
            'path': path,
          }) ??
          0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> stopPlayback() async {
    try {
      await _channel.invokeMethod<bool>('stopPlayback');
    } catch (_) {}
  }

  Future<PlaybackStatusSnapshot> getPlaybackStatus() async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('getPlaybackStatus');
      if (res == null) return PlaybackStatusSnapshot.idle;
      return PlaybackStatusSnapshot(
        isPlaying: res['isPlaying'] == true,
        path: res['path'] as String?,
        positionMs: (res['positionMs'] as num?)?.toInt() ?? 0,
        durationMs: (res['durationMs'] as num?)?.toInt() ?? 0,
        speed: (res['speed'] as num?)?.toDouble() ?? 1.0,
      );
    } catch (_) {
      return PlaybackStatusSnapshot.idle;
    }
  }
}
