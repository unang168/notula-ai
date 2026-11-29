import 'dart:convert';

class AiException implements Exception {
  const AiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

enum AiProviderType {
  gemini,
  nineRouter,
}

enum NineRouterAudioMode {
  auto,
  directAudio,
  whisperThenLlm,
}

class AiConfig {
  const AiConfig({
    required this.provider,
    required this.geminiApiKey,
    required this.geminiModel,
    required this.nineRouterBaseUrl,
    required this.nineRouterApiKey,
    required this.nineRouterModel,
    required this.nineRouterAudioMode,
    this.nineRouterSttModel = 'whisper-1',
  });

  final AiProviderType provider;
  final String geminiApiKey;
  final String geminiModel;
  final String nineRouterBaseUrl;
  final String nineRouterApiKey;
  final String nineRouterModel;
  final NineRouterAudioMode nineRouterAudioMode;
  final String nineRouterSttModel;

  bool get isConfigured {
    if (provider == AiProviderType.gemini) {
      return geminiApiKey.trim().isNotEmpty;
    }
    return nineRouterBaseUrl.trim().isNotEmpty &&
        nineRouterModel.trim().isNotEmpty;
  }

  String get activeModelLabel {
    if (provider == AiProviderType.gemini) {
      return 'Gemini ($geminiModel)';
    }
    return '9Router ($nineRouterModel)';
  }
}

class ExtractedDecision {
  const ExtractedDecision({
    required this.content,
    this.timestampHint = '',
  });

  final String content;
  final String timestampHint;
}

class ExtractedActionItem {
  const ExtractedActionItem({
    required this.title,
    this.detail = '',
    this.picName = '',
    this.department = '',
    this.dueDateIso,
    this.dueDateSourceQuote = '',
    this.priority = 'MEDIUM',
    this.isMyTask = false,
  });

  final String title;
  final String detail;
  final String picName;
  final String department;
  final String? dueDateIso;
  final String dueDateSourceQuote;
  final String priority;
  final bool isMyTask;

  DateTime? get parsedDueDate {
    if (dueDateIso == null || dueDateIso!.trim().isEmpty) return null;
    final clean = dueDateIso!.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(clean);
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }
}

class ExtractedMomResult {
  const ExtractedMomResult({
    required this.suggestedTitle,
    required this.meetingCategory,
    required this.executiveSummary,
    required this.decisions,
    required this.actionItems,
    required this.risksAndBlockers,
    required this.parkingLot,
    required this.transcriptClean,
  });

  final String suggestedTitle;
  final String meetingCategory;
  final String executiveSummary;
  final List<ExtractedDecision> decisions;
  final List<ExtractedActionItem> actionItems;
  final List<String> risksAndBlockers;
  final List<String> parkingLot;
  final String transcriptClean;

  static ExtractedMomResult parseFromModelText(
    String rawText, {
    String fallbackTitle = 'Ringkasan Rapat',
    String fallbackCategory = 'CROSS_DEPT',
  }) {
    final jsonMap = _extractJsonMap(rawText);

    final title = (jsonMap['suggested_title'] ?? jsonMap['title'] ?? '')
        .toString()
        .trim();
    final categoryRaw =
        (jsonMap['meeting_category'] ?? fallbackCategory).toString().toUpperCase();
    final category = const {'BOD', 'CROSS_DEPT', 'INTERNAL', 'ONE_ON_ONE'}
            .contains(categoryRaw)
        ? categoryRaw
        : fallbackCategory;
    final summary =
        (jsonMap['executive_summary'] ?? jsonMap['summary'] ?? '')
            .toString()
            .trim();
    final transcript =
        (jsonMap['transcript_clean'] ?? jsonMap['transcript'] ?? '')
            .toString()
            .trim();

    final decisions = <ExtractedDecision>[];
    final rawDecisions = jsonMap['key_decisions'] ?? jsonMap['decisions'];
    if (rawDecisions is List) {
      for (final item in rawDecisions) {
        if (item is String && item.trim().isNotEmpty) {
          decisions.add(ExtractedDecision(content: item.trim()));
        } else if (item is Map) {
          final content = (item['content'] ?? item['decision'] ?? '')
              .toString()
              .trim();
          if (content.isNotEmpty) {
            decisions.add(
              ExtractedDecision(
                content: content,
                timestampHint:
                    (item['timestamp_hint'] ?? item['timestamp'] ?? '')
                        .toString()
                        .trim(),
              ),
            );
          }
        }
      }
    }

    final actions = <ExtractedActionItem>[];
    final rawActions = jsonMap['action_items'] ?? jsonMap['actions'];
    if (rawActions is List) {
      for (final item in rawActions) {
        if (item is! Map) continue;
        final aTitle =
            (item['title'] ?? item['task'] ?? '').toString().trim();
        if (aTitle.isEmpty) continue;
        final prioRaw = (item['priority'] ?? 'MEDIUM').toString().toUpperCase();
        final prio = const {'HIGH', 'MEDIUM', 'LOW'}.contains(prioRaw)
            ? prioRaw
            : 'MEDIUM';
        final dueRaw = item['due_date_iso'] ?? item['due_date'];
        actions.add(
          ExtractedActionItem(
            title: aTitle,
            detail: (item['detail'] ?? item['notes'] ?? '').toString().trim(),
            picName: (item['pic_name'] ?? item['pic'] ?? '').toString().trim(),
            department: (item['department'] ?? '').toString().trim(),
            dueDateIso: dueRaw?.toString().trim(),
            dueDateSourceQuote:
                (item['due_date_source_quote'] ?? '').toString().trim(),
            priority: prio,
            isMyTask: item['is_my_task'] == true,
          ),
        );
      }
    }

    List<String> readStrings(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return ExtractedMomResult(
      suggestedTitle: title.isEmpty ? fallbackTitle : title,
      meetingCategory: category,
      executiveSummary: summary,
      decisions: decisions,
      actionItems: actions,
      risksAndBlockers: readStrings(
        jsonMap['risks_and_blockers'] ?? jsonMap['risks'],
      ),
      parkingLot: readStrings(jsonMap['parking_lot']),
      transcriptClean: transcript,
    );
  }

  static Map<String, dynamic> _extractJsonMap(String rawText) {
    var cleaned = rawText.trim();
    final fenceMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)```', multiLine: true)
            .firstMatch(cleaned);
    if (fenceMatch != null) {
      cleaned = fenceMatch.group(1)!.trim();
    }
    final firstBrace = cleaned.indexOf('{');
    final lastBrace = cleaned.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace > firstBrace) {
      cleaned = cleaned.substring(firstBrace, lastBrace + 1);
    }
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const AiException('Respons AI tidak berbentuk objek JSON MOM.');
    } catch (e) {
      throw AiException(
        'Gagal membaca struktur JSON dari respons AI. Coba proses ulang atau ganti model AI.\nDetail: $e',
      );
    }
  }
}

class MomJsonSchemas {
  MomJsonSchemas._();

  static const Map<String, dynamic> momExtractionSchema = {
    'type': 'object',
    'properties': {
      'suggested_title': {'type': 'string'},
      'meeting_category': {
        'type': 'string',
        'enum': ['BOD', 'CROSS_DEPT', 'INTERNAL', 'ONE_ON_ONE'],
      },
      'executive_summary': {'type': 'string'},
      'key_decisions': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'content': {'type': 'string'},
            'timestamp_hint': {'type': 'string'},
          },
          'required': ['content'],
        },
      },
      'action_items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'title': {'type': 'string'},
            'detail': {'type': 'string'},
            'pic_name': {'type': 'string'},
            'department': {'type': 'string'},
            'due_date_iso': {'type': 'string'},
            'due_date_source_quote': {'type': 'string'},
            'priority': {
              'type': 'string',
              'enum': ['HIGH', 'MEDIUM', 'LOW'],
            },
            'is_my_task': {'type': 'boolean'},
          },
          'required': ['title', 'pic_name', 'priority', 'is_my_task'],
        },
      },
      'risks_and_blockers': {
        'type': 'array',
        'items': {'type': 'string'},
      },
      'parking_lot': {
        'type': 'array',
        'items': {'type': 'string'},
      },
      'transcript_clean': {'type': 'string'},
    },
    'required': [
      'suggested_title',
      'executive_summary',
      'key_decisions',
      'action_items',
    ],
  };
}
