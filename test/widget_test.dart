import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/ai_engine/mom_ai_orchestrator.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';

void main() {
  test('buildFormalPdf produces valid non-empty PDF bytes', () async {
    final now = DateTime(2026, 11, 28, 10, 0);
    final meeting = MeetingsTableData(
      id: 'm1',
      momCode: 'MOM/2026/11/001',
      title: 'Rapat Evaluasi BOD Q4',
      heldAt: now,
      location: 'Ruang BOD',
      captureMode: 'LIVE',
      templateType: 'BOD',
      executiveSummary: 'BOD menyetujui efisiensi biaya operasional 12%.',
      detailedRevisionsJson:
          '[{"topic":"Google Form Evaluasi","item_ref":"Soal No. 1","before_state":"Isian singkat","after_state":"Diubah menjadi skala rating 1 s/d 10","notes":"Agar mudah dikuantifikasi","pic_name":"Budi Santoso","is_private":false}]',
      risksJson: '["Vendor terlambat kirim"]',
      parkingLotJson: '["Review KPI 2027"]',
      internalNotes: 'Catatan rahasia manager',
      transcriptText: '',
      detectedSpeakerCount: 3,
      speakerAnalysisJson:
          '{"estimated_participant_count":3,"speakers":[{"speaker_label":"Pembicara 1","matched_person_name":"Ratna Wijaya","department":"Finance","estimated_talk_share_percent":50,"key_points":["Target efisiensi 12% mulai Desember"],"stances_or_commitments":"Menyetujui plafon anggaran"}]}',
      lastPdfPath: '',
      lastPdfLetterheadVersion: 0,
      status: 'FINAL',
      isConfidential: true,
      createdAt: now,
      updatedAt: now,
    );
    final bundle = MeetingDetailBundle(
      meeting: meeting,
      participants: [
        PeopleTableData(
          id: 'p1',
          name: 'Ratna Wijaya',
          aliases: 'Bu Ratna',
          role: 'BOD',
          department: 'Finance',
          phoneWa: '08123456789',
          email: '',
          voiceSamplePath: '',
          voiceSampleDurationSec: 0,
          isSelf: false,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      media: const [],
      bookmarks: const [],
      decisions: [
        DecisionsTableData(
          id: 'd1',
          meetingId: 'm1',
          content: 'Efisiensi operasional 12% mulai Desember.',
          timestampHint: '00:10:00',
          isPrivate: false,
          sortOrder: 0,
          createdAt: now,
        ),
      ],
      actions: [
        ActionItemWithContext(
          meeting: meeting,
          action: ActionItemsTableData(
            id: 'a1',
            meetingId: 'm1',
            picFallbackName: 'Budi Santoso',
            department: 'IT',
            title: 'Kirim revisi RAB server',
            detail: '3 perbandingan vendor',
            dueDate: DateTime(2026, 12, 4),
            priority: 'HIGH',
            status: 'OPEN',
            isMyTask: false,
            isPrivate: false,
            createdAt: now,
            updatedAt: now,
          ),
        ),
      ],
    );

    // Real PNG logo bytes from app branding asset to verify letterhead PDF embedding
    final sampleLogoPng = File('assets/branding/notula_ai_icon.png').readAsBytesSync();

    final bytes = await MomExportService.buildFormalPdf(
      bundle,
      companyName: 'PT Maju Nusantara',
      companySubtitle: 'Jl. Sudirman Kav. 10, Jakarta',
      companyLogoBytes: sampleLogoPng,
      preparedByName: 'Erwin',
      preparedByDept: 'Operations',
    );
    expect(bytes.length, greaterThan(1000));
    // PDF header magic "%PDF"
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('CompanyProfile detects letterhead master changes cleanly', () {
    const base = CompanyProfile(
      companyName: 'PT Lama',
      companyLogoPath: '/tmp/logo1.png',
    );
    const sameLetterheadDifferentAudio = CompanyProfile(
      companyName: 'PT Lama',
      companyLogoPath: '/tmp/logo1.png',
      autoDeleteAudioPolicy: 'after_final',
    );
    const changedLogo = CompanyProfile(
      companyName: 'PT Lama',
      companyLogoPath: '/tmp/logo2.png',
    );
    expect(base.hasLetterheadChangedComparedTo(sameLetterheadDifferentAudio), isFalse);
    expect(base.hasLetterheadChangedComparedTo(changedLogo), isTrue);
  });

  test('offline follow-up templates adapt cleanly for PEER, FIRM, and BOD_UPDATE', () {
    final now = DateTime(2026, 11, 28);
    final item = ActionItemWithContext(
      action: ActionItemsTableData(
        id: 'a1',
        meetingId: 'm1',
        picFallbackName: 'Pak Budi',
        department: 'IT',
        title: 'Finalisasi revisi RAB',
        detail: '',
        dueDate: DateTime(2026, 11, 25),
        priority: 'HIGH',
        status: 'OPEN',
        isMyTask: false,
        isPrivate: false,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final peer = MomAiOrchestrator.buildOfflineFollowUpTemplate(
      item: item,
      tone: 'PEER',
    );
    final firm = MomAiOrchestrator.buildOfflineFollowUpTemplate(
      item: item,
      tone: 'FIRM',
    );
    final bod = MomAiOrchestrator.buildOfflineFollowUpTemplate(
      item: item,
      tone: 'BOD_UPDATE',
      managerName: 'Erwin',
    );

    expect(peer, contains('follow-up santai'));
    expect(firm, contains('melewati tenggat'));
    expect(bod, contains('Bapak/Ibu Pak Budi'));
    expect(bod, contains('Erwin'));
  });

  test('dark theme maintains crisp high-contrast button foregrounds', () {
    final dark = AppTheme.dark();
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(dark.colorScheme.onPrimary, Colors.white);
    expect(
      dark.colorScheme.onSecondaryContainer.computeLuminance(),
      greaterThan(0.7),
    );
    expect(
      dark.outlinedButtonTheme.style?.foregroundColor
          ?.resolve({})
          ?.computeLuminance(),
      greaterThan(0.5),
    );
    expect(
      dark.textButtonTheme.style?.foregroundColor
          ?.resolve({})
          ?.computeLuminance(),
      greaterThan(0.5),
    );
  });

  testWidgets('AppGuideScreen renders quick-start steps and expands contextual topic', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const AppGuideScreen(initialTopic: GuideTopic.wifiSync),
      ),
    );
    expect(find.text('Panduan NotulaAI'), findsOneWidget);
    expect(find.text('Mulai Cepat dalam 3 Langkah'), findsOneWidget);

    final wifiHeader =
        find.text('3. Share & Sync via Wi-Fi Lokal (MOM & Rekaman Suara)');
    await tester.scrollUntilVisible(wifiHeader, 250);
    expect(wifiHeader, findsOneWidget);
    // Verify the contextual wifiSync section is expanded by default
    expect(
      find.textContaining('Pastikan kedua HP (Pengirim & Penerima)'),
      findsOneWidget,
    );
  });
}
