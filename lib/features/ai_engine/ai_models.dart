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
    this.nineRouterFastModel = '',
    required this.nineRouterAudioMode,
    this.nineRouterSttModel = 'whisper-1',
  });

  final AiProviderType provider;
  final String geminiApiKey;
  final String geminiModel;
  final String nineRouterBaseUrl;
  final String nineRouterApiKey;
  final String nineRouterModel;
  final String nineRouterFastModel;
  final NineRouterAudioMode nineRouterAudioMode;
  final String nineRouterSttModel;

  String get effectiveNineRouterFastModel =>
      nineRouterFastModel.trim().isNotEmpty
          ? nineRouterFastModel.trim()
          : nineRouterModel.trim();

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

class SpeakerContribution {
  const SpeakerContribution({
    required this.speakerLabel,
    this.matchedPersonName = '',
    this.matchedPersonId,
    this.department = '',
    this.matchConfidence = 'LOW', // HIGH | MEDIUM | LOW
    this.voiceCharacteristics = '',
    this.talkSharePercent = 0,
    this.keyPoints = const [],
    this.stancesOrCommitments = '',
  });

  final String speakerLabel;
  final String matchedPersonName;
  final String? matchedPersonId;
  final String department;
  final String matchConfidence;
  final String voiceCharacteristics;
  final int talkSharePercent;
  final List<String> keyPoints;
  final String stancesOrCommitments;

  String get displayName =>
      matchedPersonName.trim().isNotEmpty ? matchedPersonName.trim() : speakerLabel;

  bool get isIdentified => matchedPersonName.trim().isNotEmpty;

  SpeakerContribution copyWith({
    String? speakerLabel,
    String? matchedPersonName,
    String? matchedPersonId,
    String? department,
    String? matchConfidence,
    String? voiceCharacteristics,
    int? talkSharePercent,
    List<String>? keyPoints,
    String? stancesOrCommitments,
  }) {
    return SpeakerContribution(
      speakerLabel: speakerLabel ?? this.speakerLabel,
      matchedPersonName: matchedPersonName ?? this.matchedPersonName,
      matchedPersonId: matchedPersonId ?? this.matchedPersonId,
      department: department ?? this.department,
      matchConfidence: matchConfidence ?? this.matchConfidence,
      voiceCharacteristics: voiceCharacteristics ?? this.voiceCharacteristics,
      talkSharePercent: talkSharePercent ?? this.talkSharePercent,
      keyPoints: keyPoints ?? this.keyPoints,
      stancesOrCommitments: stancesOrCommitments ?? this.stancesOrCommitments,
    );
  }

  Map<String, dynamic> toJson() => {
        'speaker_label': speakerLabel,
        'matched_person_name': matchedPersonName,
        if (matchedPersonId != null) 'matched_person_id': matchedPersonId,
        'department': department,
        'match_confidence': matchConfidence,
        'voice_characteristics': voiceCharacteristics,
        'estimated_talk_share_percent': talkSharePercent,
        'key_points': keyPoints,
        'stances_or_commitments': stancesOrCommitments,
      };

  static SpeakerContribution? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final label = (raw['speaker_label'] ?? raw['speaker'] ?? '').toString().trim();
    final matched =
        (raw['matched_person_name'] ?? raw['person_name'] ?? '').toString().trim();
    if (label.isEmpty && matched.isEmpty) return null;

    final confRaw = (raw['match_confidence'] ?? 'LOW').toString().toUpperCase();
    final conf = const {'HIGH', 'MEDIUM', 'LOW'}.contains(confRaw)
        ? confRaw
        : (matched.isNotEmpty ? 'MEDIUM' : 'LOW');

    final shareRaw = raw['estimated_talk_share_percent'] ?? raw['talk_share_percent'];
    final share = switch (shareRaw) {
      num n => n.round().clamp(0, 100),
      String s => (double.tryParse(s)?.round() ?? 0).clamp(0, 100),
      _ => 0,
    };

    final points = <String>[];
    final rawPoints = raw['key_points'] ?? raw['discussion_points'];
    if (rawPoints is List) {
      for (final p in rawPoints) {
        final t = p.toString().trim();
        if (t.isNotEmpty) points.add(t);
      }
    }

    return SpeakerContribution(
      speakerLabel: label.isNotEmpty ? label : matched,
      matchedPersonName: matched,
      matchedPersonId: raw['matched_person_id']?.toString(),
      department: (raw['department'] ?? '').toString().trim(),
      matchConfidence: conf,
      voiceCharacteristics:
          (raw['voice_characteristics'] ?? '').toString().trim(),
      talkSharePercent: share,
      keyPoints: points,
      stancesOrCommitments:
          (raw['stances_or_commitments'] ?? raw['commitments'] ?? '')
              .toString()
              .trim(),
    );
  }
}

class SpeakerAnalysisResult {
  const SpeakerAnalysisResult({
    required this.estimatedParticipantCount,
    this.detectionNote = '',
    this.speakers = const [],
  });

  final int estimatedParticipantCount;
  final String detectionNote;
  final List<SpeakerContribution> speakers;

  bool get hasData => estimatedParticipantCount > 0 || speakers.isNotEmpty;

  int get effectiveCount => estimatedParticipantCount > 0
      ? estimatedParticipantCount
      : speakers.length;

  Map<String, dynamic> toJson() => {
        'estimated_participant_count': effectiveCount,
        'detection_note': detectionNote,
        'speakers': speakers.map((s) => s.toJson()).toList(),
      };

  String toJsonString() => jsonEncode(toJson());

  static SpeakerAnalysisResult? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final speakers = <SpeakerContribution>[];
    final rawSpeakers = raw['speakers'];
    if (rawSpeakers is List) {
      for (final item in rawSpeakers) {
        final parsed = SpeakerContribution.fromJson(item);
        if (parsed != null) speakers.add(parsed);
      }
    }
    final rawCount = raw['estimated_participant_count'];
    final parsedCount = switch (rawCount) {
      num n => n.round(),
      String s => int.tryParse(s) ?? 0,
      _ => 0,
    };
    final count = parsedCount > 0 ? parsedCount : speakers.length;
    final note = (raw['detection_note'] ?? '').toString().trim();
    if (count == 0 && speakers.isEmpty && note.isEmpty) return null;
    return SpeakerAnalysisResult(
      estimatedParticipantCount: count,
      detectionNote: note,
      speakers: speakers,
    );
  }

  static SpeakerAnalysisResult? tryParseJsonString(String raw) {
    if (raw.trim().isEmpty) return null;
    try {
      return fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }
}

class DetailedRevisionItem {
  const DetailedRevisionItem({
    required this.topic,
    this.itemRef = '',
    this.beforeState = '',
    required this.afterState,
    this.notes = '',
    this.picName = '',
    this.isPrivate = false,
  });

  final String topic;
  final String itemRef;
  final String beforeState;
  final String afterState;
  final String notes;
  final String picName;
  final bool isPrivate;

  String get displayHeader {
    final t = topic.trim();
    final r = itemRef.trim();
    if (t.isNotEmpty && r.isNotEmpty) return '$t — $r';
    return t.isNotEmpty ? t : (r.isNotEmpty ? r : 'Revisi');
  }

  DetailedRevisionItem copyWith({
    String? topic,
    String? itemRef,
    String? beforeState,
    String? afterState,
    String? notes,
    String? picName,
    bool? isPrivate,
  }) {
    return DetailedRevisionItem(
      topic: topic ?? this.topic,
      itemRef: itemRef ?? this.itemRef,
      beforeState: beforeState ?? this.beforeState,
      afterState: afterState ?? this.afterState,
      notes: notes ?? this.notes,
      picName: picName ?? this.picName,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  Map<String, dynamic> toJson() => {
        'topic': topic.trim(),
        'item_ref': itemRef.trim(),
        'before_state': beforeState.trim(),
        'after_state': afterState.trim(),
        'notes': notes.trim(),
        'pic_name': picName.trim(),
        'is_private': isPrivate,
      };

  static DetailedRevisionItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final after =
        (raw['after_state'] ?? raw['after'] ?? raw['change_to'] ?? raw['detail'] ?? '')
            .toString()
            .trim();
    final topic =
        (raw['topic'] ?? raw['object'] ?? raw['target'] ?? raw['subject'] ?? '')
            .toString()
            .trim();
    if (after.isEmpty && topic.isEmpty) return null;
    return DetailedRevisionItem(
      topic: topic.isNotEmpty ? topic : 'Perubahan Umum',
      itemRef: (raw['item_ref'] ?? raw['item'] ?? raw['section'] ?? raw['number'] ?? '')
          .toString()
          .trim(),
      beforeState:
          (raw['before_state'] ?? raw['before'] ?? raw['from'] ?? '')
              .toString()
              .trim(),
      afterState: after.isNotEmpty ? after : topic,
      notes: (raw['notes'] ?? raw['reason'] ?? raw['remarks'] ?? '')
          .toString()
          .trim(),
      picName: (raw['pic_name'] ?? raw['pic'] ?? '').toString().trim(),
      isPrivate: raw['is_private'] == true,
    );
  }

  static List<DetailedRevisionItem> parseList(dynamic raw) {
    if (raw is! List) return const [];
    final items = <DetailedRevisionItem>[];
    for (final entry in raw) {
      final parsed = fromJson(entry);
      if (parsed != null) items.add(parsed);
    }
    return items;
  }

  static List<DetailedRevisionItem> parseJsonString(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      return parseList(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }

  static String encodeJsonString(List<DetailedRevisionItem> items) {
    return jsonEncode(items.map((e) => e.toJson()).toList());
  }
}

class ExtractedMomResult {
  const ExtractedMomResult({
    required this.suggestedTitle,
    required this.meetingCategory,
    required this.executiveSummary,
    required this.decisions,
    this.detailedRevisions = const [],
    required this.actionItems,
    required this.risksAndBlockers,
    required this.parkingLot,
    required this.transcriptClean,
    this.speakerAnalysis,
  });

  final String suggestedTitle;
  final String meetingCategory;
  final String executiveSummary;
  final List<ExtractedDecision> decisions;
  final List<DetailedRevisionItem> detailedRevisions;
  final List<ExtractedActionItem> actionItems;
  final List<String> risksAndBlockers;
  final List<String> parkingLot;
  final String transcriptClean;
  final SpeakerAnalysisResult? speakerAnalysis;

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

    final speakerAnalysis = SpeakerAnalysisResult.fromJson(
      jsonMap['speaker_analysis'],
    );
    final detailedRevisions = DetailedRevisionItem.parseList(
      jsonMap['detailed_revisions'] ??
          jsonMap['revisions'] ??
          jsonMap['change_details'],
    );

    return ExtractedMomResult(
      suggestedTitle: title.isEmpty ? fallbackTitle : title,
      meetingCategory: category,
      executiveSummary: summary,
      decisions: decisions,
      detailedRevisions: detailedRevisions,
      actionItems: actions,
      risksAndBlockers: readStrings(
        jsonMap['risks_and_blockers'] ?? jsonMap['risks'],
      ),
      parkingLot: readStrings(jsonMap['parking_lot']),
      transcriptClean: transcript,
      speakerAnalysis: speakerAnalysis,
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
      'speaker_analysis': {
        'type': 'object',
        'properties': {
          'estimated_participant_count': {'type': 'integer'},
          'detection_note': {'type': 'string'},
          'speakers': {
            'type': 'array',
            'items': {
              'type': 'object',
              'properties': {
                'speaker_label': {'type': 'string'},
                'matched_person_name': {'type': 'string'},
                'department': {'type': 'string'},
                'match_confidence': {
                  'type': 'string',
                  'enum': ['HIGH', 'MEDIUM', 'LOW'],
                },
                'voice_characteristics': {'type': 'string'},
                'estimated_talk_share_percent': {'type': 'integer'},
                'key_points': {
                  'type': 'array',
                  'items': {'type': 'string'},
                },
                'stances_or_commitments': {'type': 'string'},
              },
              'required': [
                'speaker_label',
                'estimated_talk_share_percent',
                'key_points',
              ],
            },
          },
        },
        'required': ['estimated_participant_count', 'speakers'],
      },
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
      'detailed_revisions': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string'},
            'item_ref': {'type': 'string'},
            'before_state': {'type': 'string'},
            'after_state': {'type': 'string'},
            'notes': {'type': 'string'},
            'pic_name': {'type': 'string'},
          },
          'required': ['topic', 'after_state'],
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
      'speaker_analysis',
      'key_decisions',
      'action_items',
    ],
  };
}
