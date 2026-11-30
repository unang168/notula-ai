import 'package:flutter_test/flutter_test.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/notifications/action_notification_service.dart';
import 'package:notula_ai/core/security/backup_crypto_service.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/nine_router_mom_client.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';

void main() {
  group('ExtractedMomResult JSON parsing', () {
    test('parses markdown-fenced JSON MOM cleanly', () {
      const raw = '''
```json
{
  "suggested_title": "Rapat BOD Evaluasi Q4",
  "meeting_category": "BOD",
  "executive_summary": "BOD menyetujui efisiensi capex server dan percepatan ekspansi cabang.",
  "key_decisions": [
    {"content": "Plafon anggaran server Rp 180 juta disetujui.", "timestamp_hint": "00:12:40"}
  ],
  "action_items": [
    {
      "title": "Kirim revisi RAB server",
      "detail": "Bandingkan minimal 3 vendor",
      "pic_name": "Budi Santoso",
      "department": "IT",
      "due_date_iso": "2026-12-04",
      "priority": "HIGH",
      "is_my_task": false
    }
  ],
  "speaker_analysis": {
    "estimated_participant_count": 3,
    "detection_note": "Terdeteksi 3 suara berbeda",
    "speakers": [
      {
        "speaker_label": "Pembicara 1",
        "matched_person_name": "Budi Santoso",
        "department": "IT",
        "match_confidence": "HIGH",
        "voice_characteristics": "Suara pria membahas RAB server",
        "estimated_talk_share_percent": 45,
        "key_points": ["Mengajukan anggaran server Rp 180 juta"],
        "stances_or_commitments": "Kirim revisi RAB hari Jumat"
      },
      {
        "speaker_label": "Pembicara 2",
        "matched_person_name": "",
        "department": "",
        "match_confidence": "LOW",
        "voice_characteristics": "Suara wanita membahas arus kas",
        "estimated_talk_share_percent": 55,
        "key_points": ["Meminta perbandingan 3 vendor"],
        "stances_or_commitments": "Review setelah RAB diterima"
      }
    ]
  },
  "risks_and_blockers": ["Lead time unit vendor 3 minggu"],
  "parking_lot": ["Skema lembur 2027"],
  "transcript_clean": "Ringkasan kronologis rapat."
}
```
''';
      final parsed = ExtractedMomResult.parseFromModelText(raw);
      expect(parsed.suggestedTitle, 'Rapat BOD Evaluasi Q4');
      expect(parsed.meetingCategory, 'BOD');
      expect(parsed.decisions.length, 1);
      expect(parsed.actionItems.length, 1);
      expect(parsed.actionItems.first.picName, 'Budi Santoso');
      expect(parsed.actionItems.first.parsedDueDate, DateTime(2026, 12, 4));
      expect(parsed.risksAndBlockers.first, contains('vendor'));
      expect(parsed.parkingLot.first, contains('lembur'));
      expect(parsed.speakerAnalysis, isNotNull);
      expect(parsed.speakerAnalysis!.effectiveCount, 3);
      expect(parsed.speakerAnalysis!.speakers.length, 2);
      expect(parsed.speakerAnalysis!.speakers.first.displayName, 'Budi Santoso');
      expect(parsed.speakerAnalysis!.speakers.last.displayName, 'Pembicara 2');
      expect(parsed.speakerAnalysis!.speakers.last.isIdentified, isFalse);
    });
  });

  group('ActionNotificationPlanner', () {
    test('schedules H-2, H-1, Hari-H for open actions and ignores completed ones', () {
      final now = DateTime(2026, 11, 28, 7, 0);
      final meeting = MeetingsTableData(
        id: 'm1',
        momCode: 'MOM/2026/11/001',
        title: 'Rapat BOD',
        heldAt: now,
        location: 'Ruang BOD',
        captureMode: 'LIVE',
        templateType: 'BOD',
        executiveSummary: '',
        risksJson: '[]',
        parkingLotJson: '[]',
        internalNotes: '',
        transcriptText: '',
        detectedSpeakerCount: 0,
        speakerAnalysisJson: '',
        lastPdfPath: '',
        lastPdfLetterheadVersion: 0,
        status: 'FINAL',
        isConfidential: true,
        createdAt: now,
        updatedAt: now,
      );

      final openAction = ActionItemWithContext(
        meeting: meeting,
        action: ActionItemsTableData(
          id: 'a1',
          meetingId: 'm1',
          picFallbackName: 'Budi',
          department: 'IT',
          title: 'Kirim RAB Server',
          detail: '',
          dueDate: DateTime(2026, 12, 2),
          priority: 'HIGH',
          status: 'OPEN',
          isMyTask: false,
          isPrivate: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final doneAction = ActionItemWithContext(
        meeting: meeting,
        action: ActionItemsTableData(
          id: 'a2',
          meetingId: 'm1',
          picFallbackName: 'Sari',
          department: 'Finance',
          title: 'Rekonsiliasi Kas',
          detail: '',
          dueDate: DateTime(2026, 12, 2),
          priority: 'MEDIUM',
          status: 'DONE',
          isMyTask: false,
          isPrivate: false,
          createdAt: now,
          updatedAt: now,
        ),
      );

      final planned = ActionNotificationPlanner.planReminders(
        actions: [openAction, doneAction],
        now: now,
        reminderHour: 8,
        morningBriefEnabled: false,
      );

      expect(planned.length, 3);
      expect(planned.every((r) => r.actionId == 'a1'), isTrue);
      expect(
        planned.map((r) => r.kind).toList(),
        [
          ActionReminderKind.twoDaysBefore,
          ActionReminderKind.oneDayBefore,
          ActionReminderKind.dueToday,
        ],
      );
    });
  });

  group('MomExportService privacy filter', () {
    test('never leaks private decisions, private actions, or internal notes to WhatsApp text', () {
      final now = DateTime(2026, 11, 28, 10, 0);
      final meeting = MeetingsTableData(
        id: 'm1',
        momCode: 'MOM/2026/11/001',
        title: 'BOD Review',
        heldAt: now,
        location: 'Lt. 5',
        captureMode: 'DEBRIEF',
        templateType: 'BOD',
        executiveSummary: 'Ringkasan publik.',
        risksJson: '[]',
        parkingLotJson: '[]',
        internalNotes: 'RAHASIA PRIBADI MANAGER',
        transcriptText: '',
        detectedSpeakerCount: 2,
        speakerAnalysisJson:
            '{"estimated_participant_count":2,"speakers":[{"speaker_label":"Pembicara 1","matched_person_name":"Andi","department":"Ops","estimated_talk_share_percent":60,"key_points":["Fokus percepatan gudang"]}]}',
        lastPdfPath: '',
        lastPdfLetterheadVersion: 0,
        status: 'FINAL',
        isConfidential: true,
        createdAt: now,
        updatedAt: now,
      );
      final bundle = MeetingDetailBundle(
        meeting: meeting,
        participants: const [],
        media: const [],
        bookmarks: const [],
        decisions: [
          DecisionsTableData(
            id: 'd1',
            meetingId: 'm1',
            content: 'Keputusan publik disetujui',
            timestampHint: '',
            isPrivate: false,
            sortOrder: 0,
            createdAt: now,
          ),
          DecisionsTableData(
            id: 'd2',
            meetingId: 'm1',
            content: 'KEPUTUSAN PRIVAT JANGAN SHARE',
            timestampHint: '',
            isPrivate: true,
            sortOrder: 1,
            createdAt: now,
          ),
        ],
        actions: [
          ActionItemWithContext(
            meeting: meeting,
            action: ActionItemsTableData(
              id: 'a1',
              meetingId: 'm1',
              picFallbackName: 'Andi',
              department: 'Ops',
              title: 'Tugas publik',
              detail: '',
              priority: 'HIGH',
              status: 'OPEN',
              isMyTask: false,
              isPrivate: false,
              createdAt: now,
              updatedAt: now,
            ),
          ),
          ActionItemWithContext(
            meeting: meeting,
            action: ActionItemsTableData(
              id: 'a2',
              meetingId: 'm1',
              picFallbackName: 'Saya',
              department: 'Ops',
              title: 'TUGAS PRIVAT JANGAN SHARE',
              detail: '',
              priority: 'LOW',
              status: 'OPEN',
              isMyTask: true,
              isPrivate: true,
              createdAt: now,
              updatedAt: now,
            ),
          ),
        ],
      );

      final waText = MomExportService.formatForWhatsApp(bundle);
      expect(waText, contains('Keputusan publik disetujui'));
      expect(waText, contains('Tugas publik'));
      expect(waText, contains('2 orang'));
      expect(waText, contains('Fokus percepatan gudang'));
      expect(waText, isNot(contains('KEPUTUSAN PRIVAT')));
      expect(waText, isNot(contains('TUGAS PRIVAT')));
      expect(waText, isNot(contains('RAHASIA PRIBADI')));

      final perSpeakerText = MomExportService.formatForWhatsApp(
        bundle,
        mode: WhatsAppMomFormat.perSpeaker,
      );
      expect(perSpeakerText, contains('PEMBAHASAN PER PESERTA (2 Suara)'));
      expect(perSpeakerText, contains('Andi (Ops)'));
    });
  });

  group('Utilities & Encrypted Backup', () {
    test('normalizes Indonesian WA phone numbers and 9Router URLs', () {
      expect(AppFormatters.normalizeWaPhone('0812-3456-7890'), '6281234567890');
      expect(AppFormatters.normalizeWaPhone('+62 811 2233'), '628112233');
      expect(
        NineRouterMomClient.normalizeBaseUrl('192.168.1.10:20128/'),
        'http://192.168.1.10:20128/v1',
      );
      expect(
        NineRouterMomClient.normalizeBaseUrl(
          'https://ai.kantor.co.id/v1/chat/completions',
        ),
        'https://ai.kantor.co.id/v1',
      );
    });

    test('parses 9Router SSE stream and strips <think> blocks cleanly', () {
      const sse = '''
data: {"choices":[{"delta":{"content":"<think>reasoning</think>"}}]}
data: {"choices":[{"delta":{"content":"{\\"suggested_title\\": \\"Rapat BOD\\"}"}}]}
data: [DONE]
''';
      final extracted = NineRouterMomClient.extractFromStreamOrJson(sse);
      expect(extracted, '{"suggested_title": "Rapat BOD"}');
    });

    test('AES-256-GCM backup encrypts and decrypts cleanly and rejects wrong password', () async {
      final original = {
        'schema_version': 1,
        'meetings': [
          {'id': 'm1', 'title': 'Rapat BOD Rahasia'},
        ],
      };
      final encrypted = await BackupCryptoService.encryptPayload(
        payload: original,
        password: 'passwordKu123',
      );
      final restored = await BackupCryptoService.decryptPayload(
        encryptedBytes: encrypted,
        password: 'passwordKu123',
      );
      expect(restored['meetings'], original['meetings']);

      expect(
        () => BackupCryptoService.decryptPayload(
          encryptedBytes: encrypted,
          password: 'salah',
        ),
        throwsA(anything),
      );
    });
  });
}
