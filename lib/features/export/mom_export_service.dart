import 'dart:io';
import 'dart:typed_data';

import 'package:notula_ai/core/database/app_database.dart';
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
    String preparedByName = '',
    String preparedByDept = '',
  }) async {
    final m = bundle.meeting;
    final publicDecisions = bundle.decisions.where((d) => !d.isPrivate).toList();
    final publicActions =
        bundle.actions.where((a) => !a.action.isPrivate).toList();
    final risks = AppDatabase.decodeStringList(m.risksJson);
    final parking = AppDatabase.decodeStringList(m.parkingLotJson);
    final speakerAnalysis =
        SpeakerAnalysisResult.tryParseJsonString(m.speakerAnalysisJson);

    final navy = PdfColor.fromHex('#16325B');
    final slate = PdfColor.fromHex('#475569');
    final lightBg = PdfColor.fromHex('#F1F5F9');
    final border = PdfColor.fromHex('#CBD5E1');
    final red = PdfColor.fromHex('#DC2626');
    final green = PdfColor.fromHex('#059669');
    final amber = PdfColor.fromHex('#D97706');

    final pdf = pw.Document(
      title: 'MOM - ${m.title}',
      author: preparedByName.isNotEmpty ? preparedByName : 'NotulaAI',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 32, 32, 36),
        footer: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${m.momCode.isNotEmpty ? m.momCode : 'MOM'} | Dibuat dengan NotulaAI',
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
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: navy,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (companyName.trim().isNotEmpty)
                        pw.Text(
                          companyName.trim().toUpperCase(),
                          style: pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'MINUTES OF MEETING (MOM)',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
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

    return pdf.save();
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

  static Future<File> shareFormalPdf(
    MeetingDetailBundle bundle, {
    String companyName = '',
    String preparedByName = '',
    String preparedByDept = '',
  }) async {
    final bytes = await buildFormalPdf(
      bundle,
      companyName: companyName,
      preparedByName: preparedByName,
      preparedByDept: preparedByDept,
    );
    final tempDir = await getTemporaryDirectory();
    final safeCode = bundle.meeting.momCode
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName =
        '${safeCode.isEmpty ? 'MOM' : safeCode}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'MOM — ${bundle.meeting.title}',
        text: 'Terlampir dokumen MOM: ${bundle.meeting.title}',
      ),
    );
    return file;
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
