import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/actions/follow_up_sheet.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/mom_background_service.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';
import 'package:notula_ai/features/guide/app_guide_screen.dart';
import 'package:notula_ai/features/meetings/regenerate_mom_sheet.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_screen.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_service.dart';

class MeetingDetailScreen extends ConsumerStatefulWidget {
  const MeetingDetailScreen({
    super.key,
    required this.meetingId,
    this.showReviewBanner = false,
  });

  final String meetingId;
  final bool showReviewBanner;

  @override
  ConsumerState<MeetingDetailScreen> createState() =>
      _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends ConsumerState<MeetingDetailScreen> {
  bool _reviewBannerVisible = false;
  bool _isReprocessing = false;
  String _reprocessStep = '';
  bool _isScreenDimmed = true;

  Future<void> _toggleScreenDim() async {
    final next = !_isScreenDimmed;
    setState(() => _isScreenDimmed = next);
    await MomBackgroundService.setScreenDimmed(next);
  }

  // Audio playback state
  Timer? _playTimer;
  bool _isPlaying = false;
  String? _playingPath;
  int _positionMs = 0;
  int _durationMs = 0;
  double _playbackSpeed = 1.0;
  String? _draggingPath;
  double _dragPositionMs = 0;
  final Map<String, int> _probedDurationsMs = {};

  static const _speedSteps = [1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _reviewBannerVisible = widget.showReviewBanner;
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    ref.read(audioEngineProvider).stopPlayback();
    super.dispose();
  }

  void _ensureDurationProbed(MeetingMediaTableData audio) {
    if (audio.durationSec > 0 || _probedDurationsMs.containsKey(audio.localPath)) {
      return;
    }
    _probedDurationsMs[audio.localPath] = 0;
    ref.read(audioEngineProvider).getAudioDurationMs(audio.localPath).then((ms) {
      if (!mounted || ms <= 0) return;
      setState(() {
        _probedDurationsMs[audio.localPath] = ms;
      });
    });
  }

  int _resolveTrackDurationMs(MeetingMediaTableData audio) {
    if (_playingPath == audio.localPath && _durationMs > 0) {
      return _durationMs;
    }
    final probed = _probedDurationsMs[audio.localPath] ?? 0;
    if (probed > 0) return probed;
    if (audio.durationSec > 0) return audio.durationSec * 1000;
    return 0;
  }

  void _startPlaybackPolling() {
    final engine = ref.read(audioEngineProvider);
    _playTimer?.cancel();
    _playTimer = Timer.periodic(const Duration(milliseconds: 250), (_) async {
      final st = await engine.getPlaybackStatus();
      if (!mounted) return;
      if (_draggingPath != null) return;
      setState(() {
        _isPlaying = st.isPlaying;
        if (st.durationMs > 0) {
          _durationMs = st.durationMs;
          if (_playingPath != null) {
            _probedDurationsMs[_playingPath!] = st.durationMs;
          }
        }
        _positionMs = st.positionMs;
      });
      if (!st.isPlaying) {
        _playTimer?.cancel();
      }
    });
  }

  Future<void> _togglePlayAudio(String path, {int? seekMs}) async {
    final engine = ref.read(audioEngineProvider);
    if (_isPlaying && _playingPath == path && seekMs == null) {
      await engine.pausePlayback();
      _playTimer?.cancel();
      if (mounted) setState(() => _isPlaying = false);
      return;
    }
    try {
      final info = await engine.playAudio(
        path,
        seekMs: seekMs,
        speed: _playbackSpeed,
      );
      if (!mounted) return;
      setState(() {
        _isPlaying = true;
        _playingPath = path;
        if (info.durationMs > 0) {
          _durationMs = info.durationMs;
          _probedDurationsMs[path] = info.durationMs;
        }
        _positionMs = seekMs ?? info.positionMs;
      });
      _startPlaybackPolling();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat memutar audio: $e')),
      );
    }
  }

  Future<void> _seekAudioTo(String path, int targetMs) async {
    final clamped = targetMs < 0 ? 0 : targetMs;
    if (_playingPath == path) {
      final res = await ref.read(audioEngineProvider).seekPlayback(clamped);
      if (!mounted) return;
      setState(() {
        _positionMs = res?.positionMs ?? clamped;
        if ((res?.durationMs ?? 0) > 0) {
          _durationMs = res!.durationMs;
          _probedDurationsMs[path] = res.durationMs;
        }
      });
      return;
    }
    // Dragging slider on an unplayed track starts playing immediately at that timestamp
    await _togglePlayAudio(path, seekMs: clamped);
  }

  Future<void> _skipAudioBy(
    String path,
    int deltaMs,
    int totalDurationMs,
  ) async {
    final basePos = _playingPath == path ? _positionMs : 0;
    final rawTarget = basePos + deltaMs;
    final maxMs = totalDurationMs > 0 ? totalDurationMs : rawTarget;
    final target = rawTarget.clamp(0, maxMs < 0 ? 0 : maxMs);
    await _seekAudioTo(path, target);
  }

  Future<void> _cyclePlaybackSpeed() async {
    final idx = _speedSteps.indexOf(_playbackSpeed);
    final next = _speedSteps[(idx + 1) % _speedSteps.length];
    setState(() => _playbackSpeed = next);
    await ref.read(audioEngineProvider).setPlaybackSpeed(next);
  }

  String _buildPreviousMomContext(MeetingDetailBundle bundle) {
    final buf = StringBuffer();
    final m = bundle.meeting;
    if (m.executiveSummary.trim().isNotEmpty) {
      buf.writeln('Ringkasan sebelumnya: ${m.executiveSummary.trim()}');
    }
    if (bundle.decisions.isNotEmpty) {
      buf.writeln('Keputusan sebelumnya:');
      for (final d in bundle.decisions) {
        buf.writeln('- ${d.content}');
      }
    }
    final prevRevs =
        DetailedRevisionItem.parseJsonString(m.detailedRevisionsJson);
    if (prevRevs.isNotEmpty) {
      buf.writeln('Rincian revisi sebelumnya:');
      for (final r in prevRevs) {
        final before =
            r.beforeState.isNotEmpty ? ' (Sebelum: ${r.beforeState})' : '';
        buf.writeln('- ${r.displayHeader}$before -> ${r.afterState}');
      }
    }
    if (bundle.actions.isNotEmpty) {
      buf.writeln('Action Items sebelumnya:');
      for (final a in bundle.actions) {
        final detail =
            a.action.detail.isNotEmpty ? ' | Detail: ${a.action.detail}' : '';
        buf.writeln(
          '- ${a.action.title}$detail | PIC: ${a.displayPicName} | Status: ${a.action.status}',
        );
      }
    }
    if (m.transcriptText.trim().isNotEmpty) {
      final snippet = m.transcriptText.trim();
      buf.writeln(
        'Transkrip sebelumnya:\n${snippet.length > 3500 ? '${snippet.substring(0, 3500)}...' : snippet}',
      );
    }
    return buf.toString().trim();
  }

  Future<void> _reprocessWithAi(MeetingDetailBundle bundle) async {
    final input = await RegenerateMomSheet.show(context, bundle: bundle);
    if (input == null || !mounted) return;

    setState(() {
      _isReprocessing = true;
      _isScreenDimmed = true;
      _reprocessStep = 'Menyimpan lampiran tambahan & menyiapkan bahan AI...';
    });

    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    try {
      await MomBackgroundService.acquire(
        keepScreenDim: true,
        initialStep: 'Menyimpan lampiran tambahan & menyiapkan bahan AI...',
      );
      final db = ref.read(databaseProvider);

      // Persist newly added photos & voice notes so they remain attached to the meeting
      for (final img in input.newImages) {
        await db.addMeetingMedia(
          meetingId: bundle.meeting.id,
          mediaType: 'IMAGE',
          localPath: img.path,
          caption: img.label.isNotEmpty
              ? img.label
              : 'Foto tambahan (Regenerate MOM)',
          sizeBytes: img.sizeBytes,
          mimeType: img.mimeType,
        );
      }
      for (final aud in input.newAudios) {
        await db.addMeetingMedia(
          meetingId: bundle.meeting.id,
          mediaType: 'AUDIO',
          localPath: aud.path,
          caption: aud.label.isNotEmpty
              ? aud.label
              : 'Voice Note Tambahan (Regenerate MOM)',
          durationSec: aud.durationSec,
          sizeBytes: aud.sizeBytes,
          mimeType: aud.mimeType,
        );
      }

      final freshBundle =
          await db.getMeetingDetail(bundle.meeting.id) ?? bundle;
      final directory = await db.getAllActivePeople();
      final audios =
          freshBundle.media.where((m) => m.mediaType == 'AUDIO').toList();
      final images =
          freshBundle.media.where((m) => m.mediaType == 'IMAGE').toList();

      final previousContext = input.includePreviousMomContext
          ? _buildPreviousMomContext(freshBundle)
          : '';

      final extracted = await ref.read(aiOrchestratorProvider).extractMom(
            heldAt: freshBundle.meeting.heldAt,
            initialTitle: freshBundle.meeting.title,
            templateType: freshBundle.meeting.templateType,
            captureMode: freshBundle.meeting.captureMode,
            directoryPeople: directory,
            selectedParticipantIds:
                freshBundle.participants.map((p) => p.id).toList(),
            bookmarks: freshBundle.bookmarks,
            audioMedia: audios,
            imageMedia: images,
            manualNotes: input.includePreviousMomContext
                ? ''
                : freshBundle.meeting.executiveSummary,
            regenerationInstruction: input.extraNote,
            previousMomContext: previousContext,
            onProgress: (step) {
              MomBackgroundService.updateStep(step);
              if (mounted) setState(() => _reprocessStep = step);
            },
          );

      SpeakerAnalysisResult? enrichedSpeakers = extracted.speakerAnalysis;
      final autoMatchedIds = <String>{
        ...freshBundle.participants.map((p) => p.id),
      };
      if (enrichedSpeakers != null) {
        final updatedList = enrichedSpeakers.speakers.map((s) {
          final matchName = s.matchedPersonName.isNotEmpty
              ? s.matchedPersonName
              : s.speakerLabel;
          final matched = db.matchPersonByName(matchName, directory);
          if (matched != null) {
            autoMatchedIds.add(matched.id);
            return s.copyWith(
              matchedPersonName: matched.name,
              matchedPersonId: matched.id,
              department: s.department.isNotEmpty
                  ? s.department
                  : matched.department,
            );
          }
          return s;
        }).toList();
        enrichedSpeakers = SpeakerAnalysisResult(
          estimatedParticipantCount: enrichedSpeakers.effectiveCount,
          detectionNote: enrichedSpeakers.detectionNote,
          speakers: updatedList,
        );
      }

      final mappedActions = extracted.actionItems.map((item) {
        final matched = db.matchPersonByName(item.picName, directory);
        if (matched != null) autoMatchedIds.add(matched.id);
        return (
          title: item.title,
          detail: item.detail,
          picPersonId: matched?.id,
          picFallbackName: matched?.name ?? item.picName,
          department: item.department.isNotEmpty
              ? item.department
              : (matched?.department ?? ''),
          dueDate: item.parsedDueDate,
          priority: item.priority,
          isMyTask: item.isMyTask || (matched?.isSelf == true),
        );
      }).toList();

      await db.saveAiExtractionResult(
        meetingId: freshBundle.meeting.id,
        title: extracted.suggestedTitle,
        templateType: freshBundle.meeting.templateType,
        executiveSummary: extracted.executiveSummary,
        detailedRevisionsJson: DetailedRevisionItem.encodeJsonString(
          extracted.detailedRevisions,
        ),
        risks: extracted.risksAndBlockers,
        parkingLot: extracted.parkingLot,
        transcriptClean: extracted.transcriptClean,
        detectedSpeakerCount: enrichedSpeakers?.effectiveCount ?? 0,
        speakerAnalysisJson: enrichedSpeakers?.toJsonString() ?? '',
        autoMatchedParticipantIds: autoMatchedIds.toList(),
        decisions: extracted.decisions
            .map((d) => (content: d.content, timestampHint: d.timestampHint))
            .toList(),
        actionItems: mappedActions,
        preserveCompletedActions: input.preserveCompletedActions,
      );
      await ref.read(notificationServiceProvider).rescheduleAll();
      if (!mounted) return;
      setState(() {
        _isReprocessing = false;
        _reviewBannerVisible = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            extracted.detailedRevisions.isNotEmpty
                ? 'MOM berhasil di-regenerate (${extracted.detailedRevisions.length} rincian revisi & ${mappedActions.length} action item)!'
                : 'MOM berhasil di-regenerate oleh AI!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isReprocessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal regenerate MOM: $e')),
      );
    } finally {
      lockNotifier.release();
      await MomBackgroundService.release();
    }
  }

  Future<void> _finalizeMeeting(MeetingDetailBundle bundle) async {
    final db = ref.read(databaseProvider);
    final profile = ref.read(companyProfileProvider).asData?.value;
    await db.updateMeetingHeader(
      meetingId: bundle.meeting.id,
      status: 'FINAL',
    );
    if (profile?.autoDeleteAudioPolicy == 'after_final') {
      await db.deleteAudioFilesForMeeting(bundle.meeting.id);
    }
    await ref.read(notificationServiceProvider).rescheduleAll();
    if (!mounted) return;
    setState(() => _reviewBannerVisible = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          profile?.autoDeleteAudioPolicy == 'after_final'
              ? 'MOM difinalisasi & file audio dihapus otomatis demi privasi.'
              : 'MOM berhasil difinalisasi & pengingat aktif!',
        ),
      ),
    );
  }

  Future<void> _showWhatsAppShareSheet(MeetingDetailBundle bundle) async {
    final profile = ref.read(companyProfileProvider).asData?.value;
    var mode = WhatsAppMomFormat.fullMom;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final preview = MomExportService.formatForWhatsApp(
            bundle,
            mode: mode,
            companyName: profile?.companyName ?? '',
          );
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            maxChildSize: 0.94,
            minChildSize: 0.5,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bagikan MOM ke WhatsApp',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Catatan internal & item bertanda Privat otomatis disembunyikan.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<WhatsAppMomFormat>(
                      segments: const [
                        ButtonSegment(
                          value: WhatsAppMomFormat.fullMom,
                          label: Text('Lengkap'),
                        ),
                        ButtonSegment(
                          value: WhatsAppMomFormat.actionsOnly,
                          label: Text('Action'),
                        ),
                        ButtonSegment(
                          value: WhatsAppMomFormat.groupedByPic,
                          label: Text('Per PIC'),
                        ),
                        ButtonSegment(
                          value: WhatsAppMomFormat.perSpeaker,
                          label: Text('Per Suara'),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (v) =>
                          setModalState(() => mode = v.first),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: SingleChildScrollView(
                        controller: scrollCtrl,
                        child: SelectableText(
                          preview,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('Salin Teks'),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: preview),
                            );
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Teks MOM disalin ke clipboard.'),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('Kirim / Share'),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            await MomExportService.shareWhatsAppText(
                              preview,
                              subject: 'MOM — ${bundle.meeting.title}',
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _shareVoiceNotes(
    MeetingDetailBundle bundle,
    List<MeetingMediaTableData> targets,
  ) async {
    if (targets.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada rekaman suara untuk dibagikan.'),
        ),
      );
      return;
    }
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    try {
      await MomExportService.shareVoiceNotesOnly(
        meeting: bundle.meeting,
        audios: targets,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan voice note: $e')),
      );
    } finally {
      lockNotifier.release();
    }
  }

  Future<void> _exportPdf(
    MeetingDetailBundle bundle, {
    bool forceRegenerate = true,
  }) async {
    final profile = ref.read(companyProfileProvider).asData?.value ??
        const CompanyProfile();
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    try {
      await MomExportService.shareFormalPdf(
        bundle,
        db: ref.read(databaseProvider),
        profile: profile,
        forceRegenerate: forceRegenerate,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat PDF: $e')),
      );
    } finally {
      lockNotifier.release();
    }
  }

  Future<void> _regeneratePdfOnly(MeetingDetailBundle bundle) async {
    final profile = ref.read(companyProfileProvider).asData?.value ??
        const CompanyProfile();
    try {
      await MomExportService.generateAndArchivePdf(
        db: ref.read(databaseProvider),
        bundle: bundle,
        profile: profile,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: const Text(
            'PDF berhasil di-regenerate dengan kop & logo perusahaan terbaru!',
          ),
          action: SnackBarAction(
            label: 'Bagikan',
            textColor: Colors.white,
            onPressed: () => _exportPdf(bundle, forceRegenerate: false),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal regenerate PDF: $e')),
      );
    }
  }

  Future<void> _editHeaderDialog(MeetingDetailBundle bundle) async {
    final titleCtrl = TextEditingController(text: bundle.meeting.title);
    final locCtrl = TextEditingController(text: bundle.meeting.location);
    final sumCtrl =
        TextEditingController(text: bundle.meeting.executiveSummary);
    final notesCtrl =
        TextEditingController(text: bundle.meeting.internalNotes);
    var isConf = bundle.meeting.isConfidential;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Edit Ringkasan & Header MOM'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Judul Rapat'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: locCtrl,
                  decoration: const InputDecoration(labelText: 'Lokasi'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sumCtrl,
                  maxLines: 4,
                  decoration:
                      const InputDecoration(labelText: 'Ringkasan Eksekutif'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Pribadi Manager (Tidak Di-Share)',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tandai Konfidensial (BOD)'),
                  value: isConf,
                  onChanged: (v) => setModalState(() => isConf = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await ref.read(databaseProvider).updateMeetingHeader(
            meetingId: bundle.meeting.id,
            title: titleCtrl.text.trim(),
            location: locCtrl.text.trim(),
            executiveSummary: sumCtrl.text.trim(),
            internalNotes: notesCtrl.text.trim(),
            isConfidential: isConf,
          );
    }
  }

  Future<void> _upsertDecisionDialog(
    String meetingId, {
    DecisionsTableData? existing,
  }) async {
    final ctrl = TextEditingController(text: existing?.content ?? '');
    var isPrivate = existing?.isPrivate ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Keputusan' : 'Edit Keputusan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                maxLines: 3,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan keputusan final yang disepakati...',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Privat (jangan ikut di-share)'),
                value: isPrivate,
                onChanged: (v) => setModalState(() => isPrivate = v),
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  Navigator.pop(ctx, false);
                  await ref.read(databaseProvider).deleteDecision(existing.id);
                },
                child: const Text('Hapus'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertDecision(
            id: existing?.id,
            meetingId: meetingId,
            content: ctrl.text.trim(),
            isPrivate: isPrivate,
          );
    }
  }

  Future<void> _upsertRevisionDialog(
    MeetingDetailBundle bundle, {
    int? editIndex,
  }) async {
    final current = DetailedRevisionItem.parseJsonString(
      bundle.meeting.detailedRevisionsJson,
    );
    final existing =
        (editIndex != null && editIndex >= 0 && editIndex < current.length)
            ? current[editIndex]
            : null;

    final topicCtrl = TextEditingController(text: existing?.topic ?? '');
    final refCtrl = TextEditingController(text: existing?.itemRef ?? '');
    final beforeCtrl = TextEditingController(text: existing?.beforeState ?? '');
    final afterCtrl = TextEditingController(text: existing?.afterState ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final picCtrl = TextEditingController(text: existing?.picName ?? '');
    var isPrivate = existing?.isPrivate ?? false;

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null
                          ? 'Tambah Rincian Revisi'
                          : 'Edit Rincian Revisi',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (existing != null)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                        ),
                        onPressed: () => Navigator.pop(ctx, 'delete'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: topicCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Objek / Dokumen *',
                          hintText: 'Contoh: Google Form',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: refCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Item / Nomor',
                          hintText: 'Soal No. 1',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: beforeCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Kondisi Awal / Sebelum (Opsional)',
                    hintText: 'Contoh: Format pertanyaan isian singkat',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: afterCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Diubah Menjadi / Ketentuan Final *',
                    hintText: 'Contoh: Diubah menjadi soal skala rating 1 s/d 10',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Catatan / Alasan (Opsional)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: picCtrl,
                        decoration: const InputDecoration(
                          labelText: 'PIC',
                        ),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Privat (jangan ikut di-share)'),
                  value: isPrivate,
                  onChanged: (v) => setModalState(() => isPrivate = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonBg(ctx),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx, 'save'),
                    child: const Text('Simpan Rincian Revisi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (action == 'delete' && editIndex != null) {
      final next = List<DetailedRevisionItem>.from(current)..removeAt(editIndex);
      await ref.read(databaseProvider).updateMeetingHeader(
            meetingId: bundle.meeting.id,
            detailedRevisionsJson: DetailedRevisionItem.encodeJsonString(next),
          );
    } else if (action == 'save' && afterCtrl.text.trim().isNotEmpty) {
      final item = DetailedRevisionItem(
        topic: topicCtrl.text.trim().isNotEmpty
            ? topicCtrl.text.trim()
            : 'Perubahan Umum',
        itemRef: refCtrl.text.trim(),
        beforeState: beforeCtrl.text.trim(),
        afterState: afterCtrl.text.trim(),
        notes: notesCtrl.text.trim(),
        picName: picCtrl.text.trim(),
        isPrivate: isPrivate,
      );
      final next = List<DetailedRevisionItem>.from(current);
      if (editIndex != null && editIndex >= 0 && editIndex < next.length) {
        next[editIndex] = item;
      } else {
        next.add(item);
      }
      await ref.read(databaseProvider).updateMeetingHeader(
            meetingId: bundle.meeting.id,
            detailedRevisionsJson: DetailedRevisionItem.encodeJsonString(next),
          );
    }
  }

  Future<void> _upsertActionDialog(
    String meetingId, {
    ActionItemWithContext? existing,
  }) async {
    final people = await ref.read(databaseProvider).getAllActivePeople();
    if (!mounted) return;

    final titleCtrl =
        TextEditingController(text: existing?.action.title ?? '');
    final detailCtrl =
        TextEditingController(text: existing?.action.detail ?? '');
    final fallbackPicCtrl =
        TextEditingController(text: existing?.action.picFallbackName ?? '');
    final deptCtrl =
        TextEditingController(text: existing?.action.department ?? '');

    String? selectedPersonId = existing?.action.picPersonId;
    DateTime? dueDate = existing?.action.dueDate;
    String priority = existing?.action.priority ?? 'MEDIUM';
    String status = existing?.action.status ?? 'OPEN';
    bool isMyTask = existing?.action.isMyTask ?? false;
    bool isPrivate = existing?.action.isPrivate ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null
                          ? 'Tambah Action Item'
                          : 'Edit Action Item',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (existing != null)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx, false);
                          await ref
                              .read(databaseProvider)
                              .deleteActionItem(existing.action.id);
                          await ref
                              .read(notificationServiceProvider)
                              .rescheduleAll();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tugas / Tindak Lanjut *',
                    hintText: 'Contoh: Kirim revisi RAB pengadaan server',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: detailCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Detail / Kriteria Selesai (Opsional)',
                  ),
                ),
                const SizedBox(height: 10),
                if (people.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: people.any((p) => p.id == selectedPersonId)
                        ? selectedPersonId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih PIC dari Direktori',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Ketik nama PIC manual di bawah'),
                      ),
                      ...people.map(
                        (p) => DropdownMenuItem<String?>(
                          value: p.id,
                          child: Text(
                            '${p.name}${p.department.isNotEmpty ? ' (${p.department})' : ''}${p.isSelf ? ' • Saya' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setModalState(() {
                        selectedPersonId = val;
                        final p = people.where((x) => x.id == val).firstOrNull;
                        if (p != null) {
                          fallbackPicCtrl.text = p.name;
                          deptCtrl.text = p.department;
                          isMyTask = p.isSelf;
                        }
                      });
                    },
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fallbackPicCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Nama PIC'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: deptCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Departemen'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today_rounded, size: 16),
                        label: Text(
                          dueDate == null
                              ? 'Pilih Tenggat'
                              : AppFormatters.shortDate(dueDate!),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dueDate ??
                                DateTime.now().add(const Duration(days: 3)),
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => dueDate = picked);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: priority,
                        decoration:
                            const InputDecoration(labelText: 'Prioritas'),
                        items: const [
                          DropdownMenuItem(value: 'HIGH', child: Text('Tinggi')),
                          DropdownMenuItem(
                            value: 'MEDIUM',
                            child: Text('Sedang'),
                          ),
                          DropdownMenuItem(value: 'LOW', child: Text('Rendah')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => priority = v);
                        },
                      ),
                    ),
                  ],
                ),
                if (existing != null) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'OPEN', child: Text('Terbuka')),
                      DropdownMenuItem(
                        value: 'IN_PROGRESS',
                        child: Text('Dikerjakan'),
                      ),
                      DropdownMenuItem(
                        value: 'WAITING',
                        child: Text('Menunggu'),
                      ),
                      DropdownMenuItem(value: 'DONE', child: Text('Selesai')),
                      DropdownMenuItem(
                        value: 'CANCELLED',
                        child: Text('Dibatalkan'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => status = v);
                    },
                  ),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ini Tugas Saya (My Action)'),
                  value: isMyTask,
                  onChanged: (v) => setModalState(() => isMyTask = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tandai Privat (Jangan ikut di-share)'),
                  value: isPrivate,
                  onChanged: (v) => setModalState(() => isPrivate = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Simpan Action Item'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertActionItem(
            id: existing?.action.id,
            meetingId: meetingId,
            picPersonId: selectedPersonId,
            picFallbackName: fallbackPicCtrl.text.trim(),
            department: deptCtrl.text.trim(),
            title: titleCtrl.text.trim(),
            detail: detailCtrl.text.trim(),
            dueDate: dueDate,
            priority: priority,
            status: status,
            isMyTask: isMyTask,
            isPrivate: isPrivate,
          );
      await ref.read(notificationServiceProvider).rescheduleAll();
    }
  }

  Future<void> _relabelSpeakerDialog(
    MeetingDetailBundle bundle,
    SpeakerAnalysisResult analysis,
    int speakerIndex,
  ) async {
    final people = await ref.read(databaseProvider).getAllActivePeople();
    if (!mounted) return;
    final target = analysis.speakers[speakerIndex];
    final nameCtrl = TextEditingController(text: target.displayName);
    final deptCtrl = TextEditingController(text: target.department);
    String? selectedPersonId = target.matchedPersonId;
    bool isSelf = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Identifikasi Pembicara (${target.speakerLabel})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (target.voiceCharacteristics.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Ciri suara: ${target.voiceCharacteristics}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (people.isNotEmpty)
                DropdownButtonFormField<String?>(
                  initialValue: people.any((p) => p.id == selectedPersonId)
                      ? selectedPersonId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Cocokkan ke Kontak Direktori',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tulis nama manual di bawah'),
                    ),
                    ...people.map(
                      (p) => DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text(
                          '${p.name}${p.department.isNotEmpty ? ' (${p.department})' : ''}${p.isSelf ? ' • Saya' : ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    setModalState(() {
                      selectedPersonId = val;
                      final p = people.where((x) => x.id == val).firstOrNull;
                      if (p != null) {
                        nameCtrl.text = p.name;
                        deptCtrl.text = p.department;
                        isSelf = p.isSelf;
                      }
                    });
                  },
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pembicara',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: deptCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Departemen',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Simpan Identitas Pembicara'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final newName = nameCtrl.text.trim();
      final newDept = deptCtrl.text.trim();
      final updatedSpeakers = List<SpeakerContribution>.from(analysis.speakers);
      updatedSpeakers[speakerIndex] = target.copyWith(
        matchedPersonName: newName,
        matchedPersonId: selectedPersonId,
        department: newDept,
        matchConfidence: 'HIGH',
      );
      final updatedAnalysis = SpeakerAnalysisResult(
        estimatedParticipantCount: analysis.effectiveCount,
        detectionNote: analysis.detectionNote,
        speakers: updatedSpeakers,
      );
      await ref.read(databaseProvider).relabelDetectedSpeaker(
            meetingId: bundle.meeting.id,
            oldSpeakerLabel: target.displayName,
            updatedSpeakerAnalysisJson: updatedAnalysis.toJsonString(),
            newDisplayName: newName,
            personId: selectedPersonId,
            department: newDept,
            isSelf: isSelf,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(meetingDetailProvider(widget.meetingId));

    return detailAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Detail MOM')),
        body: Center(child: Text('Error: $e')),
      ),
      data: (bundle) {
        if (bundle == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail MOM')),
            body: const Center(child: Text('Rapat tidak ditemukan.')),
          );
        }

        final m = bundle.meeting;
        final profile = ref.watch(companyProfileProvider).asData?.value ??
            const CompanyProfile();
        final isPdfOutdated = m.lastPdfPath.trim().isNotEmpty &&
            m.lastPdfLetterheadVersion < profile.letterheadVersion;
        final risks = AppDatabase.decodeStringList(m.risksJson);
        final parking = AppDatabase.decodeStringList(m.parkingLotJson);
        final detailedRevisions = DetailedRevisionItem.parseJsonString(
          m.detailedRevisionsJson,
        );
        final speakerAnalysis =
            SpeakerAnalysisResult.tryParseJsonString(m.speakerAnalysisJson);
        final audios =
            bundle.media.where((e) => e.mediaType == 'AUDIO').toList();
        for (final a in audios) {
          _ensureDurationProbed(a);
        }
        final images =
            bundle.media.where((e) => e.mediaType == 'IMAGE').toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              m.momCode.isNotEmpty ? m.momCode : 'Detail MOM',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            actions: [
              const GuideHelpButton(initialTopic: GuideTopic.audioAndRegenerate),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'reprocess':
                      await _reprocessWithAi(bundle);
                    case 'wifi_share':
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WifiSyncScreen(
                              initialTab: 0,
                              preselectedMeetingIds: {m.id},
                              initialTransferMode:
                                  WifiSyncTransferMode.momAndAudio,
                            ),
                          ),
                        );
                      }
                    case 'share_voice_note':
                      await _shareVoiceNotes(bundle, audios);
                    case 'wifi_share_audio':
                      if (context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WifiSyncScreen(
                              initialTab: 0,
                              preselectedMeetingIds: {m.id},
                              initialTransferMode:
                                  WifiSyncTransferMode.audioOnly,
                            ),
                          ),
                        );
                      }
                    case 'edit_header':
                      await _editHeaderDialog(bundle);
                    case 'regenerate_pdf':
                      await _regeneratePdfOnly(bundle);
                    case 'delete_audio':
                      await ref
                          .read(databaseProvider)
                          .deleteAudioFilesForMeeting(m.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('File rekaman audio dihapus demi privasi.'),
                          ),
                        );
                      }
                    case 'delete_meeting':
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Hapus MOM Rapat?'),
                          content: const Text(
                            'Seluruh keputusan, action item, dan lampiran rapat ini akan dihapus permanen.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Hapus'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await ref.read(databaseProvider).deleteMeeting(m.id);
                        await ref
                            .read(notificationServiceProvider)
                            .rescheduleAll();
                        if (context.mounted) Navigator.of(context).pop();
                      }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'reprocess',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.auto_awesome_rounded),
                      title: Text('Regenerate MOM (Note / Foto / VN)'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'wifi_share',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.wifi_tethering_rounded),
                      title: Text('Sync MOM & Audio via Wi-Fi'),
                    ),
                  ),
                  if (audios.isNotEmpty)
                    const PopupMenuItem(
                      value: 'share_voice_note',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.audio_file_rounded),
                        title: Text('Bagikan Voice Note Saja (WA / Telegram)'),
                      ),
                    ),
                  if (audios.isNotEmpty)
                    const PopupMenuItem(
                      value: 'wifi_share_audio',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.graphic_eq_rounded),
                        title: Text('Kirim Rekaman Suara Saja (Wi-Fi)'),
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'edit_header',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit Header & Ringkasan'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'regenerate_pdf',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.autorenew_rounded),
                      title: Text('Regenerate PDF (Kop Terbaru)'),
                    ),
                  ),
                  if (audios.isNotEmpty)
                    const PopupMenuItem(
                      value: 'delete_audio',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.mic_off_rounded),
                        title: Text('Hapus File Audio Saja (Privasi)'),
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'delete_meeting',
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                      title: Text(
                        'Hapus Rapat Ini',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                children: [
                  // 30-Second Review Banner
                  if (_reviewBannerVisible || m.status != 'FINAL')
                    Card(
                      color: AppColors.tealAccent(context).withValues(alpha: 0.14),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.fact_check_rounded,
                              color: AppColors.tealAccent(context),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Review Cepat 30 Detik (DRAFT)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    'Cek PIC, tanggal deadline, & item privat — lalu ketuk "Finalisasi" sebelum dibagikan ke BOD/Manager.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: AppColors.accentTeal,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _finalizeMeeting(bundle),
                              child: const Text('Final'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_reviewBannerVisible || m.status != 'FINAL')
                    const SizedBox(height: 12),

                  // Outdated PDF Letterhead Banner (auto-appears when master kop PDF changes!)
                  if (isPdfOutdated) ...[
                    Card(
                      color: AppColors.warningAccent(context)
                          .withValues(alpha: 0.14),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              color: AppColors.warningAccent(context),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Data Master Kop PDF Berubah',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'PDF terakhir rapat ini memakai kop/logo lama. Regenerate agar sesuai kop terbaru.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: AppColors.warning,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _regeneratePdfOnly(bundle),
                              child: const Text('Regenerate'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Title & Metadata Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  bundle.series?.name ??
                                      AppFormatters.categoryLabel(m.templateType),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (m.isConfidential)
                                const Chip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: Icon(
                                    Icons.lock_rounded,
                                    size: 14,
                                    color: AppColors.danger,
                                  ),
                                  label: Text(
                                    'Konfidensial',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              Text(
                                m.status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: m.status == 'FINAL'
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            m.title,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppFormatters.fullDate(m.heldAt)}${m.location.isNotEmpty ? ' • ${m.location}' : ''}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          if (bundle.participants.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: bundle.participants
                                  .map(
                                    (p) => Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        p.name,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          if (m.executiveSummary.trim().isNotEmpty) ...[
                            const Divider(height: 20),
                            const Text(
                              'RINGKASAN EKSEKUTIF',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              m.executiveSummary.trim(),
                              style: const TextStyle(fontSize: 14, height: 1.45),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _ChipTag(
                                text: '${bundle.decisions.length} Keputusan',
                                color: AppColors.infoAccent(context),
                              ),
                              if (detailedRevisions.isNotEmpty)
                                _ChipTag(
                                  text: '${detailedRevisions.length} Revisi',
                                  color: AppColors.bodAccent(context),
                                ),
                              _ChipTag(
                                text: '${bundle.actions.length} Action',
                                color: AppColors.tealAccent(context),
                              ),
                              if (audios.isNotEmpty)
                                _ChipTag(
                                  text: '${audios.length} Audio',
                                  color: AppColors.primaryAccent(context),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Clear Labelled Quick Action Bar
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionPill(
                          icon: Icons.auto_awesome_rounded,
                          label: 'Regenerate',
                          color: AppColors.bodAccent(context),
                          onTap: () => _reprocessWithAi(bundle),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _QuickActionPill(
                          icon: Icons.wifi_tethering_rounded,
                          label: 'Sync Wi-Fi',
                          color: AppColors.infoAccent(context),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => WifiSyncScreen(
                                  initialTab: 0,
                                  preselectedMeetingIds: {m.id},
                                  initialTransferMode:
                                      WifiSyncTransferMode.momAndAudio,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _QuickActionPill(
                          icon: Icons.edit_outlined,
                          label: 'Edit MOM',
                          color: AppColors.primaryAccent(context),
                          onTap: () => _editHeaderDialog(bundle),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: m.status != 'FINAL'
                            ? _QuickActionPill(
                                icon: Icons.verified_outlined,
                                label: 'Finalisasi',
                                color: AppColors.tealAccent(context),
                                onTap: () => _finalizeMeeting(bundle),
                              )
                            : _QuickActionPill(
                                icon: Icons.autorenew_rounded,
                                label: 'Kop PDF',
                                color: AppColors.tealAccent(context),
                                onTap: () => _regeneratePdfOnly(bundle),
                              ),
                      ),
                    ],
                  ),

                  // Interactive Seekable Audio Player + Direct Wi-Fi Audio Share + Bookmarks
                  if (audios.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  color: AppColors.primaryAccent(context),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Rekaman Suara (${audios.length})',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (audios.length > 1) ...[
                                  FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.share_rounded,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Share Semua',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                    onPressed: () =>
                                        _shareVoiceNotes(bundle, audios),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.wifi_tethering_rounded,
                                    size: 15,
                                  ),
                                  label: const Text(
                                    'Wi-Fi',
                                    style: TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => WifiSyncScreen(
                                          initialTab: 0,
                                          preselectedMeetingIds: {m.id},
                                          initialTransferMode:
                                              WifiSyncTransferMode.audioOnly,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ...audios.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final a = entry.value;
                              final isActiveTrack = _playingPath == a.localPath;
                              final playingThis = _isPlaying && isActiveTrack;
                              final isDraggingThis =
                                  _draggingPath == a.localPath;
                              final totalMs = _resolveTrackDurationMs(a);
                              final livePosMs = isDraggingThis
                                  ? _dragPositionMs.round()
                                  : (isActiveTrack ? _positionMs : 0);
                              final maxSlider =
                                  totalMs > 0 ? totalMs.toDouble() : 1.0;
                              final sliderVal = totalMs > 0
                                  ? livePosMs
                                      .clamp(0, totalMs)
                                      .toDouble()
                                  : 0.0;

                              return Container(
                                margin: EdgeInsets.only(
                                  bottom: idx < audios.length - 1 ? 10 : 0,
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.38),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                a.caption.trim().isNotEmpty
                                                    ? a.caption.trim()
                                                    : (idx == 0
                                                        ? 'Rekaman Utama Rapat'
                                                        : 'Rekaman Audio #${idx + 1}'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                AppFormatters.fileSize(
                                                  a.sizeBytes,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Tooltip(
                                          message:
                                              'Bagikan voice note saja ke WhatsApp, Telegram, atau aplikasi chat lain',
                                          child: FilledButton.tonalIcon(
                                            style: FilledButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 6,
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.share_rounded,
                                              size: 15,
                                            ),
                                            label: const Text(
                                              'Share WA / TG',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            onPressed: () =>
                                                _shareVoiceNotes(bundle, [a]),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 4,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 7,
                                        ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                          overlayRadius: 16,
                                        ),
                                      ),
                                      child: Slider(
                                        value: sliderVal,
                                        min: 0,
                                        max: maxSlider,
                                        activeColor:
                                            AppColors.primaryAccent(context),
                                        onChanged: totalMs > 0
                                            ? (val) {
                                                setState(() {
                                                  _draggingPath = a.localPath;
                                                  _dragPositionMs = val;
                                                });
                                              }
                                            : null,
                                        onChangeEnd: totalMs > 0
                                            ? (val) async {
                                                setState(() {
                                                  _draggingPath = null;
                                                });
                                                await _seekAudioTo(
                                                  a.localPath,
                                                  val.round(),
                                                );
                                              }
                                            : null,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            AppFormatters.duration(
                                              livePosMs ~/ 1000,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            totalMs > 0
                                                ? AppFormatters.duration(
                                                    totalMs ~/ 1000,
                                                  )
                                                : '--:--',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          icon: const Icon(
                                            Icons.replay_10_rounded,
                                            size: 19,
                                          ),
                                          label: const Text(
                                            '-15d',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                          onPressed: () => _skipAudioBy(
                                            a.localPath,
                                            -15000,
                                            totalMs,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        FilledButton(
                                          style: FilledButton.styleFrom(
                                            shape: const CircleBorder(),
                                            padding: const EdgeInsets.all(12),
                                            backgroundColor:
                                                AppColors.primaryButtonBg(
                                              context,
                                            ),
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () =>
                                              _togglePlayAudio(a.localPath),
                                          child: Icon(
                                            playingThis
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          icon: const Icon(
                                            Icons.forward_10_rounded,
                                            size: 19,
                                          ),
                                          label: const Text(
                                            '+15d',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                          onPressed: () => _skipAudioBy(
                                            a.localPath,
                                            15000,
                                            totalMs,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text(
                                            '${_playbackSpeed}x',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          onPressed: _cyclePlaybackSpeed,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                            if (bundle.bookmarks.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              const Text(
                                'Lompat ke Momen Ditandai:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: bundle.bookmarks.map((b) {
                                  return ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    avatar: const Icon(
                                      Icons.bookmark_rounded,
                                      size: 15,
                                    ),
                                    label: Text(
                                      '${AppFormatters.duration(b.offsetSec)} ${b.tag}${b.note.isNotEmpty ? ': ${b.note}' : ''}',
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    onPressed: () => _togglePlayAudio(
                                      audios.first.localPath,
                                      seekMs: b.offsetSec * 1000,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Speaker Voice Analysis & Per-Participant Discussion Card
                  if (speakerAnalysis != null && speakerAnalysis.hasData) ...[
                    const SizedBox(height: 14),
                    _SpeakerAnalysisCard(
                      analysis: speakerAnalysis,
                      onIdentifySpeaker: (idx) => _relabelSpeakerDialog(
                        bundle,
                        speakerAnalysis,
                        idx,
                      ),
                    ),
                  ],

                  // Key Decisions Section
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Keputusan Final (${bundle.decisions.length})',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah'),
                        onPressed: () => _upsertDecisionDialog(m.id),
                      ),
                    ],
                  ),
                  if (bundle.decisions.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Belum ada keputusan final tercatat.',
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: bundle.decisions.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final d = entry.value;
                          return Column(
                            children: [
                              if (idx > 0) const Divider(height: 1),
                              ListTile(
                                leading: CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.primaryAccent(context)
                                      .withValues(alpha: 0.16),
                                  child: Text(
                                    '${idx + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryAccent(context),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  d.content,
                                  style: const TextStyle(fontSize: 14),
                                ),
                                subtitle: d.isPrivate ||
                                        d.timestampHint.isNotEmpty
                                    ? Text(
                                        [
                                          if (d.timestampHint.isNotEmpty)
                                            'Menit ${d.timestampHint}',
                                          if (d.isPrivate) 'Privat (tidak di-share)',
                                        ].join(' • '),
                                        style: const TextStyle(fontSize: 11.5),
                                      )
                                    : null,
                                trailing: const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                ),
                                onTap: () => _upsertDecisionDialog(
                                  m.id,
                                  existing: d,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),

                  // Detailed Revisions & Changes (Before -> After) Section
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rincian Revisi & Perubahan (${detailedRevisions.length})',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah'),
                        onPressed: () => _upsertRevisionDialog(bundle),
                      ),
                    ],
                  ),
                  if (detailedRevisions.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Belum ada poin revisi spesifik (dari apa → menjadi apa). Gunakan tombol ✨ Regenerate MOM di atas atau "+ Tambah" untuk merinci.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    ...detailedRevisions.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final rev = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _upsertRevisionDialog(
                              bundle,
                              editIndex: idx,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(13),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            _ChipTag(
                                              text: rev.topic,
                                              color: AppColors.primaryAccent(
                                                context,
                                              ),
                                            ),
                                            if (rev.itemRef.isNotEmpty)
                                              _ChipTag(
                                                text: rev.itemRef,
                                                color: AppColors.bodAccent(
                                                  context,
                                                ),
                                              ),
                                            if (rev.picName.isNotEmpty)
                                              _ChipTag(
                                                text: 'PIC: ${rev.picName}',
                                                color: AppColors.tealAccent(
                                                  context,
                                                ),
                                              ),
                                            if (rev.isPrivate)
                                              const _ChipTag(
                                                text: 'PRIVAT',
                                                color: Color(0xFF94A3B8),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                  if (rev.beforeState.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.remove_circle_outline_rounded,
                                          size: 15,
                                          color: AppColors.dangerAccent(context),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            'Sebelum: ${rev.beforeState}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 15,
                                        color: AppColors.successAccent(context),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Menjadi: ${rev.afterState}',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (rev.notes.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      'Catatan: ${rev.notes}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),

                  // Action Items Section
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Action Items (${bundle.actions.length})',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah'),
                        onPressed: () => _upsertActionDialog(m.id),
                      ),
                    ],
                  ),
                  if (bundle.actions.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Belum ada Action Item. Tambahkan agar hasil rapat benar-benar tereksekusi.',
                          style: TextStyle(
                            fontSize: 13,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    ...bundle.actions.map((item) {
                      final badge =
                          AppFormatters.deadlineBadge(item.action.dueDate);
                      final badgeColor = item.isCompleted
                          ? AppColors.successAccent(context)
                          : (badge.isOverdue
                              ? AppColors.dangerAccent(context)
                              : (badge.isToday
                                  ? AppColors.warningAccent(context)
                                  : AppColors.infoAccent(context)));

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _upsertActionDialog(
                              m.id,
                              existing: item,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Checkbox(
                                        value: item.isCompleted,
                                        onChanged: (v) async {
                                          await ref
                                              .read(databaseProvider)
                                              .updateActionStatus(
                                                item.action.id,
                                                v == true ? 'DONE' : 'OPEN',
                                              );
                                          await ref
                                              .read(notificationServiceProvider)
                                              .rescheduleAll();
                                        },
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.action.title,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.5,
                                                decoration: item.isCompleted
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                            if (item.action.detail.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 3,
                                                ),
                                                child: Text(
                                                  item.action.detail,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _ChipTag(
                                                  text:
                                                      'PIC: ${item.displayPicName}${item.displayDepartment.isNotEmpty ? ' (${item.displayDepartment})' : ''}',
                                                  color: item.action.isMyTask
                                                      ? AppColors.primaryAccent(context)
                                                      : AppColors.tealAccent(context),
                                                ),
                                                _ChipTag(
                                                  text: badge.label,
                                                  color: badgeColor,
                                                ),
                                                if (item.action.priority ==
                                                    'HIGH')
                                                  _ChipTag(
                                                    text: 'PRIORITAS',
                                                    color: AppColors.dangerAccent(context),
                                                  ),
                                                if (item.action.isPrivate)
                                                  const _ChipTag(
                                                    text: 'PRIVAT',
                                                    color: Color(0xFF94A3B8),
                                                  ),
                                                if (item.action
                                                        .carriedFromActionId !=
                                                    null)
                                                  _ChipTag(
                                                    text: 'CARRY-OVER',
                                                    color: AppColors.warningAccent(context),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        icon: const Icon(
                                          Icons.event_available_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Kalender'),
                                        onPressed: () => MomExportService
                                            .exportActionToCalendar(item),
                                      ),
                                      const SizedBox(width: 4),
                                      FilledButton.tonalIcon(
                                        icon: const Icon(
                                          Icons.chat_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          item.followUpCount > 0
                                              ? 'Follow-Up (${item.followUpCount}x)'
                                              : 'Follow-Up WA',
                                        ),
                                        style: FilledButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        onPressed: () {
                                          showModalBottomSheet<void>(
                                            context: context,
                                            isScrollControlled: true,
                                            showDragHandle: true,
                                            shape: const RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.vertical(
                                                top: Radius.circular(24),
                                              ),
                                            ),
                                            builder: (_) =>
                                                FollowUpSheet(item: item),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),

                  // Risks & Blockers
                  if (risks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.report_problem_outlined,
                                  color: AppColors.warning,
                                  size: 18,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Risiko & Hambatan (Blockers)',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ...risks.map(
                              (r) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $r'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Parking Lot
                  if (parking.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Parking Lot (Agenda Rapat Berikutnya)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            ...parking.map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $p'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Private Manager Internal Notes
                  if (m.internalNotes.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Card(
                      color: AppColors.bodAccent(context).withValues(alpha: 0.12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.visibility_off_rounded,
                                  size: 16,
                                  color: AppColors.bodAccent(context),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Catatan Pribadi Manager (Tidak Di-Share)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.bodAccent(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(m.internalNotes.trim()),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Whiteboard photos gallery
                  if (images.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Foto Whiteboard & Lampiran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 110,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final f = File(images[i].localPath);
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: f.existsSync()
                                ? Image.file(
                                    f,
                                    width: 140,
                                    height: 110,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 140,
                                    height: 110,
                                    color: Colors.grey.shade300,
                                    child: const Icon(Icons.broken_image),
                                  ),
                          );
                        },
                      ),
                    ),
                  ],

                  // Expandable Clean Transcript
                  if (m.transcriptText.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: ExpansionTile(
                        title: const Text(
                          'Transkrip / Ringkasan Kronologis',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: SelectableText(
                              m.transcriptText.trim(),
                              style: const TextStyle(fontSize: 13, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),

              // Bottom Sticky Share Bar (WhatsApp + PDF Formal)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.picture_as_pdf_rounded),
                            label: const Text('PDF Formal'),
                            onPressed: () => _exportPdf(bundle),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.share_rounded),
                            label: const Text('Share WhatsApp'),
                            onPressed: () => _showWhatsAppShareSheet(bundle),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (_isReprocessing)
                Container(
                  color: _isScreenDimmed
                      ? Colors.black.withValues(alpha: 0.72)
                      : Colors.black54,
                  child: Center(
                    child: Card(
                      margin: const EdgeInsets.all(28),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(),
                            const SizedBox(height: 18),
                            const Text(
                              'AI Sedang Regenerate MOM...',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _reprocessStep,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.tealAccent(context)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _isScreenDimmed
                                        ? Icons.bedtime_rounded
                                        : Icons.wb_sunny_outlined,
                                    size: 16,
                                    color: AppColors.tealAccent(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isScreenDimmed
                                          ? 'Layar redup otomatis agar hemat baterai & tidak mati sendiri. Anda juga aman mengunci layar — proses AI tetap berjalan di latar belakang.'
                                          : 'Layar dijaga tetap menyala. Anda juga aman mengunci layar — proses AI tetap berjalan di latar belakang.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        height: 1.35,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: Icon(
                                _isScreenDimmed
                                    ? Icons.brightness_high_rounded
                                    : Icons.brightness_low_rounded,
                                size: 17,
                              ),
                              label: Text(
                                _isScreenDimmed
                                    ? 'Terangkan Layar'
                                    : 'Redupkan Layar',
                              ),
                              onPressed: _toggleScreenDim,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipTag extends StatelessWidget {
  const _ChipTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SpeakerAnalysisCard extends StatelessWidget {
  const _SpeakerAnalysisCard({
    required this.analysis,
    required this.onIdentifySpeaker,
  });

  final SpeakerAnalysisResult analysis;
  final void Function(int speakerIndex) onIdentifySpeaker;

  @override
  Widget build(BuildContext context) {
    final palette = [
      AppColors.primaryAccent(context),
      AppColors.bodAccent(context),
      AppColors.tealAccent(context),
      AppColors.warningAccent(context),
      AppColors.dangerAccent(context),
      AppColors.successAccent(context),
    ];
    final totalShare = analysis.speakers.fold<int>(
      0,
      (sum, s) => sum + (s.talkSharePercent > 0 ? s.talkSharePercent : 1),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.record_voice_over_rounded,
                  color: AppColors.bodAccent(context),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Analisa Suara & Pembahasan Peserta',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bodAccent(context).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${analysis.effectiveCount} Peserta',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.bodAccent(context),
                    ),
                  ),
                ),
              ],
            ),
            if (analysis.detectionNote.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                analysis.detectionNote,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (analysis.speakers.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: analysis.speakers.asMap().entries.map((entry) {
                      final color = palette[entry.key % palette.length];
                      final weight = entry.value.talkSharePercent > 0
                          ? entry.value.talkSharePercent
                          : (100 ~/ analysis.speakers.length).clamp(1, 100);
                      return Expanded(
                        flex: weight,
                        child: Container(
                          color: color,
                          margin: EdgeInsets.only(
                            right: entry.key < analysis.speakers.length - 1
                                ? 1.5
                                : 0,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: analysis.speakers.asMap().entries.map((entry) {
                  final color = palette[entry.key % palette.length];
                  final s = entry.value;
                  final pct = s.talkSharePercent > 0
                      ? s.talkSharePercent
                      : (totalShare > 0
                          ? (100 / analysis.speakers.length).round()
                          : 0);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${s.displayName} ($pct%)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
              const Divider(height: 20),
              ...analysis.speakers.asMap().entries.map((entry) {
                final idx = entry.key;
                final s = entry.value;
                final color = palette[idx % palette.length];
                final confLabel = switch (s.matchConfidence) {
                  'HIGH' => 'Teridentifikasi',
                  'MEDIUM' => 'Dugaan Nama',
                  _ => 'Ketuk beri nama',
                };
                final confColor = switch (s.matchConfidence) {
                  'HIGH' => AppColors.successAccent(context),
                  'MEDIUM' => AppColors.warningAccent(context),
                  _ => AppColors.infoAccent(context),
                };

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: idx < analysis.speakers.length - 1 ? 10 : 0,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: color.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: color.withValues(alpha: 0.18),
                              child: Text(
                                s.displayName.isNotEmpty
                                    ? s.displayName[0].toUpperCase()
                                    : '${idx + 1}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${s.displayName}${s.department.isNotEmpty ? ' • ${s.department}' : ''}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (s.voiceCharacteristics.isNotEmpty)
                                    Text(
                                      s.voiceCharacteristics,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () => onIdentifySpeaker(idx),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: confColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      confLabel,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: confColor,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(
                                      Icons.edit_outlined,
                                      size: 12,
                                      color: confColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (s.keyPoints.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...s.keyPoints.map(
                            (pt) => Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '• ',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      pt,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (s.stancesOrCommitments.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Komitmen/Sikap: ${s.stancesOrCommitments}',
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
