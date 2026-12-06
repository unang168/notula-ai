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
      throw _mapDioError(e, base, endpointPath: '/models');
    }
  }

  Future<String> transcribeAudio({
    required String baseUrl,
    required String apiKey,
    required File audioFile,
    String sttModel = 'whisper-1',
    String mimeType = 'audio/mp4',
  }) async {
    final base = normalizeBaseUrl(baseUrl);
    if (base.isEmpty) {
      throw const AiException('Base URL 9Router belum diisi.');
    }
    final cleanStt = sttModel.trim().isEmpty ? 'whisper-1' : sttModel.trim();
    final safeMime = mimeType == 'audio/m4a' ? 'audio/mp4' : mimeType;

    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          audioFile.path,
          filename: p.basename(audioFile.path),
          contentType: DioMediaType.parse(safeMime),
        ),
        'model': cleanStt,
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
      throw _mapDioError(e, base, endpointPath: '/audio/transcriptions');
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
    List<({Uint8List bytes, String format, String label})> audioAttachments =
        const [],
    Map<String, dynamic>? jsonSchema,
    int? maxTokens,
    String? reasoningEffort,
    Duration? receiveTimeout,
    CancelToken? cancelToken,
    void Function(String partialText)? onPartialText,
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

    final allAudios = <({Uint8List bytes, String format, String label})>[
      if (audioAttachment != null)
        (
          bytes: audioAttachment.bytes,
          format: audioAttachment.format,
          label: '',
        ),
      ...audioAttachments,
    ];

    final Object userContent;
    if (images.isNotEmpty || allAudios.isNotEmpty) {
      final parts = <Map<String, dynamic>>[
        {'type': 'text', 'text': userText},
      ];
      for (var i = 0; i < allAudios.length; i++) {
        final aud = allAudios[i];
        if (aud.label.trim().isNotEmpty) {
          parts.add({'type': 'text', 'text': aud.label.trim()});
        }
        parts.add({
          'type': 'input_audio',
          'input_audio': {
            'data': base64Encode(aud.bytes),
            'format': aud.format,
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

    Future<String> send({
      required bool withJsonFormat,
      required bool useStream,
      required bool withReasoningEffort,
    }) async {
      final body = <String, dynamic>{
        'model': trimmedModel,
        'messages': messages,
        'stream': useStream,
        if (withJsonFormat) 'response_format': {'type': 'json_object'},
        if (withReasoningEffort &&
            reasoningEffort != null &&
            reasoningEffort.trim().isNotEmpty)
          'reasoning_effort': reasoningEffort.trim(),
        'max_tokens': ?maxTokens,
      };

      if (useStream) {
        final resp = await _dio.post<ResponseBody>(
          '$base/chat/completions',
          data: jsonEncode(body),
          cancelToken: cancelToken,
          options: Options(
            headers: {
              ...headers,
              'Accept': 'text/event-stream, application/json',
            },
            responseType: ResponseType.stream,
            receiveTimeout: receiveTimeout,
          ),
        );
        final bodyStream = resp.data;
        if (bodyStream == null) {
          throw const AiException('9Router tidak mengembalikan aliran respons.');
        }
        final text = await _readStreamIncrementally(
          bodyStream.stream,
          onPartialText: onPartialText,
        );
        if (text == null || text.trim().isEmpty) {
          throw const AiException(
            'Model 9Router tidak mengembalikan teks jawaban.',
          );
        }
        return text;
      }

      final resp = await _dio.post<dynamic>(
        '$base/chat/completions',
        data: jsonEncode(body),
        cancelToken: cancelToken,
        options: Options(
          headers: headers,
          receiveTimeout: receiveTimeout,
        ),
      );
      final data =
          resp.data is String ? jsonDecode(resp.data as String) : resp.data;
      final text = data is Map ? extractCompletionText(Map<String, dynamic>.from(data)) : null;
      if (text != null && text.trim().isNotEmpty) {
        onPartialText?.call(text.trim());
        return text.trim();
      }
      throw const AiException('Model 9Router tidak mengembalikan teks jawaban.');
    }

    // Prefer SSE streaming so reverse proxies & mobile NATs don't time out during audio/vision.
    var useJsonFormat = jsonSchema != null;
    var useStream = true;
    var useReasoningEffort =
        reasoningEffort != null && reasoningEffort.trim().isNotEmpty;

    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        return await send(
          withJsonFormat: useJsonFormat,
          useStream: useStream,
          withReasoningEffort: useReasoningEffort,
        );
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) {
          throw const AiException('Permintaan AI dibatalkan.');
        }
        final code = e.response?.statusCode;
        if (code == 400 && (useReasoningEffort || useJsonFormat || useStream)) {
          if (useReasoningEffort) {
            useReasoningEffort = false;
            continue;
          }
          if (useJsonFormat) {
            useJsonFormat = false;
            continue;
          }
          if (useStream) {
            useStream = false;
            continue;
          }
        }
        throw _mapDioError(e, base, endpointPath: '/chat/completions');
      } on AiException {
        if (attempt == 0 && useStream) {
          useStream = false;
          continue;
        }
        rethrow;
      }
    }

    throw const AiException('Model 9Router tidak mengembalikan teks jawaban.');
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
      maxTokens: 64,
      reasoningEffort: 'none',
      receiveTimeout: const Duration(seconds: 25),
    );
  }

  static Future<String?> _readStreamIncrementally(
    Stream<Uint8List> stream, {
    void Function(String partialText)? onPartialText,
  }) async {
    final rawAll = StringBuffer();
    final contentBuf = StringBuffer();
    var lineCarry = '';

    void processLine(String rawLine) {
      final clean = rawLine.trim();
      if (!clean.startsWith('data:')) return;
      final payload = clean.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') return;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map && decoded['choices'] is List) {
          final choices = decoded['choices'] as List;
          if (choices.isEmpty) return;
          final first = choices.first;
          if (first is Map) {
            String? piece;
            final delta = first['delta'];
            if (delta is Map && delta['content'] is String) {
              piece = delta['content'] as String;
            } else if (first['message'] is Map &&
                first['message']['content'] is String) {
              piece = first['message']['content'] as String;
            }
            if (piece != null && piece.isNotEmpty) {
              contentBuf.write(piece);
              if (onPartialText != null) {
                final cleaned = stripThinkBlocks(contentBuf.toString());
                if (cleaned.isNotEmpty) {
                  onPartialText(cleaned);
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    await for (final chunk in stream) {
      final decoded = utf8.decode(chunk, allowMalformed: true);
      rawAll.write(decoded);
      lineCarry += decoded;
      while (true) {
        final nl = lineCarry.indexOf('\n');
        if (nl == -1) break;
        final line = lineCarry.substring(0, nl);
        lineCarry = lineCarry.substring(nl + 1);
        processLine(line);
      }
    }
    if (lineCarry.isNotEmpty) {
      processLine(lineCarry);
    }

    final streamed = stripThinkBlocks(contentBuf.toString());
    if (streamed.isNotEmpty) return streamed;
    return extractFromStreamOrJson(rawAll.toString());
  }

  static String? extractFromStreamOrJson(String rawBody) {
    final trimmed = rawBody.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          return extractCompletionText(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }

    final buffer = StringBuffer();
    for (final line in const LineSplitter().convert(trimmed)) {
      final clean = line.trim();
      if (!clean.startsWith('data:')) continue;
      final payload = clean.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map && decoded['choices'] is List) {
          final choices = decoded['choices'] as List;
          if (choices.isEmpty) continue;
          final first = choices.first;
          if (first is Map) {
            final delta = first['delta'];
            if (delta is Map && delta['content'] is String) {
              buffer.write(delta['content'] as String);
            } else if (first['message'] is Map &&
                first['message']['content'] is String) {
              buffer.write(first['message']['content'] as String);
            }
          }
        }
      } catch (_) {}
    }

    final result = stripThinkBlocks(buffer.toString());
    return result.isEmpty ? null : result;
  }

  static String? extractCompletionText(Map<String, dynamic> data) {
    if (data['choices'] is List && (data['choices'] as List).isNotEmpty) {
      final first = (data['choices'] as List).first;
      if (first is Map && first['message'] is Map) {
        final content = first['message']['content'];
        if (content is String && content.trim().isNotEmpty) {
          return stripThinkBlocks(content);
        }
        if (content is List) {
          final joined = content
              .whereType<Map>()
              .where((p) => p['text'] is String)
              .map((p) => p['text'] as String)
              .join('\n')
              .trim();
          if (joined.isNotEmpty) return stripThinkBlocks(joined);
        }
      }
      if (first is Map && first['text'] is String) {
        return stripThinkBlocks(first['text'] as String);
      }
    }
    return null;
  }

  static String stripThinkBlocks(String raw) {
    return raw
        .replaceAll(
          RegExp(r'<think>[\s\S]*?</think>', caseSensitive: false),
          '',
        )
        .trim();
  }

  String _extractServerDetail(dynamic respData) {
    try {
      dynamic decoded = respData;
      if (respData is ResponseBody) return '';
      if (respData is String && respData.trim().isNotEmpty) {
        try {
          decoded = jsonDecode(respData);
        } catch (_) {
          final snippet = respData.trim().replaceAll(RegExp(r'\s+'), ' ');
          return snippet.length > 180 ? '${snippet.substring(0, 180)}...' : snippet;
        }
      }
      if (decoded is Map) {
        if (decoded['error'] is Map && decoded['error']['message'] != null) {
          return decoded['error']['message'].toString().trim();
        }
        if (decoded['error'] is String) {
          return (decoded['error'] as String).trim();
        }
        if (decoded['message'] is String) {
          return (decoded['message'] as String).trim();
        }
        if (decoded['detail'] is String) {
          return (decoded['detail'] as String).trim();
        }
      }
    } catch (_) {}
    return '';
  }

  AiException _mapDioError(
    DioException e,
    String baseUrl, {
    required String endpointPath,
  }) {
    final code = e.response?.statusCode;
    final detail = _extractServerDetail(e.response?.data);
    final detailSuffix = detail.isNotEmpty ? '\nDetail server: $detail' : '';

    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return AiException(
        'Tidak dapat terhubung ke 9Router ($baseUrl). Pastikan server menyala dan berada di jaringan yang terjangkau.',
      );
    }
    if (e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const AiException(
        'Waktu tunggu respons 9Router habis (timeout). Coba model lebih cepat atau audio lebih singkat.',
      );
    }
    if (code == 401 || code == 403) {
      if (endpointPath == '/audio/transcriptions') {
        return AiException(
          'Endpoint STT 9Router ($endpointPath) ditolak (HTTP $code). Kemungkinan server 9Router Anda belum mengaktifkan provider Whisper/STT.$detailSuffix\n\nSaran: Gunakan mode Audio "Otomatis" / "Langsung (input_audio)" dengan model multimodal (mis. Gemini) atau gunakan Gemini API Key langsung.',
          statusCode: code,
        );
      }
      return AiException(
        'Permintaan ke 9Router ($endpointPath) ditolak (HTTP $code). Periksa API Key, izin model/combo, atau akun provider di dashboard 9Router.$detailSuffix',
        statusCode: code,
      );
    }
    if (code == 404) {
      return AiException(
        'Endpoint atau model tidak ditemukan di 9Router ($endpointPath, HTTP 404).$detailSuffix',
        statusCode: 404,
      );
    }
    if (code == 429) {
      return AiException(
        'Kuota provider di 9Router sedang penuh (HTTP 429). Coba Combo fallback atau tunggu sebentar.$detailSuffix',
        statusCode: 429,
      );
    }
    return AiException(
      'Gagal menghubungi 9Router ($endpointPath, HTTP $code).$detailSuffix',
      statusCode: code,
    );
  }
}
