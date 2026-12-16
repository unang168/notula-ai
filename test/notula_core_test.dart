import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/notifications/action_notification_service.dart';
import 'package:notula_ai/core/security/backup_crypto_service.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/mom_ai_orchestrator.dart';
import 'package:notula_ai/features/ai_engine/nine_router_mom_client.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_service.dart';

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
  "detailed_revisions": [
    {
      "topic": "Google Form Evaluasi",
      "item_ref": "Soal No. 1",
      "before_state": "Isian teks bebas",
      "after_state": "Diubah menjadi soal rating skala 1 s/d 10",
      "notes": "Mempermudah rekap skor",
      "pic_name": "Budi Santoso"
    },
    {
      "topic": "Google Form Evaluasi",
      "item_ref": "Soal No. 2",
      "before_state": "",
      "after_state": "Hanya menanyakan terkait hal yang belum lengkap",
      "notes": "",
      "pic_name": "Budi Santoso"
    }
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
      expect(parsed.detailedRevisions.length, 2);
      expect(parsed.detailedRevisions.first.displayHeader, 'Google Form Evaluasi — Soal No. 1');
      expect(parsed.detailedRevisions.first.afterState, contains('1 s/d 10'));
      expect(parsed.detailedRevisions.last.afterState, contains('belum lengkap'));
    });

    test('MOM prompts enforce granular revision capture, compact transcript, and regeneration instructions', () {
      final sys = MomAiOrchestrator.buildMomSystemInstruction('CROSS_DEPT');
      expect(sys, contains('detailed_revisions'));
      expect(sys, contains('1 s/d 10'));
      expect(sys, contains('PRIORITAS TINGGI'));
      expect(sys, contains('JANGAN menulis ulang transkrip penuh'));
      expect(sys, contains('maksimal 8-12 poin'));

      final user = MomAiOrchestrator.buildMomUserPrompt(
        heldAt: DateTime(2026, 11, 30),
        initialTitle: 'Review Google Form',
        templateType: 'CROSS_DEPT',
        captureMode: 'LIVE',
        directoryPeople: const [],
        bookmarks: const [],
        manualNotes: '',
        regenerationInstruction: 'Detailkan soal no.1 dan no.2 dari apa menjadi apa',
        previousMomContext: 'Ringkasan sebelumnya: Perbaikan Google Form',
      );
      expect(user, contains('INSTRUKSI KHUSUS REGENERATE MOM'));
      expect(user, contains('Detailkan soal no.1 dan no.2'));
      expect(user, contains('KONTEKS MOM SEBELUMNYA'));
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
        detailedRevisionsJson: '[]',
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
        detailedRevisionsJson:
            '[{"topic":"Google Form","item_ref":"Soal No. 1","before_state":"Isian","after_state":"Rating 1 s/d 10","notes":"","pic_name":"Andi","is_private":false},{"topic":"Gaji","item_ref":"Internal","before_state":"A","after_state":"REVISI PRIVAT JANGAN SHARE","notes":"","pic_name":"","is_private":true}]',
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
      expect(waText, contains('Google Form — Soal No. 1'));
      expect(waText, contains('Rating 1 s/d 10'));
      expect(waText, contains('2 orang'));
      expect(waText, contains('Fokus percepatan gudang'));
      expect(waText, isNot(contains('KEPUTUSAN PRIVAT')));
      expect(waText, isNot(contains('REVISI PRIVAT')));
      expect(waText, isNot(contains('TUGAS PRIVAT')));
      expect(waText, isNot(contains('RAHASIA PRIBADI')));

      final perSpeakerText = MomExportService.formatForWhatsApp(
        bundle,
        mode: WhatsAppMomFormat.perSpeaker,
      );
      expect(perSpeakerText, contains('PEMBAHASAN PER PESERTA (2 Suara)'));
      expect(perSpeakerText, contains('Andi (Ops)'));
    });

    test('prepares voice note only files with chat-friendly MIME and clean filenames', () async {
      final now = DateTime(2026, 12, 16, 10, 30);
      final meeting = MeetingsTableData(
        id: 'm_vn',
        momCode: 'MOM/2026/12/008',
        title: 'Rapat BOD: Evaluasi Q4 / 2026!',
        heldAt: now,
        location: 'Ruang BOD',
        captureMode: 'LIVE',
        templateType: 'BOD',
        executiveSummary: 'Ringkasan tidak ikut dikirim.',
        detailedRevisionsJson: '[]',
        risksJson: '[]',
        parkingLotJson: '[]',
        internalNotes: 'RAHASIA',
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

      expect(
        MomExportService.resolveShareAudioMimeType('/tmp/rec.m4a', storedMime: 'audio/m4a'),
        'audio/mp4',
      );
      expect(MomExportService.resolveShareAudioMimeType('/tmp/rec.mp3'), 'audio/mpeg');
      expect(MomExportService.resolveShareAudioMimeType('/tmp/rec.ogg'), 'audio/ogg');
      expect(MomExportService.resolveShareAudioMimeType('/tmp/rec.wav'), 'audio/wav');

      final tmpDir = await Directory.systemTemp.createTemp('notula_vn_share_test_');
      try {
        final audio1 = File('${tmpDir.path}/raw_1.m4a');
        final audio2 = File('${tmpDir.path}/raw_2.mp3');
        final bytes1 = Uint8List.fromList([0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70]);
        final bytes2 = Uint8List.fromList([0x49, 0x44, 0x33, 0x03, 0x00, 0x01, 0x02]);
        await audio1.writeAsBytes(bytes1, flush: true);
        await audio2.writeAsBytes(bytes2, flush: true);

        final media1 = MeetingMediaTableData(
          id: 'aud1',
          meetingId: 'm_vn',
          mediaType: 'AUDIO',
          localPath: audio1.path,
          caption: 'Rekaman Utama',
          durationSec: 120,
          sizeBytes: bytes1.length,
          mimeType: 'audio/m4a',
          createdAt: now,
        );
        final media2 = MeetingMediaTableData(
          id: 'aud2',
          meetingId: 'm_vn',
          mediaType: 'AUDIO',
          localPath: audio2.path,
          caption: 'Voice Note Tambahan',
          durationSec: 45,
          sizeBytes: bytes2.length,
          mimeType: 'audio/mpeg',
          createdAt: now,
        );

        expect(
          MomExportService.buildCleanVoiceNoteFileName(meeting, media1),
          'NotulaAI_Rapat_BOD_Evaluasi_Q4_2026_2026-12-16.m4a',
        );
        expect(
          MomExportService.buildCleanVoiceNoteFileName(meeting, media2, index: 1, total: 2),
          'NotulaAI_Rapat_BOD_Evaluasi_Q4_2026_2026-12-16_Part2.mp3',
        );

        final prepared = await MomExportService.prepareVoiceNotesForShare(
          meeting: meeting,
          audios: [media1, media2],
          targetDir: tmpDir,
        );
        expect(prepared.length, 2);
        expect(prepared[0].mimeType, 'audio/mp4');
        expect(prepared[0].file.path, endsWith('_Part1.m4a'));
        expect(await prepared[0].file.readAsBytes(), bytes1);
        expect(prepared[1].mimeType, 'audio/mpeg');
        expect(prepared[1].file.path, endsWith('_Part2.mp3'));
        expect(await prepared[1].file.readAsBytes(), bytes2);

        final missingMedia = MeetingMediaTableData(
          id: 'aud_missing',
          meetingId: 'm_vn',
          mediaType: 'AUDIO',
          localPath: '${tmpDir.path}/does_not_exist.m4a',
          caption: '',
          durationSec: 0,
          sizeBytes: 0,
          mimeType: 'audio/m4a',
          createdAt: now,
        );
        await expectLater(
          MomExportService.prepareVoiceNotesForShare(
            meeting: meeting,
            audios: [missingMedia],
            targetDir: tmpDir,
          ),
          throwsA(isA<FileSystemException>()),
        );
      } finally {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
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

      const cfgSame = AiConfig(
        provider: AiProviderType.nineRouter,
        geminiApiKey: '',
        geminiModel: 'gemini-4-hydrogen',
        nineRouterBaseUrl: 'http://localhost:20128/v1',
        nineRouterApiKey: '',
        nineRouterModel: 'free-model',
        nineRouterAudioMode: NineRouterAudioMode.auto,
      );
      expect(cfgSame.effectiveNineRouterFastModel, 'free-model');

      const cfgFast = AiConfig(
        provider: AiProviderType.nineRouter,
        geminiApiKey: '',
        geminiModel: 'gemini-4-hydrogen',
        nineRouterBaseUrl: 'http://localhost:20128/v1',
        nineRouterApiKey: '',
        nineRouterModel: 'free-model',
        nineRouterFastModel: 'sihemat-fast',
        nineRouterAudioMode: NineRouterAudioMode.auto,
      );
      expect(cfgFast.effectiveNineRouterFastModel, 'sihemat-fast');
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

    test('AES-256-GCM binary media encryption round-trips cleanly and rejects wrong PIN', () async {
      final rawBytes = Uint8List.fromList(List<int>.generate(4096, (i) => i % 251));
      final enc = await BackupCryptoService.encryptBytes(
        data: rawBytes,
        password: '482917',
      );
      final dec = await BackupCryptoService.decryptBytes(
        encryptedBytes: enc,
        password: '482917',
      );
      expect(dec, rawBytes);
      expect(
        () => BackupCryptoService.decryptBytes(
          encryptedBytes: enc,
          password: '000000',
        ),
        throwsA(anything),
      );
    });
  });

  group('Same-Wi-Fi LAN Encrypted Sync', () {
    test('parses manual IP:Port and computes subnet broadcast targets', () {
      final parsed = WifiNetworkHelper.parseManualAddress('192.168.1.25:45832');
      expect(parsed?.host, '192.168.1.25');
      expect(parsed?.port, 45832);
      final defaultPort = WifiNetworkHelper.parseManualAddress('10.0.0.12');
      expect(defaultPort?.host, '10.0.0.12');
      expect(defaultPort?.port, WifiNetworkHelper.defaultHttpPort);
      expect(WifiNetworkHelper.parseManualAddress('192.168.1.25:99999'), isNull);

      final targets = WifiNetworkHelper.computeBroadcastTargets(['192.168.88.14']);
      expect(targets.map((e) => e.address), containsAll(['255.255.255.255', '192.168.88.255']));
    });

    test('end-to-end encrypted loopback sync transfers selected meeting, revisions & photo while stripping private items', () async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final senderDb = AppDatabase(NativeDatabase.memory());
      final receiverDb = AppDatabase(NativeDatabase.memory());
      final tmpDir = await Directory.systemTemp.createTemp('notula_wifi_sync_test_');
      final receiverMediaDir = Directory('${tmpDir.path}/receiver_media');
      await receiverMediaDir.create(recursive: true);

      WifiSyncHostServer? host;
      final client = WifiSyncClient();
      try {
        // Seed sender meeting with public + private items + detailed revisions + photo
        final picId = await senderDb.upsertPerson(
          name: 'Budi Santoso',
          role: 'MANAGER',
          department: 'IT',
          phoneWa: '0812000111',
        );
        final meetingId = await senderDb.createMeeting(
          title: 'Review Google Form Evaluasi',
          templateType: 'CROSS_DEPT',
          status: 'FINAL',
        );
        await senderDb.setMeetingParticipants(meetingId, [picId]);
        await senderDb.updateMeetingHeader(
          meetingId: meetingId,
          executiveSummary: 'Revisi Google Form disepakati.',
          detailedRevisionsJson: DetailedRevisionItem.encodeJsonString([
            const DetailedRevisionItem(
              topic: 'Google Form',
              itemRef: 'Soal No. 1',
              beforeState: 'Isian teks',
              afterState: 'Rating 1 s/d 10',
              picName: 'Budi Santoso',
            ),
            const DetailedRevisionItem(
              topic: 'Internal',
              itemRef: 'Privat',
              afterState: 'RAHASIA REVISI',
              isPrivate: true,
            ),
          ]),
          internalNotes: 'CATATAN PRIBADI PENGIRIM',
        );
        await senderDb.upsertDecision(
          meetingId: meetingId,
          content: 'Publikasi form paling lambat Jumat',
          isPrivate: false,
        );
        await senderDb.upsertDecision(
          meetingId: meetingId,
          content: 'KEPUTUSAN RAHASIA',
          isPrivate: true,
        );
        await senderDb.upsertActionItem(
          meetingId: meetingId,
          picPersonId: picId,
          picFallbackName: 'Budi Santoso',
          department: 'IT',
          title: 'Update Google Form soal no.1 & no.2',
          detail: 'No.1 jadi rating 1-10, No.2 hanya hal belum lengkap',
          priority: 'HIGH',
          isPrivate: false,
        );
        await senderDb.upsertActionItem(
          meetingId: meetingId,
          picFallbackName: 'Saya',
          title: 'ACTION RAHASIA',
          isPrivate: true,
        );

        final photoFile = File('${tmpDir.path}/whiteboard.jpg');
        final photoBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6]);
        await photoFile.writeAsBytes(photoBytes, flush: true);
        await senderDb.addMeetingMedia(
          meetingId: meetingId,
          mediaType: 'IMAGE',
          localPath: photoFile.path,
          caption: 'Foto Whiteboard Form',
          sizeBytes: photoBytes.length,
          mimeType: 'image/jpeg',
        );

        // Start loopback host server with known PIN
        host = WifiSyncHostServer(
          db: senderDb,
          senderName: 'Erwin',
          companyName: 'PT Maju',
          sharedMeetingIds: [meetingId],
          includePrivateItems: false,
          includePhotos: true,
          includeAudios: false,
          pin: '654321',
          enableUdpDiscovery: false,
        );
        await host.start(
          bindAddress: InternetAddress.loopbackIPv4,
          preferredPort: 0,
        );

        // 1. Ping host
        final peer = await client.pingHost(host: '127.0.0.1', port: host.port);
        expect(peer.senderName, 'Erwin');
        expect(peer.meetingCount, 1);

        // 2. Wrong PIN rejected with 401
        await expectLater(
          client.fetchManifest(peer: peer, pin: '111111'),
          throwsA(
            isA<WifiSyncException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );

        // 3. Correct PIN returns encrypted manifest
        final manifest = await client.fetchManifest(
          peer: peer,
          pin: '654321',
          receiverName: 'Sari',
        );
        expect(manifest.meetings.length, 1);
        expect(manifest.meetings.first.title, 'Review Google Form Evaluasi');
        expect(manifest.meetings.first.revisionCount, 1);
        expect(manifest.meetings.first.imageCount, 1);

        // 4. Pull & import into receiver DB
        final summary = await client.pullAndImportMeetings(
          peer: peer,
          pin: '654321',
          selectedMeetingIds: [meetingId],
          db: receiverDb,
          includePhotos: true,
          includeAudios: false,
          mediaTargetDir: receiverMediaDir,
        );
        expect(summary.importedCount, 1);
        expect(summary.updatedCount, 0);
        expect(summary.mediaSavedCount, 1);

        final synced = await receiverDb.getMeetingDetail(meetingId);
        expect(synced, isNotNull);
        expect(synced!.meeting.internalNotes, isEmpty);
        expect(synced.decisions.length, 1);
        expect(synced.decisions.first.content, 'Publikasi form paling lambat Jumat');
        expect(synced.actions.length, 1);
        expect(synced.actions.first.action.detail, contains('rating 1-10'));
        final syncedRevs = DetailedRevisionItem.parseJsonString(
          synced.meeting.detailedRevisionsJson,
        );
        expect(syncedRevs.length, 1);
        expect(syncedRevs.first.afterState, 'Rating 1 s/d 10');
        expect(synced.media.length, 1);
        expect(await File(synced.media.first.localPath).readAsBytes(), photoBytes);

        // 5. Re-sync same meeting with updateExisting updates cleanly (no duplicates!)
        final resync = await client.pullAndImportMeetings(
          peer: peer,
          pin: '654321',
          selectedMeetingIds: [meetingId],
          db: receiverDb,
          conflictMode: WifiSyncConflictMode.updateExisting,
          mediaTargetDir: receiverMediaDir,
        );
        expect(resync.importedCount, 0);
        expect(resync.updatedCount, 1);
        final allReceiverMeetings = await receiverDb.getMeetingsWithSummary();
        expect(allReceiverMeetings.length, 1);
      } finally {
        client.close();
        await host?.dispose();
        await senderDb.close();
        await receiverDb.close();
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });

    test('end-to-end audio-only Wi-Fi share sends voice recording without leaking MOM and merges cleanly onto existing meeting', () async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final senderDb = AppDatabase(NativeDatabase.memory());
      final receiverDb = AppDatabase(NativeDatabase.memory());
      final tmpDir = await Directory.systemTemp.createTemp('notula_audio_sync_test_');
      final receiverMediaDir = Directory('${tmpDir.path}/receiver_audio');
      await receiverMediaDir.create(recursive: true);

      WifiSyncHostServer? host;
      final client = WifiSyncClient();
      try {
        final meetingId = await senderDb.createMeeting(
          title: 'Rapat BOD Anggaran 2027',
          templateType: 'BOD',
          status: 'FINAL',
        );
        await senderDb.updateMeetingHeader(
          meetingId: meetingId,
          executiveSummary: 'RINGKASAN MOM PENGIRIM TIDAK BOLEH IKUT',
        );
        await senderDb.upsertDecision(
          meetingId: meetingId,
          content: 'KEPUTUSAN PENGIRIM TIDAK BOLEH IKUT',
        );
        await senderDb.addBookmark(
          meetingId: meetingId,
          offsetSec: 95,
          tag: 'DECISION',
          note: 'Anggaran disetujui',
        );

        final audioFile = File('${tmpDir.path}/bod_recording.m4a');
        final audioBytes = Uint8List.fromList(List<int>.generate(2048, (i) => (i * 7) % 256));
        await audioFile.writeAsBytes(audioBytes, flush: true);
        await senderDb.addMeetingMedia(
          meetingId: meetingId,
          mediaType: 'AUDIO',
          localPath: audioFile.path,
          caption: 'Rekaman Utama BOD',
          durationSec: 185,
          sizeBytes: audioBytes.length,
          mimeType: 'audio/m4a',
        );

        host = WifiSyncHostServer(
          db: senderDb,
          senderName: 'Erwin',
          sharedMeetingIds: [meetingId],
          transferMode: WifiSyncTransferMode.audioOnly,
          pin: '778899',
          enableUdpDiscovery: false,
        );
        await host.start(
          bindAddress: InternetAddress.loopbackIPv4,
          preferredPort: 0,
        );

        final peer = await client.pingHost(host: '127.0.0.1', port: host.port);
        final manifest = await client.fetchManifest(peer: peer, pin: '778899');
        expect(manifest.transferMode, WifiSyncTransferMode.audioOnly);
        expect(manifest.hostAllowsAudios, isTrue);
        expect(manifest.meetings.first.audioCount, 1);
        expect(manifest.meetings.first.audioBytes, audioBytes.length);
        expect(manifest.meetings.first.decisionCount, 0);

        // 1. Fresh receiver gets DRAFT meeting + exact audio bytes + bookmark (no sender MOM text!)
        final summary = await client.pullAndImportMeetings(
          peer: peer,
          pin: '778899',
          selectedMeetingIds: [meetingId],
          db: receiverDb,
          mediaTargetDir: receiverMediaDir,
        );
        expect(summary.importedCount, 1);
        expect(summary.mediaSavedCount, 1);

        final received = await receiverDb.getMeetingDetail(meetingId);
        expect(received, isNotNull);
        expect(received!.meeting.status, 'DRAFT');
        expect(received.meeting.executiveSummary, isEmpty);
        expect(received.decisions, isEmpty);
        expect(received.bookmarks.length, 1);
        expect(received.media.length, 1);
        expect(received.media.first.mediaType, 'AUDIO');
        expect(await File(received.media.first.localPath).readAsBytes(), audioBytes);

        // 2. Receiver writes their own MOM, then receives another audioOnly sync -> own MOM MUST stay intact!
        await receiverDb.updateMeetingHeader(
          meetingId: meetingId,
          executiveSummary: 'MOM MILIK PENERIMA HARUS AMAN',
          status: 'FINAL',
        );
        await receiverDb.upsertDecision(
          meetingId: meetingId,
          content: 'Keputusan milik penerima',
        );

        final mergeRes = await client.pullAndImportMeetings(
          peer: peer,
          pin: '778899',
          selectedMeetingIds: [meetingId],
          db: receiverDb,
          conflictMode: WifiSyncConflictMode.updateExisting,
          mediaTargetDir: receiverMediaDir,
        );
        expect(mergeRes.updatedCount, 1);

        final afterMerge = await receiverDb.getMeetingDetail(meetingId);
        expect(afterMerge!.meeting.executiveSummary, 'MOM MILIK PENERIMA HARUS AMAN');
        expect(afterMerge.decisions.length, 1);
        expect(afterMerge.decisions.first.content, 'Keputusan milik penerima');
        expect(afterMerge.media.length, 1);
      } finally {
        client.close();
        await host?.dispose();
        await senderDb.close();
        await receiverDb.close();
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      }
    });
  });
}
