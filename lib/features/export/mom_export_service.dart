import 'dart:io';
import 'dart:typed_data';

import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

enum WhatsAppMomFormat {
  fullMom,
  actionsOnly,
  groupedByPic,
  perSpeaker,
}

class MomExportService {
  MomExportService._();

  /// Builds clean, executive WhatsApp-formatted MOM text.
  /// Automatically strips items marked `isPrivate` and `internalNotes`.
  static String formatForWhatsApp(
    MeetingDetailBundle bundle, {
    WhatsAppMomFormat mode = WhatsAppMomFormat.fullMom,
    String companyName = '',
  }) {
    final m = bundle.meeting;
    final publicDecisions = bundle.decisions.where((d) => !d.isPrivate).toList();
    final publicRevisions = DetailedRevisionItem.parseJsonString(
      m.detailedRevisionsJson,
    ).where((r) => !r.isPrivate).toList();
    final publicActions =
        bundle.actions.where((a) => !a.action.isPrivate).toList();
    final risks = AppDatabase.decodeStringList(m.risksJson);
    final parking = AppDatabase.decodeStringList(m.parkingLotJson);
    final speakerAnalysis =
        SpeakerAnalysisResult.tryParseJsonString(m.speakerAnalysisJson);

    final buf = StringBuffer();
    if (m.isConfidential) {
      buf.writeln('_[TERBATAS / KONFIDENSIAL]_');
    }
    if (companyName.trim().isNotEmpty) {
      buf.writeln('*${companyName.trim().toUpperCase()}*');
    }
    buf.writeln('*MINUTES OF MEETING (MOM)*');
    if (m.momCode.isNotEmpty) {
      buf.writeln('No: `${m.momCode}`');
    }
    buf.writeln('*Judul:* ${m.title}');
    buf.writeln('*Tanggal:* ${AppFormatters.fullDate(m.heldAt)}');
    if (m.location.isNotEmpty) {
      buf.writeln('*Lokasi:* ${m.location}');
    }
    if (speakerAnalysis != null && speakerAnalysis.effectiveCount > 0) {
      buf.writeln(
        '*Jumlah Peserta (Deteksi Suara):* ${speakerAnalysis.effectiveCount} orang',
      );
    }
    if (bundle.participants.isNotEmpty) {
      final names = bundle.participants
          .map((e) => e.department.isNotEmpty ? '${e.name} (${e.department})' : e.name)
          .join(', ');
      buf.writeln('*Peserta:* $names');
    }
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');

    if (mode == WhatsAppMomFormat.perSpeaker) {
      if (speakerAnalysis == null || speakerAnalysis.speakers.isEmpty) {
        buf.writeln(
          '\n_Belum ada data analisa pembicara untuk rapat ini._',
        );
      } else {
        buf.writeln(
          '\n*PEMBAHASAN PER PESERTA (${speakerAnalysis.effectiveCount} Suara)*',
        );
        for (final s in speakerAnalysis.speakers) {
          final dept = s.department.isNotEmpty ? ' (${s.department})' : '';
          final share = s.talkSharePercent > 0 ? ' — ${s.talkSharePercent}% bicara' : '';
          buf.writeln('\n*${s.displayName}$dept*$share');
          for (final pt in s.keyPoints) {
            buf.writeln('• $pt');
          }
          if (s.stancesOrCommitments.isNotEmpty) {
            buf.writeln('_Komitmen/Sikap:_ ${s.stancesOrCommitments}');
          }
        }
      }
      buf.writeln('\n_Mohon koreksi bila ada catatan yang perlu disesuaikan._');
      return buf.toString().trim();
    }

    if (mode == WhatsAppMomFormat.fullMom) {
      if (m.executiveSummary.trim().isNotEmpty) {
        buf.writeln('\n*RINGKASAN EKSEKUTIF*');
        buf.writeln(m.executiveSummary.trim());
      }

      if (speakerAnalysis != null && speakerAnalysis.speakers.isNotEmpty) {
        buf.writeln(
          '\n*RINGKASAN PEMBAHASAN PER PESERTA (${speakerAnalysis.effectiveCount} Peserta)*',
        );
        for (final s in speakerAnalysis.speakers) {
          final dept = s.department.isNotEmpty ? ' (${s.department})' : '';
          final share = s.talkSharePercent > 0 ? ' [${s.talkSharePercent}%]' : '';
          buf.writeln('• *${s.displayName}$dept*$share:');
          for (final pt in s.keyPoints.take(3)) {
            buf.writeln('   - $pt');
          }
        }
      }

      if (publicDecisions.isNotEmpty) {
        buf.writeln('\n*KEPUTUSAN FINAL*');
        for (var i = 0; i < publicDecisions.length; i++) {
          buf.writeln('${i + 1}. ${publicDecisions[i].content}');
        }
      }

      if (publicRevisions.isNotEmpty) {
        buf.writeln('\n*RINCIAN REVISI & PERUBAHAN*');
        for (var i = 0; i < publicRevisions.length; i++) {
          final r = publicRevisions[i];
          buf.writeln('${i + 1}. *${r.displayHeader}*');
          if (r.beforeState.isNotEmpty) {
            buf.writeln('   • Sebelum: ${r.beforeState}');
          }
          buf.writeln('   • Menjadi: ${r.afterState}');
          if (r.notes.isNotEmpty) {
            buf.writeln('   • Catatan: ${r.notes}');
          }
          if (r.picName.isNotEmpty) {
            buf.writeln('   • PIC: ${r.picName}');
          }
        }
      }
    }

    if (publicActions.isNotEmpty) {
      if (mode == WhatsAppMomFormat.groupedByPic) {
        buf.writeln('\n*ACTION ITEMS PER PIC*');
        final grouped = <String, List<ActionItemWithContext>>{};
        for (final a in publicActions) {
          final key = a.displayDepartment.isNotEmpty
              ? '${a.displayPicName} (${a.displayDepartment})'
              : a.displayPicName;
          grouped.putIfAbsent(key, () => []).add(a);
        }
        for (final entry in grouped.entries) {
          buf.writeln('\n*PIC: ${entry.key}*');
          for (final a in entry.value) {
            final check = a.isCompleted ? '[x]' : '[ ]';
            final due = a.action.dueDate != null
                ? ' | Target: *${AppFormatters.shortDate(a.action.dueDate!)}*'
                : '';
            final prio = a.action.priority == 'HIGH' ? ' [PRIORITAS]' : '';
            buf.writeln('• $check ${a.action.title}$due$prio');
          }
        }
      } else {
        buf.writeln('\n*TINDAK LANJUT (ACTION ITEMS)*');
        for (var i = 0; i < publicActions.length; i++) {
          final a = publicActions[i];
          final statusIcon = a.isCompleted ? '✅' : '▫️';
          final dept = a.displayDepartment.isNotEmpty
              ? ' (${a.displayDepartment})'
              : '';
          final due = a.action.dueDate != null
              ? AppFormatters.shortDate(a.action.dueDate!)
              : 'TBD';
          final prio = a.action.priority == 'HIGH' ? ' 🔴' : '';
          buf.writeln(
            '${i + 1}. $statusIcon *${a.action.title}*$prio\n'
            '    PIC: ${a.displayPicName}$dept | Tenggat: *$due*',
          );
          if (a.action.detail.isNotEmpty) {
            buf.writeln('    Catatan: ${a.action.detail}');
          }
        }
      }
    }

    if (mode == WhatsAppMomFormat.fullMom) {
      if (risks.isNotEmpty) {
        buf.writeln('\n*RISIKO / HAMBATAN (BLOCKERS)*');
        for (final r in risks) {
          buf.writeln('• $r');
        }
      }
      if (parking.isNotEmpty) {
        buf.writeln('\n*PARKING LOT (AGENDA BERIKUTNYA)*');
        for (final item in parking) {
          buf.writeln('• $item');
        }
      }
    }

    buf.writeln('\n_Mohon koreksi bila ada catatan yang perlu disesuaikan._');
    return buf.toString().trim();
  }

  /// Generates a clean, formal A4 Executive PDF suitable for BOD / management archive.
  static Future<Uint8List> buildFormalPdf(
    MeetingDetailBundle bundle, {
    String companyName = '',
    String companySubtitle = '',
    String companyLogoPath = '',
    Uint8List? companyLogoBytes,
    String preparedByName = '',
    String preparedByDept = '',
  }) async {
    final m = bundle.meeting;
    final publicDecisions = bundle.decisions.where((d) => !d.isPrivate).toList();
    final publicRevisions = DetailedRevisionItem.parseJsonString(
      m.detailedRevisionsJson,
    ).where((r) => !r.isPrivate).toList();
    final publicActions =
        bundle.actions.where((a) => !a.action.isPrivate).toList();
    final risks = AppDatabase.decodeStringList(m.risksJson);
    final parking = AppDatabase.decodeStringList(m.parkingLotJson);
    final speakerAnalysis =
        SpeakerAnalysisResult.tryParseJsonString(m.speakerAnalysisJson);

    pw.MemoryImage? logoImage;
    try {
      Uint8List? rawLogo = companyLogoBytes;
      if (rawLogo == null && companyLogoPath.trim().isNotEmpty) {
        final f = File(companyLogoPath);
        if (await f.exists()) {
          rawLogo = await f.readAsBytes();
        }
      }
      if (rawLogo != null && rawLogo.isNotEmpty) {
        logoImage = pw.MemoryImage(rawLogo);
      }
    } catch (_) {}

    final navy = PdfColor.fromHex('#16325B');
    final slate = PdfColor.fromHex('#475569');
    final lightBg = PdfColor.fromHex('#F1F5F9');
    final border = PdfColor.fromHex('#CBD5E1');
    final red = PdfColor.fromHex('#DC2626');
    final green = PdfColor.fromHex('#059669');
    final amber = PdfColor.fromHex('#D97706');
    final hasLetterhead = logoImage != null ||
        companyName.trim().isNotEmpty ||
        companySubtitle.trim().isNotEmpty;

    final pdf = pw.Document(
      title: 'MOM - ${m.title}',
      author: preparedByName.isNotEmpty ? preparedByName : 'NotulaAI',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 36),
        footer: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${m.momCode.isNotEmpty ? m.momCode : 'MOM'} | ${companyName.trim().isNotEmpty ? companyName.trim() : 'NotulaAI'}',
                style: pw.TextStyle(fontSize: 8, color: slate),
              ),
              pw.Text(
                'Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: slate),
              ),
            ],
          ),
        ),
        build: (ctx) => [
          // Corporate Letterhead (Kop Perusahaan) on crisp white background so any logo pops cleanly
          if (hasLetterhead) ...[
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: navy, width: 2.0),
                ),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logoImage != null) ...[
                    pw.Container(
                      width: 52,
                      height: 52,
                      alignment: pw.Alignment.centerLeft,
                      child: pw.Image(
                        logoImage,
                        fit: pw.BoxFit.contain,
                        height: 48,
                        width: 48,
                      ),
                    ),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (companyName.trim().isNotEmpty)
                          pw.Text(
                            companyName.trim().toUpperCase(),
                            style: pw.TextStyle(
                              color: navy,
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        if (companySubtitle.trim().isNotEmpty) ...[
                          pw.SizedBox(height: 2),
                          pw.Text(
                            companySubtitle.trim(),
                            style: pw.TextStyle(
                              color: slate,
                              fontSize: 8.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (m.momCode.isNotEmpty)
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: lightBg,
                            borderRadius: pw.BorderRadius.circular(4),
                            border: pw.Border.all(color: navy, width: 0.8),
                          ),
                          child: pw.Text(
                            m.momCode,
                            style: pw.TextStyle(
                              color: navy,
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      if (m.isConfidential) ...[
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: pw.BoxDecoration(
                            color: red,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'KONFIDENSIAL',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 7,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
          ],

          // Executive Document Title Banner
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: pw.BoxDecoration(
              color: navy,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MINUTES OF MEETING (MOM)',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 13.5,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        m.title,
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!hasLetterhead)
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (m.momCode.isNotEmpty)
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.white,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            m.momCode,
                            style: pw.TextStyle(
                              color: navy,
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      if (m.isConfidential) ...[
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: pw.BoxDecoration(
                            color: red,
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'KONFIDENSIAL',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 7,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),

          pw.SizedBox(height: 12),

          // Metadata grid
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: lightBg,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: border, width: 0.6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    _pdfMetaCell('Tanggal', AppFormatters.fullDate(m.heldAt)),
                    _pdfMetaCell(
                      'Kategori / Seri',
                      bundle.series?.name ??
                          AppFormatters.categoryLabel(m.templateType),
                    ),
                    _pdfMetaCell(
                      'Lokasi',
                      m.location.isEmpty ? '-' : m.location,
                    ),
                  ],
                ),
                if (bundle.participants.isNotEmpty ||
                    (speakerAnalysis != null &&
                        speakerAnalysis.effectiveCount > 0)) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    [
                      if (speakerAnalysis != null &&
                          speakerAnalysis.effectiveCount > 0)
                        'Jumlah Peserta (Deteksi Suara): ${speakerAnalysis.effectiveCount} orang',
                      if (bundle.participants.isNotEmpty)
                        'Peserta Hadir: ${bundle.participants.map((p) => p.department.isNotEmpty ? '${p.name} (${p.department})' : p.name).join(', ')}',
                    ].join('  |  '),
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ],
            ),
          ),

          if (m.executiveSummary.trim().isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle('1. RINGKASAN EKSEKUTIF', navy),
            pw.SizedBox(height: 6),
            pw.Text(
              m.executiveSummary.trim(),
              style: const pw.TextStyle(fontSize: 10, lineSpacing: 3),
            ),
          ],

          if (speakerAnalysis != null && speakerAnalysis.speakers.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle(
              'PEMBAHASAN PER PESERTA (${speakerAnalysis.effectiveCount} PESERTA TERDETEKSI)',
              navy,
            ),
            pw.SizedBox(height: 6),
            ...speakerAnalysis.speakers.map((s) {
              final dept = s.department.isNotEmpty ? ' (${s.department})' : '';
              final share =
                  s.talkSharePercent > 0 ? ' - Porsi bicara ~${s.talkSharePercent}%' : '';
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 6),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: border, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${s.displayName}$dept$share',
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    if (s.keyPoints.isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      ...s.keyPoints.map(
                        (pt) => pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 2),
                          child: pw.Text(
                            '- $pt',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ),
                    ],
                    if (s.stancesOrCommitments.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Komitmen/Sikap: ${s.stancesOrCommitments}',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontStyle: pw.FontStyle.italic,
                          color: slate,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],

          if (publicDecisions.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle('2. KEPUTUSAN FINAL', navy),
            pw.SizedBox(height: 6),
            ...List.generate(publicDecisions.length, (idx) {
              final d = publicDecisions[idx];
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.SizedBox(
                      width: 18,
                      child: pw.Text(
                        '${idx + 1}.',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        d.content,
                        style: const pw.TextStyle(fontSize: 10, lineSpacing: 2),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          if (publicRevisions.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle(
              'RINCIAN REVISI & PERUBAHAN (SEBELUM -> SESUDAH)',
              navy,
            ),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: border, width: 0.6),
              columnWidths: {
                0: const pw.FixedColumnWidth(24),
                1: const pw.FlexColumnWidth(2.0),
                2: const pw.FlexColumnWidth(2.2),
                3: const pw.FlexColumnWidth(3.0),
                4: const pw.FlexColumnWidth(1.3),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: navy),
                  children: [
                    _pdfTh('No'),
                    _pdfTh('Objek / Item'),
                    _pdfTh('Kondisi Awal'),
                    _pdfTh('Perubahan Menjadi'),
                    _pdfTh('PIC'),
                  ],
                ),
                ...List.generate(publicRevisions.length, (i) {
                  final r = publicRevisions[i];
                  final afterText = r.notes.isNotEmpty
                      ? '${r.afterState}\nCatatan: ${r.notes}'
                      : r.afterState;
                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isOdd ? lightBg : PdfColors.white,
                    ),
                    children: [
                      _pdfTd('${i + 1}', align: pw.TextAlign.center),
                      _pdfTd(r.displayHeader.replaceAll('—', '-')),
                      _pdfTd(r.beforeState.isNotEmpty ? r.beforeState : '-'),
                      _pdfTd(afterText),
                      _pdfTd(r.picName.isNotEmpty ? r.picName : '-'),
                    ],
                  );
                }),
              ],
            ),
          ],

          if (publicActions.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle('3. RENCANA TINDAK LANJUT (ACTION ITEMS)', navy),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: border, width: 0.6),
              columnWidths: {
                0: const pw.FixedColumnWidth(24),
                1: const pw.FlexColumnWidth(3.5),
                2: const pw.FlexColumnWidth(1.6),
                3: const pw.FlexColumnWidth(1.2),
                4: const pw.FlexColumnWidth(1.1),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: navy),
                  children: [
                    _pdfTh('No'),
                    _pdfTh('Tindak Lanjut'),
                    _pdfTh('PIC / Dept'),
                    _pdfTh('Tenggat'),
                    _pdfTh('Status'),
                  ],
                ),
                ...List.generate(publicActions.length, (i) {
                  final a = publicActions[i];
                  final due = a.action.dueDate != null
                      ? AppFormatters.shortDate(a.action.dueDate!)
                      : 'TBD';
                  final statusColor = a.isCompleted
                      ? green
                      : (a.isOverdueAt(DateTime.now()) ? red : amber);
                  final picCell = a.displayDepartment.isNotEmpty
                      ? '${a.displayPicName}\n(${a.displayDepartment})'
                      : a.displayPicName;
                  final taskCell = a.action.detail.isNotEmpty
                      ? '${a.action.title}\n${a.action.detail}'
                      : a.action.title;

                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i.isOdd ? lightBg : PdfColors.white,
                    ),
                    children: [
                      _pdfTd('${i + 1}', align: pw.TextAlign.center),
                      _pdfTd(taskCell),
                      _pdfTd(picCell),
                      _pdfTd(due, align: pw.TextAlign.center),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          AppFormatters.statusLabel(a.action.status),
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ],

          if (risks.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _pdfSectionTitle('4. RISIKO & HAMBATAN (BLOCKERS)', navy),
            pw.SizedBox(height: 4),
            ...risks.map(
              (r) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Text('- $r', style: const pw.TextStyle(fontSize: 9.5)),
              ),
            ),
          ],

          if (parking.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _pdfSectionTitle('5. PARKING LOT (AGENDA RAPAT BERIKUTNYA)', navy),
            pw.SizedBox(height: 4),
            ...parking.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child:
                    pw.Text('- $item', style: const pw.TextStyle(fontSize: 9.5)),
              ),
            ),
          ],

          pw.SizedBox(height: 24),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Disusun oleh,',
                    style: pw.TextStyle(fontSize: 9, color: slate),
                  ),
                  pw.SizedBox(height: 26),
                  pw.Text(
                    preparedByName.isNotEmpty ? preparedByName : 'Notulis / Manager',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (preparedByDept.isNotEmpty)
                    pw.Text(
                      preparedByDept,
                      style: pw.TextStyle(fontSize: 8.5, color: slate),
                    ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Status Dokumen: ${m.status == 'FINAL' ? 'FINAL' : 'DRAFT'}',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: m.status == 'FINAL' ? green : amber,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Dicetak: ${AppFormatters.dateTime(DateTime.now()).replaceAll('•', '|')}',
                    style: pw.TextStyle(fontSize: 8, color: slate),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    try {
      return await pdf.save();
    } catch (_) {
      if (logoImage != null) {
        // Fallback cleanly without logo if user uploaded an unsupported image codec
        return buildFormalPdf(
          bundle,
          companyName: companyName,
          companySubtitle: companySubtitle,
          preparedByName: preparedByName,
          preparedByDept: preparedByDept,
        );
      }
      rethrow;
    }
  }

  static pw.Widget _pdfSectionTitle(String title, PdfColor color) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 3),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: color, width: 1.2)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  static pw.Widget _pdfMetaCell(String label, String value) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 7.5,
              color: PdfColor.fromHex('#64748B'),
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  static pw.Widget _pdfTh(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  static pw.Widget _pdfTd(String text, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: const pw.TextStyle(fontSize: 8.5, lineSpacing: 1.5),
      ),
    );
  }

  static Future<void> shareWhatsAppText(String text, {String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }

  static Future<Directory> _ensurePdfArchiveDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'notula_pdfs'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Generates (or regenerates) a formal A4 PDF using the latest [profile]
  /// letterhead master data, stores it cleanly in local archive storage, and
  /// records its path & letterhead version in Drift.
  static Future<File> generateAndArchivePdf({
    required AppDatabase db,
    required MeetingDetailBundle bundle,
    required CompanyProfile profile,
  }) async {
    final bytes = await buildFormalPdf(
      bundle,
      companyName: profile.companyName,
      companySubtitle: profile.companySubtitle,
      companyLogoPath: profile.companyLogoPath,
      preparedByName: profile.managerName,
      preparedByDept: profile.managerDepartment,
    );
    final dir = await _ensurePdfArchiveDir();
    final safeCode = bundle.meeting.momCode
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final shortId = bundle.meeting.id.length >= 8
        ? bundle.meeting.id.substring(0, 8)
        : bundle.meeting.id;
    final fileName = '${safeCode.isEmpty ? 'MOM' : safeCode}_$shortId.pdf';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    await db.updateMeetingHeader(
      meetingId: bundle.meeting.id,
      lastPdfPath: file.path,
      lastPdfGeneratedAt: DateTime.now(),
      lastPdfLetterheadVersion: profile.letterheadVersion,
    );
    return file;
  }

  /// Batch-regenerates PDFs after letterhead master data changes.
  /// When [includeAllMeetings] is false, regenerates meetings that already had
  /// an archived PDF; when true, generates/updates PDFs for every stored meeting.
  static Future<int> regenerateAllPdfs({
    required AppDatabase db,
    required CompanyProfile profile,
    bool includeAllMeetings = false,
    void Function(int completed, int total)? onProgress,
  }) async {
    final summaries = await db.getMeetingsWithSummary();
    final targets = includeAllMeetings
        ? summaries
        : summaries
            .where((s) => s.meeting.lastPdfPath.trim().isNotEmpty)
            .toList();

    var done = 0;
    for (final s in targets) {
      final detail = await db.getMeetingDetail(s.meeting.id);
      if (detail != null) {
        await generateAndArchivePdf(
          db: db,
          bundle: detail,
          profile: profile,
        );
        done++;
        onProgress?.call(done, targets.length);
      }
    }
    return done;
  }

  static Future<File> shareFormalPdf(
    MeetingDetailBundle bundle, {
    AppDatabase? db,
    CompanyProfile? profile,
    String companyName = '',
    String companySubtitle = '',
    String companyLogoPath = '',
    String preparedByName = '',
    String preparedByDept = '',
    bool forceRegenerate = true,
  }) async {
    final effectiveProfile = profile ??
        CompanyProfile(
          companyName: companyName,
          companySubtitle: companySubtitle,
          companyLogoPath: companyLogoPath,
          managerName: preparedByName,
          managerDepartment: preparedByDept,
        );

    final File file;
    if (db != null) {
      final existingPath = bundle.meeting.lastPdfPath;
      final isUpToDate = !forceRegenerate &&
          existingPath.isNotEmpty &&
          File(existingPath).existsSync() &&
          bundle.meeting.lastPdfLetterheadVersion >=
              effectiveProfile.letterheadVersion;
      if (isUpToDate) {
        file = File(existingPath);
      } else {
        file = await generateAndArchivePdf(
          db: db,
          bundle: bundle,
          profile: effectiveProfile,
        );
      }
    } else {
      final bytes = await buildFormalPdf(
        bundle,
        companyName: effectiveProfile.companyName,
        companySubtitle: effectiveProfile.companySubtitle,
        companyLogoPath: effectiveProfile.companyLogoPath,
        preparedByName: effectiveProfile.managerName,
        preparedByDept: effectiveProfile.managerDepartment,
      );
      final tempDir = await getTemporaryDirectory();
      final safeCode = bundle.meeting.momCode
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final fileName =
          '${safeCode.isEmpty ? 'MOM' : safeCode}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      file = File(p.join(tempDir.path, fileName));
      await file.writeAsBytes(bytes, flush: true);
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'MOM — ${bundle.meeting.title}',
        text: 'Terlampir dokumen MOM: ${bundle.meeting.title}',
      ),
    );
    return file;
  }

  /// Resolves a chat-app friendly MIME type (WhatsApp / Telegram recognize
  /// `audio/mp4` for `.m4a` files so they appear as inline playable audio).
  static String resolveShareAudioMimeType(
    String filePath, {
    String storedMime = '',
  }) {
    final ext = p.extension(filePath).toLowerCase();
    return switch (ext) {
      '.m4a' || '.mp4' => 'audio/mp4',
      '.mp3' => 'audio/mpeg',
      '.ogg' || '.opus' => 'audio/ogg',
      '.wav' => 'audio/wav',
      '.aac' => 'audio/aac',
      '.flac' => 'audio/flac',
      '.webm' => 'audio/webm',
      _ => storedMime.trim().isEmpty || storedMime == 'audio/m4a'
          ? 'audio/mp4'
          : storedMime.trim(),
    };
  }

  /// Builds a clean, human-readable filename for sharing a voice note to chat apps.
  static String buildCleanVoiceNoteFileName(
    MeetingsTableData meeting,
    MeetingMediaTableData audio, {
    int index = 0,
    int total = 1,
  }) {
    final ext = p.extension(audio.localPath).toLowerCase();
    final safeExt = ext.isNotEmpty ? ext : '.m4a';
    final rawTitle = meeting.title.trim().isNotEmpty
        ? meeting.title.trim()
        : (meeting.momCode.isNotEmpty ? meeting.momCode : 'Rapat');
    final cleanTitle = rawTitle
        .replaceAll(RegExp(r'[^a-zA-Z0-9\s_-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final shortTitle = cleanTitle.isEmpty
        ? 'Rapat'
        : (cleanTitle.length > 36 ? cleanTitle.substring(0, 36) : cleanTitle);
    final datePart = AppFormatters.isoDate(meeting.heldAt);
    final suffix = total > 1 ? '_Part${index + 1}' : '';
    return 'NotulaAI_${shortTitle}_$datePart$suffix$safeExt';
  }

  /// Copies selected audio files into a shareable temporary directory with clean
  /// filenames so WhatsApp, Telegram, and other chat apps display them neatly.
  static Future<List<({File file, String mimeType})>> prepareVoiceNotesForShare({
    required MeetingsTableData meeting,
    required List<MeetingMediaTableData> audios,
    Directory? targetDir,
  }) async {
    final dir = targetDir ?? await getTemporaryDirectory();
    final shareSubDir = Directory(p.join(dir.path, 'notula_vn_share'));
    if (!await shareSubDir.exists()) {
      await shareSubDir.create(recursive: true);
    }

    final existingAudios = <MeetingMediaTableData>[];
    for (final a in audios) {
      if (await File(a.localPath).exists()) {
        existingAudios.add(a);
      }
    }
    if (existingAudios.isEmpty) {
      throw const FileSystemException('File rekaman suara tidak ditemukan di perangkat.');
    }

    final prepared = <({File file, String mimeType})>[];
    for (var i = 0; i < existingAudios.length; i++) {
      final a = existingAudios[i];
      final fileName = buildCleanVoiceNoteFileName(
        meeting,
        a,
        index: i,
        total: existingAudios.length,
      );
      final dest = File(p.join(shareSubDir.path, fileName));
      await File(a.localPath).copy(dest.path);
      prepared.add((
        file: dest,
        mimeType: resolveShareAudioMimeType(a.localPath, storedMime: a.mimeType),
      ));
    }
    return prepared;
  }

  /// Shares ONLY the audio/voice note file(s) to WhatsApp, Telegram, or any
  /// chat/messaging app — with zero MOM text attached.
  static Future<List<File>> shareVoiceNotesOnly({
    required MeetingsTableData meeting,
    required List<MeetingMediaTableData> audios,
  }) async {
    final prepared = await prepareVoiceNotesForShare(
      meeting: meeting,
      audios: audios,
    );
    final xFiles = prepared
        .map((e) => XFile(e.file.path, mimeType: e.mimeType))
        .toList();
    await SharePlus.instance.share(
      ShareParams(
        files: xFiles,
        subject: 'Voice Note — ${meeting.title}',
      ),
    );
    return prepared.map((e) => e.file).toList();
  }

  /// Opens WhatsApp chat directly to [phoneWa] with pre-filled [message].
  /// Falls back to system share sheet if no phone number is configured.
  static Future<bool> launchWhatsAppDirect({
    required String phoneWa,
    required String message,
  }) async {
    final normalized = AppFormatters.normalizeWaPhone(phoneWa);
    if (normalized.isEmpty) {
      await SharePlus.instance.share(ShareParams(text: message));
      return true;
    }
    final uri = Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    await SharePlus.instance.share(ShareParams(text: message));
    return true;
  }

  /// Builds an `.ics` calendar file for an Action Item deadline and opens share sheet.
  static Future<void> exportActionToCalendar(ActionItemWithContext item) async {
    final due = item.action.dueDate ?? DateTime.now().add(const Duration(days: 1));
    final y = due.year.toString().padLeft(4, '0');
    final mo = due.month.toString().padLeft(2, '0');
    final d = due.day.toString().padLeft(2, '0');
    final ics = '''BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//NotulaAI//MOM Action Tracker//ID
BEGIN:VEVENT
UID:${item.action.id}@notula.ai
DTSTAMP:$y$mo${d}T010000Z
DTSTART;VALUE=DATE:$y$mo$d
SUMMARY:[MOM] ${item.action.title}
DESCRIPTION:PIC: ${item.displayPicName} (${item.displayDepartment})\\nRapat: ${item.meeting?.title ?? '-'}\\n${item.action.detail}
END:VEVENT
END:VCALENDAR
''';
    final tempDir = await getTemporaryDirectory();
    final file = File(p.join(tempDir.path, 'deadline_${item.action.id.substring(0, 8)}.ics'));
    await file.writeAsString(ics, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/calendar')],
        subject: 'Deadline: ${item.action.title}',
      ),
    );
  }
}
