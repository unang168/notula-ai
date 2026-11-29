import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:path/path.dart' as p;

class NineRouterMomClient {
  NineRouterMomClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 4),
                sendTimeout: const Duration(minutes: 2),
              ),
            );

  final Dio _dio;

  static const String defaultBaseUrl = 'http://192.168.1.10:20128/v1';

  static String normalizeBaseUrl(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return '';
    if (!cleaned.startsWith('http://') && !cleaned.startsWith('https://')) {
      cleaned = 'http://$cleaned';
    }
    while (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    if (cleaned.endsWith('/chat/completions')) {
      cleaned = cleaned.substring(0, cleaned.length - '/chat/completions'.length);
    } else if (cleaned.endsWith('/models')) {
      cleaned = cleaned.substring(0, cleaned.length - '/models'.length);
    }
    while (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    if (!cleaned.endsWith('/v1')) {
      cleaned = '$cleaned/v1';
    }
    return cleaned;
  }

  Future<List<String>> fetchAvailableModels({
    required String baseUrl,
    required String apiKey,
  }) async {
    final base = normalizeBaseUrl(baseUrl);
    if (base.isEmpty) {
      throw const AiException('Base URL 9Router belum diisi.');
    }
    try {
      final resp = await _dio.get<dynamic>(
        '$base/models',
        options: Options(
          headers: {
            if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
          },
        ),
      );
      final data =
          resp.data is String ? jsonDecode(resp.data as String) : resp.data;
      if (data is Map && data['data'] is List) {
        final list = (data['data'] as List)
            .whereType<Map>()
            .map((e) => (e['id'] ?? '').toString().trim())
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        return list;
      }
      return const [];
    } on DioException catch (e) {
      throw _mapDioError(e, base);
    }
  }

  Future<String> transcribeAudio({
    required String baseUrl,
    required String apiKey,
    required File audioFile,
    String sttModel = 'whisper-1',
  }) async {
    final base = normalizeBaseUrl(baseUrl);
    if (base.isEmpty) {
      throw const AiException('Base URL 9Router belum diisi.');
    }
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          audioFile.path,
          filename: p.basename(audioFile.path),
        ),
        'model': sttModel,
        'language': 'id',
      });
      final resp = await _dio.post<dynamic>(
        '$base/audio/transcriptions',
        data: formData,
        options: Options(
          headers: {
            if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
          },
        ),
      );
      final raw = resp.data;
      if (raw is String) {
        try {
          final parsed = jsonDecode(raw);
          if (parsed is Map && parsed['text'] is String) {
            return (parsed['text'] as String).trim();
          }
        } catch (_) {}
        return raw.trim();
      }
      if (raw is Map && raw['text'] is String) {
        return (raw['text'] as String).trim();
      }
      throw const AiException('Endpoint transkripsi tidak mengembalikan teks.');
    } on DioException catch (e) {
      throw _mapDioError(e, base);
    }
  }

  Future<String> createChatCompletion({
    required String baseUrl,
    required String apiKey,
    required String model,
    required String userText,
    String? systemInstruction,
    List<({Uint8List bytes, String mimeType})> images = const [],
    ({Uint8List bytes, String format})? audioAttachment,
    Map<String, dynamic>? jsonSchema,
    int? maxTokens,
  }) async {
    final base = normalizeBaseUrl(baseUrl);
    if (base.isEmpty) {
      throw const AiException(
        'Base URL 9Router belum diisi. Buka Pengaturan AI untuk mengatur server 9Router Anda.',
      );
    }
    final trimmedModel = model.trim();
    if (trimmedModel.isEmpty) {
      throw const AiException(
        'Model 9Router belum dipilih. Muat daftar model di Pengaturan AI.',
      );
    }

    var effectiveSystem = systemInstruction?.trim() ?? '';
    if (jsonSchema != null) {
      final hint =
          'PENTING: Balas HANYA dengan 1 objek JSON valid (tanpa markdown code block, tanpa teks tambahan di luar JSON) mengikuti skema ini: ${jsonEncode(jsonSchema)}';
      effectiveSystem =
          effectiveSystem.isEmpty ? hint : '$effectiveSystem\n\n$hint';
    }

    final Object userContent;
    if (images.isNotEmpty || audioAttachment != null) {
      final parts = <Map<String, dynamic>>[
        {'type': 'text', 'text': userText},
      ];
      if (audioAttachment != null) {
        parts.add({
          'type': 'input_audio',
          'input_audio': {
            'data': base64Encode(audioAttachment.bytes),
            'format': audioAttachment.format,
          },
        });
      }
      for (final img in images) {
        parts.add({
          'type': 'image_url',
          'image_url': {
            'url': 'data:${img.mimeType};base64,${base64Encode(img.bytes)}',
          },
        });
      }
      userContent = parts;
    } else {
      userContent = userText;
    }

    final messages = <Map<String, dynamic>>[
      if (effectiveSystem.isNotEmpty)
        {'role': 'system', 'content': effectiveSystem},
      {'role': 'user', 'content': userContent},
    ];

    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${apiKey.trim()}',
    };

    Future<String> send({required bool withJsonFormat}) async {
      final body = <String, dynamic>{
        'model': trimmedModel,
        'messages': messages,
        'stream': false,
        if (withJsonFormat) 'response_format': {'type': 'json_object'},
        'max_tokens': ?maxTokens,
      };
      final resp = await _dio.post<dynamic>(
        '$base/chat/completions',
        data: jsonEncode(body),
        options: Options(headers: headers),
      );
      final data =
          resp.data is String ? jsonDecode(resp.data as String) : resp.data;
      if (data is Map &&
          data['choices'] is List &&
          (data['choices'] as List).isNotEmpty) {
        final first = (data['choices'] as List).first;
        if (first is Map && first['message'] is Map) {
          final content = first['message']['content'];
          if (content is String && content.trim().isNotEmpty) {
            return content.trim();
          }
          if (content is List) {
            final joined = content
                .whereType<Map>()
                .where((p) => p['type'] == 'text' && p['text'] is String)
                .map((p) => p['text'] as String)
                .join('\n')
                .trim();
            if (joined.isNotEmpty) return joined;
          }
        }
      }
      throw const AiException('Model 9Router tidak mengembalikan teks jawaban.');
    }

    try {
      return await send(withJsonFormat: jsonSchema != null);
    } on DioException catch (e) {
      if (jsonSchema != null && e.response?.statusCode == 400) {
        try {
          return await send(withJsonFormat: false);
        } on DioException catch (e2) {
          throw _mapDioError(e2, base);
        }
      }
      throw _mapDioError(e, base);
    }
  }

  Future<String> testConnection({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) {
    return createChatCompletion(
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      userText: 'Balas singkat tepat 2 kata: Koneksi berhasil.',
      maxTokens: 32,
    );
  }

  AiException _mapDioError(DioException e, String baseUrl) {
    final code = e.response?.statusCode;
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return AiException(
        'Tidak dapat terhubung ke 9Router ($baseUrl). Pastikan server berjalan dan berada di jaringan yang terjangkau.',
      );
    }
    if (code == 401 || code == 403) {
      return AiException(
        'API Key 9Router ditolak ($code). Periksa Pengaturan AI.',
        statusCode: code,
      );
    }
    return AiException(
      'Gagal menghubungi 9Router ($code): ${e.response?.data ?? e.message}',
      statusCode: code,
    );
  }
}
