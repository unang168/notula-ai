import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';

class GeminiModelOptions {
  GeminiModelOptions._();

  static const String hydrogen = 'gemini-4-hydrogen';
  static const String flashLite = 'gemini-3.5-flash-lite';
  static const String neon = 'gemini-4-neon';

  static const List<({String id, String label, String subtitle})> available = [
    (
      id: hydrogen,
      label: 'Gemini 4 Hydrogen (Rekomendasi)',
      subtitle:
          'Cepat, konteks 1M token (muat audio rapat panjang + foto whiteboard) & akurat mengekstrak Action Item.',
    ),
    (
      id: flashLite,
      label: 'Gemini 3.5 Flash-Lite (Hemat & Super Cepat)',
      subtitle:
          'Paling ekonomis untuk Voice Debrief harian, Follow-Up WA, dan tanya riwayat rapat.',
    ),
    (
      id: neon,
      label: 'Gemini 4 Neon (Analisa Mendalam BOD)',
      subtitle:
          'Reasoning lebih dalam untuk rapat strategis BOD yang kompleks & banyak keputusan lintas dept.',
    ),
  ];
}

/// REST client for the Gemini Interactions API (`v1beta/interactions`) +
/// Resumable Files API (`upload/v1beta/files`) with automatic file deletion
/// immediately after processing to protect confidential BOD recordings.
class GeminiMomClient {
  GeminiMomClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 4),
                sendTimeout: const Duration(minutes: 2),
              ),
            );

  final Dio _dio;

  static const String _interactionsEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/interactions';
  static const String _filesUploadEndpoint =
      'https://generativelanguage.googleapis.com/upload/v1beta/files';
  static const String _filesBaseEndpoint =
      'https://generativelanguage.googleapis.com/v1beta';

  static const int inlineAudioLimitBytes = 12 * 1024 * 1024;

  Future<({String name, String uri, String mimeType})> uploadFile({
    required String apiKey,
    required File file,
    required String mimeType,
    String displayName = 'notula_meeting_audio',
  }) async {
    final trimmedKey = apiKey.trim();
    final bytes = await file.readAsBytes();

    try {
      final startResp = await _dio.post<dynamic>(
        _filesUploadEndpoint,
        data: jsonEncode({
          'file': {'display_name': displayName},
        }),
        options: Options(
          headers: {
            'x-goog-api-key': trimmedKey,
            'X-Goog-Upload-Protocol': 'resumable',
            'X-Goog-Upload-Command': 'start',
            'X-Goog-Upload-Header-Content-Length': bytes.length.toString(),
            'X-Goog-Upload-Header-Content-Type': mimeType,
            'Content-Type': 'application/json',
          },
        ),
      );

      final uploadUrl = startResp.headers.value('x-goog-upload-url');
      if (uploadUrl == null || uploadUrl.isEmpty) {
        throw const AiException(
          'Gagal memulai upload audio ke Gemini Files API (upload URL kosong).',
        );
      }

      final uploadResp = await _dio.post<dynamic>(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(
          headers: {
            'Content-Length': bytes.length.toString(),
            'X-Goog-Upload-Offset': '0',
            'X-Goog-Upload-Command': 'upload, finalize',
            'Content-Type': mimeType,
          },
        ),
      );

      final data = _asMap(uploadResp.data);
      final fileObj = data['file'] is Map
          ? Map<String, dynamic>.from(data['file'] as Map)
          : data;
      final name = (fileObj['name'] ?? '').toString();
      final uri = (fileObj['uri'] ?? '').toString();
      final resolvedMime = (fileObj['mimeType'] ?? mimeType).toString();
      if (uri.isEmpty) {
        throw const AiException(
          'Upload audio selesai tetapi URI file tidak dikembalikan Gemini.',
        );
      }

      if (name.isNotEmpty && fileObj['state'] == 'PROCESSING') {
        await _waitForFileActive(apiKey: trimmedKey, fileName: name);
      }

      return (name: name, uri: uri, mimeType: resolvedMime);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<void> _waitForFileActive({
    required String apiKey,
    required String fileName,
  }) async {
    for (var attempt = 0; attempt < 15; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      try {
        final resp = await _dio.get<dynamic>(
          '$_filesBaseEndpoint/$fileName',
          options: Options(headers: {'x-goog-api-key': apiKey}),
        );
        final map = _asMap(resp.data);
        final state = (map['state'] ?? '').toString().toUpperCase();
        if (state == 'ACTIVE' || state.isEmpty) return;
        if (state == 'FAILED') {
          throw const AiException('Gemini gagal memproses file audio rapat.');
        }
      } catch (e) {
        if (e is AiException) rethrow;
      }
    }
  }

  Future<void> deleteUploadedFile({
    required String apiKey,
    required String fileName,
  }) async {
    if (fileName.trim().isEmpty) return;
    try {
      await _dio.delete<dynamic>(
        '$_filesBaseEndpoint/$fileName',
        options: Options(headers: {'x-goog-api-key': apiKey.trim()}),
      );
    } catch (_) {}
  }

  Future<String> createInteraction({
    required String apiKey,
    required String model,
    required Object input,
    String? systemInstruction,
    Map<String, dynamic>? jsonSchema,
    int? maxOutputTokens,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const AiException(
        'Gemini API Key belum diisi. Buka Pengaturan AI untuk memasukkan API Key dari Google AI Studio.',
      );
    }

    final body = <String, dynamic>{
      'model': model.trim().isEmpty ? GeminiModelOptions.hydrogen : model.trim(),
      'input': input,
      'store': false,
      if (systemInstruction != null && systemInstruction.trim().isNotEmpty)
        'system_instruction': systemInstruction.trim(),
      if (jsonSchema != null)
        'response_format': {
          'type': 'text',
          'mime_type': 'application/json',
          'schema': jsonSchema,
        },
      if (maxOutputTokens != null)
        'generation_config': {
          'max_output_tokens': maxOutputTokens,
        },
    };

    try {
      final resp = await _dio.post<dynamic>(
        _interactionsEndpoint,
        data: jsonEncode(body),
        options: Options(
          headers: {
            'x-goog-api-key': trimmedKey,
            'Content-Type': 'application/json',
            'Api-Revision': '2026-05-20',
          },
        ),
      );
      final map = _asMap(resp.data);
      final text = extractOutputText(map);
      if (text == null || text.trim().isEmpty) {
        throw const AiException(
          'Gemini tidak mengembalikan teks hasil. Coba ulangi beberapa saat lagi.',
        );
      }
      return text;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<String> testConnection({
    required String apiKey,
    required String model,
  }) {
    return createInteraction(
      apiKey: apiKey,
      model: model,
      input: 'Balas singkat tepat 2 kata: Koneksi berhasil.',
      maxOutputTokens: 32,
    );
  }

  static String? extractOutputText(Map<String, dynamic> json) {
    final direct = json['output_text'];
    if (direct is String && direct.isNotEmpty) return direct;

    final outputs = json['outputs'];
    if (outputs is List) {
      final parts = <String>[];
      for (final item in outputs) {
        if (item is Map && item['type'] == 'text' && item['text'] is String) {
          parts.add(item['text'] as String);
        }
      }
      if (parts.isNotEmpty) return parts.join('\n');
    }

    final steps = json['steps'];
    if (steps is List) {
      final trailingTexts = <String>[];
      for (var i = steps.length - 1; i >= 0; i--) {
        final step = steps[i];
        if (step is! Map) continue;
        if (step['type'] != 'model_output') {
          if (trailingTexts.isNotEmpty) break;
          continue;
        }
        final content = step['content'];
        if (content is List) {
          final stepTexts = <String>[];
          for (final part in content) {
            if (part is Map &&
                part['type'] == 'text' &&
                part['text'] is String) {
              stepTexts.add(part['text'] as String);
            }
          }
          if (stepTexts.isNotEmpty) {
            trailingTexts.insert(0, stepTexts.join(''));
          }
        }
      }
      if (trailingTexts.isNotEmpty) return trailingTexts.join('\n');
    }

    return null;
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      final parsed = jsonDecode(data);
      if (parsed is Map) return Map<String, dynamic>.from(parsed);
    }
    throw const AiException('Format respons server Gemini tidak dikenali.');
  }

  AiException _mapDioError(DioException e) {
    final code = e.response?.statusCode;
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return const AiException(
        'Tidak dapat terhubung ke Gemini API. Periksa koneksi internet Anda.',
      );
    }
    if (e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const AiException(
        'Waktu tunggu respons AI habis (timeout). Untuk rekaman sangat panjang, pastikan jaringan stabil.',
      );
    }
    if (code == 400) {
      final msg = _extractErrorMessage(e.response?.data);
      return AiException(
        'Permintaan ke Gemini ditolak (400): ${msg ?? 'Periksa API Key, model, atau format file audio.'}',
        statusCode: 400,
      );
    }
    if (code == 401 || code == 403) {
      return AiException(
        'Gemini API Key tidak valid atau tidak memiliki izin ($code). Periksa ulang di Pengaturan AI.',
        statusCode: code,
      );
    }
    if (code == 429) {
      return const AiException(
        'Kuota Gemini API sedang penuh (429). Tunggu sebentar atau ganti ke Gemini 3.5 Flash-Lite.',
        statusCode: 429,
      );
    }
    final detail =
        _extractErrorMessage(e.response?.data) ?? e.message ?? 'Error tidak diketahui';
    return AiException('Gagal menghubungi Gemini ($code): $detail', statusCode: code);
  }

  String? _extractErrorMessage(dynamic data) {
    try {
      final map = data is String ? jsonDecode(data) : data;
      if (map is Map && map['error'] is Map) {
        return map['error']['message']?.toString();
      }
    } catch (_) {}
    return null;
  }
}
