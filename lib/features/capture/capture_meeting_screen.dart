import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';
import 'package:notula_ai/features/ai_engine/ai_models.dart';
import 'package:notula_ai/features/ai_engine/mom_background_service.dart';
import 'package:notula_ai/features/meetings/meeting_detail_screen.dart';
import 'package:notula_ai/features/settings/ai_settings_screen.dart';

class CaptureMeetingScreen extends ConsumerStatefulWidget {
  const CaptureMeetingScreen({
    super.key,
    required this.initialMode, // LIVE | DEBRIEF | SCAN
    this.initialSeriesId,
  });

  final String initialMode;
  final String? initialSeriesId;

  @override
  ConsumerState<CaptureMeetingScreen> createState() =>
      _CaptureMeetingScreenState();
}

class _CaptureMeetingScreenState extends ConsumerState<CaptureMeetingScreen> {
  late String _mode;
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedSeriesId;
  String _templateType = 'CROSS_DEPT';
  bool _isConfidential = false;
  final Set<String> _selectedParticipantIds = {};

  // Active meeting record once recording/capture starts
  String? _meetingId;
  String? _activeAudioPath;

  // Live recording UI state
  bool _isRecording = false;
  bool _isPaused = false;
  bool _holdingRecordingLockSuppress = false;
  int _elapsedSec = 0;
  final List<double> _waveBars = List<double>.filled(28, 0.08, growable: true);
  Timer? _pollTimer;

  // Attached media & bookmarks during session
  final List<({int offsetSec, String tag, String note})> _bookmarks = [];
  final List<({String path, int sizeBytes, String mimeType})> _attachedImages =
      [];
  final List<({String path, int sizeBytes, String mimeType, int durationSec})>
      _attachedAudios = [];

  // Carry-over candidates from selected series
  List<ActionItemWithContext> _carryOverCandidates = [];
  final Set<String> _selectedCarryOverIds = {};

  // AI Processing overlay state
  bool _isProcessingAi = false;
  String _processingStep = '';
  bool _isScreenDimmed = true;

  Future<void> _toggleScreenDim() async {
    final next = !_isScreenDimmed;
    setState(() => _isScreenDimmed = next);
    await MomBackgroundService.setScreenDimmed(next);
  }

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _selectedSeriesId = widget.initialSeriesId;
    if (_mode == 'DEBRIEF') {
      _templateType = 'BOD';
      _isConfidential = true;
    }
    _checkActiveRecording();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    if (_holdingRecordingLockSuppress) {
      _holdingRecordingLockSuppress = false;
      ref.read(suppressAutoLockProvider.notifier).release();
    }
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setRecordingLockSuppression(bool active) {
    if (active && !_holdingRecordingLockSuppress) {
      _holdingRecordingLockSuppress = true;
      ref.read(suppressAutoLockProvider.notifier).acquire();
    } else if (!active && _holdingRecordingLockSuppress) {
      _holdingRecordingLockSuppress = false;
      ref.read(suppressAutoLockProvider.notifier).release();
    }
  }

  Future<void> _checkActiveRecording() async {
    final status = await ref.read(audioEngineProvider).getRecordingStatus();
    if (status.isRecording && mounted) {
      _setRecordingLockSuppression(true);
      setState(() {
        _isRecording = true;
        _isPaused = status.isPaused;
        _elapsedSec = status.elapsedSec;
        _activeAudioPath = status.path;
      });
      _startPolling();
    }
  }

  Future<void> _loadCarryOverForSeries(String? seriesId) async {
    if (seriesId == null) {
      setState(() {
        _carryOverCandidates = [];
        _selectedCarryOverIds.clear();
      });
      return;
    }
    final open = await ref.read(databaseProvider).getOpenActionsForSeries(seriesId);
    if (!mounted) return;
    setState(() {
      _carryOverCandidates = open;
      _selectedCarryOverIds
        ..clear()
        ..addAll(open.map((e) => e.action.id));
    });
  }

  Future<String> _ensureDraftMeeting({String status = 'DRAFT'}) async {
    if (_meetingId != null) return _meetingId!;
    final db = ref.read(databaseProvider);
    final defaultTitle = switch (_mode) {
      'DEBRIEF' => 'Debrief Rapat BOD (${AppFormatters.shortDate(DateTime.now())})',
      'SCAN' => 'Catatan Rapat (${AppFormatters.shortDate(DateTime.now())})',
      _ => 'Rapat ${_templateType == 'BOD' ? 'BOD' : 'Koordinasi'} (${AppFormatters.shortDate(DateTime.now())})',
    };
    final title = _titleController.text.trim().isEmpty
        ? defaultTitle
        : _titleController.text.trim();

    final id = await db.createMeeting(
      title: title,
      seriesId: _selectedSeriesId,
      location: _locationController.text.trim(),
      captureMode: _mode,
      templateType: _templateType,
      status: status,
      isConfidential: _isConfidential,
    );
    if (_selectedParticipantIds.isNotEmpty) {
      await db.setMeetingParticipants(id, _selectedParticipantIds.toList());
    }
    if (_selectedCarryOverIds.isNotEmpty) {
      await db.carryOverActionsToMeeting(
        targetMeetingId: id,
        sourceActionIds: _selectedCarryOverIds.toList(),
      );
    }
    _meetingId = id;
    return id;
  }

  Future<void> _startRecording() async {
    final audio = ref.read(audioEngineProvider);
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    var hasPerm = await audio.hasMicPermission();
    if (!hasPerm) {
      lockNotifier.acquire();
      try {
        hasPerm = await audio.requestMicPermission();
      } finally {
        lockNotifier.release();
      }
    }
    if (!hasPerm) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin mikrofon dibutuhkan untuk merekam rapat. Aktifkan di Pengaturan HP Anda.',
          ),
        ),
      );
      return;
    }

    final meetingId = await _ensureDraftMeeting(status: 'RECORDING');
    final path = await audio.createAudioOutputPath(
      prefix: _mode == 'DEBRIEF' ? 'debrief' : 'live',
    );
    final notifTitle = _titleController.text.trim().isEmpty
        ? (_mode == 'DEBRIEF' ? 'NotulaAI — Voice Debrief' : 'NotulaAI — Merekam Rapat')
        : _titleController.text.trim();

    try {
      await audio.startRecording(path: path, title: notifTitle);
      _setRecordingLockSuppression(true);
      setState(() {
        _meetingId = meetingId;
        _activeAudioPath = path;
        _isRecording = true;
        _isPaused = false;
        _elapsedSec = 0;
      });
      _startPolling();
    } catch (e) {
      _setRecordingLockSuppression(false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memulai rekaman: $e')),
      );
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 250), (_) async {
      final snap = await ref.read(audioEngineProvider).getRecordingStatus();
      if (!mounted) return;
      if (snap.lastError != null && snap.lastError!.isNotEmpty) {
        _pollTimer?.cancel();
        setState(() => _isRecording = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rekaman: ${snap.lastError}')),
        );
        return;
      }
      setState(() {
        _isRecording = snap.isRecording;
        _isPaused = snap.isPaused;
        _elapsedSec = snap.elapsedSec;
        if (snap.isRecording && !snap.isPaused) {
          _waveBars.removeAt(0);
          _waveBars.add(snap.amplitude.clamp(0.06, 1.0));
        }
      });
    });
  }

  Future<void> _togglePause() async {
    final audio = ref.read(audioEngineProvider);
    if (_isPaused) {
      await audio.resumeRecording();
      setState(() => _isPaused = false);
    } else {
      await audio.pauseRecording();
      setState(() => _isPaused = true);
    }
  }

  Future<void> _stopRecording({bool processImmediately = false}) async {
    _pollTimer?.cancel();
    final result = await ref.read(audioEngineProvider).stopRecording();
    _setRecordingLockSuppression(false);
    setState(() {
      _isRecording = false;
      _isPaused = false;
    });

    final audioPath = result.path ?? _activeAudioPath;
    if (audioPath != null && await File(audioPath).exists()) {
      final size = result.sizeBytes > 0
          ? result.sizeBytes
          : await File(audioPath).length();
      setState(() {
        _attachedAudios.add((
          path: audioPath,
          sizeBytes: size,
          mimeType: 'audio/m4a',
          durationSec: result.durationSec > 0 ? result.durationSec : _elapsedSec,
        ));
      });
    }

    if (processImmediately) {
      await _processWithAi();
    }
  }

  Future<void> _addQuickBookmark(String tag) async {
    final offset = _elapsedSec;
    final noteCtrl = TextEditingController();
    final label = switch (tag) {
      'DECISION' => 'Keputusan',
      'ACTION' => 'Action Item',
      _ => 'Poin Penting',
    };

    // Instant bookmark with optional quick note via snackbar/dialog
    setState(() {
      _bookmarks.add((offsetSec: offset, tag: tag, note: ''));
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Text(
          'Ditandai [$label] pada menit ${AppFormatters.duration(offset)}',
        ),
        action: SnackBarAction(
          label: 'Tambah Catatan',
          onPressed: () async {
            final idx = _bookmarks.length - 1;
            final saved = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('Catatan $label (${AppFormatters.duration(offset)})'),
                content: TextField(
                  controller: noteCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Budget disetujui 180jt, PIC Pak Budi',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, noteCtrl.text.trim()),
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            );
            if (saved != null && idx >= 0 && idx < _bookmarks.length && mounted) {
              setState(() {
                final old = _bookmarks[idx];
                _bookmarks[idx] = (
                  offsetSec: old.offsetSec,
                  tag: old.tag,
                  note: saved,
                );
              });
            }
          },
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    XFile? picked;
    try {
      final picker = ImagePicker();
      picked = await picker.pickImage(source: source, imageQuality: 90);
    } finally {
      lockNotifier.release();
    }
    if (picked == null) return;
    final saved =
        await ref.read(audioEngineProvider).saveCompressedImage(picked.path);
    if (!mounted) return;
    setState(() {
      _attachedImages.add(saved);
    });
  }

  Future<void> _importAudioFile() async {
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(type: FileType.audio);
    } finally {
      lockNotifier.release();
    }
    final path = picked?.path;
    if (path == null) return;
    final saved = await ref.read(audioEngineProvider).copyImportedAudio(path);
    if (!mounted) return;
    setState(() {
      _attachedAudios.add((
        path: saved.path,
        sizeBytes: saved.sizeBytes,
        mimeType: saved.mimeType,
        durationSec: 0,
      ));
    });
  }

  Future<void> _saveWithoutAi() async {
    if (_isRecording) {
      await _stopRecording(processImmediately: false);
    }
    final db = ref.read(databaseProvider);
    final meetingId = await _ensureDraftMeeting(status: 'DRAFT');
    await _persistSessionMediaAndBookmarks(meetingId);
    await db.updateMeetingHeader(
      meetingId: meetingId,
      title: _titleController.text.trim().isEmpty
          ? null
          : _titleController.text.trim(),
      location: _locationController.text.trim(),
      executiveSummary: _notesController.text.trim(),
      templateType: _templateType,
      isConfidential: _isConfidential,
      status: 'DRAFT',
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MeetingDetailScreen(meetingId: meetingId),
      ),
    );
  }

  Future<void> _persistSessionMediaAndBookmarks(String meetingId) async {
    final db = ref.read(databaseProvider);
    final existing = await db.getMeetingDetail(meetingId);
    final existingPaths = existing?.media.map((e) => e.localPath).toSet() ?? {};

    for (final a in _attachedAudios) {
      if (existingPaths.contains(a.path)) continue;
      await db.addMeetingMedia(
        meetingId: meetingId,
        mediaType: 'AUDIO',
        localPath: a.path,
        durationSec: a.durationSec,
        sizeBytes: a.sizeBytes,
        mimeType: a.mimeType,
      );
    }
    for (final img in _attachedImages) {
      if (existingPaths.contains(img.path)) continue;
      await db.addMeetingMedia(
        meetingId: meetingId,
        mediaType: 'IMAGE',
        localPath: img.path,
        sizeBytes: img.sizeBytes,
        mimeType: img.mimeType,
      );
    }
    final existingBookmarks = existing?.bookmarks.length ?? 0;
    if (existingBookmarks == 0) {
      for (final b in _bookmarks) {
        await db.addBookmark(
          meetingId: meetingId,
          offsetSec: b.offsetSec,
          tag: b.tag,
          note: b.note,
        );
      }
    }
  }

  Future<void> _processWithAi() async {
    if (_isRecording) {
      await _stopRecording(processImmediately: false);
    }
    if (_attachedAudios.isEmpty &&
        _attachedImages.isEmpty &&
        _notesController.text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Rekam audio, tambahkan foto whiteboard, atau tulis catatan singkat terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isProcessingAi = true;
      _isScreenDimmed = true;
      _processingStep = 'Menyimpan bahan rapat secara lokal...';
    });

    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    try {
      await MomBackgroundService.acquire(
        keepScreenDim: true,
        initialStep: 'Menyimpan bahan rapat secara lokal...',
      );
      final db = ref.read(databaseProvider);
      final meetingId = await _ensureDraftMeeting(status: 'PROCESSING');
      await _persistSessionMediaAndBookmarks(meetingId);

      final detail = await db.getMeetingDetail(meetingId);
      final directory = await db.getAllActivePeople();
      if (detail == null) {
        throw const AiException('Data rapat tidak ditemukan.');
      }

      final audioMedia =
          detail.media.where((m) => m.mediaType == 'AUDIO').toList();
      final imageMedia =
          detail.media.where((m) => m.mediaType == 'IMAGE').toList();

      final extracted = await ref.read(aiOrchestratorProvider).extractMom(
            heldAt: detail.meeting.heldAt,
            initialTitle: _titleController.text.trim().isEmpty
                ? detail.meeting.title
                : _titleController.text.trim(),
            templateType: _templateType,
            captureMode: _mode,
            directoryPeople: directory,
            selectedParticipantIds: _selectedParticipantIds.toList(),
            bookmarks: detail.bookmarks,
            audioMedia: audioMedia,
            imageMedia: imageMedia,
            manualNotes: _notesController.text.trim(),
            onProgress: (msg) {
              MomBackgroundService.updateStep(msg);
              if (mounted) setState(() => _processingStep = msg);
            },
          );

      const mappingStep = 'Memetakan suara peserta, PIC & pengingat...';
      MomBackgroundService.updateStep(mappingStep);
      setState(() => _processingStep = mappingStep);

      // Enrich speaker analysis against Directory contacts
      SpeakerAnalysisResult? enrichedSpeakers = extracted.speakerAnalysis;
      final autoMatchedParticipantIds = <String>{..._selectedParticipantIds};
      if (enrichedSpeakers != null) {
        final updatedList = enrichedSpeakers.speakers.map((s) {
          final matchName = s.matchedPersonName.isNotEmpty
              ? s.matchedPersonName
              : s.speakerLabel;
          final matched = db.matchPersonByName(matchName, directory);
          if (matched != null) {
            autoMatchedParticipantIds.add(matched.id);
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
        if (matched != null) autoMatchedParticipantIds.add(matched.id);
        final isMine = item.isMyTask || (matched?.isSelf == true);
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
          isMyTask: isMine,
        );
      }).toList();

      await db.saveAiExtractionResult(
        meetingId: meetingId,
        title: _titleController.text.trim().isNotEmpty
            ? _titleController.text.trim()
            : extracted.suggestedTitle,
        templateType: _templateType,
        executiveSummary: extracted.executiveSummary,
        detailedRevisionsJson: DetailedRevisionItem.encodeJsonString(
          extracted.detailedRevisions,
        ),
        risks: extracted.risksAndBlockers,
        parkingLot: extracted.parkingLot,
        transcriptClean: extracted.transcriptClean,
        detectedSpeakerCount: enrichedSpeakers?.effectiveCount ?? 0,
        speakerAnalysisJson: enrichedSpeakers?.toJsonString() ?? '',
        autoMatchedParticipantIds: autoMatchedParticipantIds.toList(),
        decisions: extracted.decisions
            .map((d) => (content: d.content, timestampHint: d.timestampHint))
            .toList(),
        actionItems: mappedActions,
      );

      await ref.read(notificationServiceProvider).rescheduleAll();

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => MeetingDetailScreen(
            meetingId: meetingId,
            showReviewBanner: true,
          ),
        ),
      );
    } catch (e) {
      if (_meetingId != null) {
        await ref.read(databaseProvider).updateMeetingHeader(
              meetingId: _meetingId!,
              status: 'DRAFT',
            );
      }
      if (!mounted) return;
      setState(() => _isProcessingAi = false);
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Proses AI Belum Berhasil'),
          content: Text(
            '$e\n\nTenang, rekaman audio & foto Anda sudah aman tersimpan di draf lokal. Anda dapat menyimpan draf dulu dan memproses ulang nanti.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AiSettingsScreen(),
                  ),
                );
              },
              child: const Text('Pengaturan AI'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _saveWithoutAi();
              },
              child: const Text('Buka Draf Lokal'),
            ),
          ],
        ),
      );
    } finally {
      lockNotifier.release();
      await MomBackgroundService.release();
    }
  }

  @override
  Widget build(BuildContext context) {
    final seriesAsync = ref.watch(seriesListProvider);
    final peopleAsync = ref.watch(peopleListProvider);

    return PopScope(
      canPop: !_isRecording && !_isProcessingAi,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isRecording) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Rekaman sedang berjalan. Tekan "Selesai Rekam" terlebih dahulu.',
              ),
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            switch (_mode) {
              'DEBRIEF' => 'Voice Debrief (BOD)',
              'SCAN' => 'Scan Whiteboard & Media',
              _ => 'Rekam Live Rapat',
            },
          ),
          actions: [
            if (!_isProcessingAi)
              TextButton(
                onPressed: _saveWithoutAi,
                child: const Text('Simpan Draf'),
              ),
          ],
        ),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                // Mode Switcher
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'LIVE',
                      icon: Icon(Icons.mic_rounded, size: 18),
                      label: Text('Live'),
                    ),
                    ButtonSegment(
                      value: 'DEBRIEF',
                      icon: Icon(Icons.record_voice_over_rounded, size: 18),
                      label: Text('Debrief'),
                    ),
                    ButtonSegment(
                      value: 'SCAN',
                      icon: Icon(Icons.document_scanner_rounded, size: 18),
                      label: Text('Scan/File'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: _isRecording
                      ? null
                      : (v) => setState(() => _mode = v.first),
                ),

                const SizedBox(height: 14),

                // Metadata Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Judul Rapat (Opsional — AI bisa usulkan)',
                            hintText: 'Contoh: Evaluasi Kinerja Q4 bersama BOD',
                            prefixIcon: Icon(Icons.title_rounded),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: seriesAsync.when(
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const SizedBox.shrink(),
                                data: (series) => DropdownButtonFormField<String?>(
                                  initialValue: _selectedSeriesId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Seri Rapat',
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Tanpa Seri (Insidental)'),
                                    ),
                                    ...series.map(
                                      (s) => DropdownMenuItem<String?>(
                                        value: s.id,
                                        child: Text(
                                          s.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedSeriesId = val;
                                      final matched = series
                                          .where((s) => s.id == val)
                                          .firstOrNull;
                                      if (matched != null) {
                                        _templateType = matched.defaultTemplate;
                                        if (matched.category == 'BOD') {
                                          _isConfidential = true;
                                        }
                                      }
                                    });
                                    _loadCarryOverForSeries(val);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _templateType,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Template MOM',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'BOD',
                                    child: Text('Eksekutif BOD'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'CROSS_DEPT',
                                    child: Text('Antar-Manager'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'INTERNAL',
                                    child: Text('Tim Internal'),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _templateType = v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _locationController,
                                decoration: const InputDecoration(
                                  labelText: 'Lokasi / Ruang',
                                  hintText: 'Ruang BOD Lt. 5 / Zoom',
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              selected: _isConfidential,
                              label: const Text('Rahasia'),
                              avatar: Icon(
                                _isConfidential
                                    ? Icons.lock_rounded
                                    : Icons.lock_open_rounded,
                                size: 16,
                              ),
                              onSelected: (v) =>
                                  setState(() => _isConfidential = v),
                            ),
                          ],
                        ),
                        // Participants quick chips
                        peopleAsync.when(
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                          data: (people) {
                            if (people.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 10),
                                Text(
                                  'Peserta Hadir (Membantu akurasi AI mengenali PIC):',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: people.map((p) {
                                    final selected =
                                        _selectedParticipantIds.contains(p.id);
                                    return FilterChip(
                                      selected: selected,
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        p.department.isNotEmpty
                                            ? '${p.name} (${p.department})'
                                            : p.name,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      onSelected: (val) {
                                        setState(() {
                                          if (val) {
                                            _selectedParticipantIds.add(p.id);
                                          } else {
                                            _selectedParticipantIds.remove(p.id);
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Auto Carry-Over prompt when series has open actions!
                if (_carryOverCandidates.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Auto Carry-Over: ${_carryOverCandidates.length} tugas seri ini belum selesai',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ..._carryOverCandidates.take(5).map((item) {
                            final checked =
                                _selectedCarryOverIds.contains(item.action.id);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: checked,
                              title: Text(
                                item.action.title,
                                style: const TextStyle(fontSize: 13),
                              ),
                              subtitle: Text(
                                'PIC: ${item.displayPicName} • ${AppFormatters.deadlineBadge(item.action.dueDate).label}',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    _selectedCarryOverIds.add(item.action.id);
                                  } else {
                                    _selectedCarryOverIds.remove(item.action.id);
                                  }
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // Main Recorder Panel (for LIVE and DEBRIEF modes)
                if (_mode == 'LIVE' || _mode == 'DEBRIEF') ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          if (_mode == 'DEBRIEF')
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 14),
                              decoration: BoxDecoration(
                                color: AppColors.bodAccent(context)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Panduan Voice Debrief 60 Detik (Rapat BOD Sensitif)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.bodAccent(context),
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Ceritakan santai: (1) Rapat dengan siapa, (2) Apa keputusan finalnya, (3) Siapa mengerjakan apa & kapan tenggatnya.',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),

                          // Live Timer & Status Indicator
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isRecording)
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: _isPaused
                                        ? AppColors.warning
                                        : AppColors.danger,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              Text(
                                AppFormatters.duration(_elapsedSec),
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isRecording
                                ? (_isPaused
                                    ? 'Rekaman dijeda'
                                    : 'Merekam AAC di latar belakang — layar aman dikunci')
                                : 'Ketuk tombol merah untuk mulai merekam',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Real-time Amplitude Waveform Bars
                          SizedBox(
                            height: 46,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: _waveBars.map((level) {
                                final barHeight = 6 + (level * 38);
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  width: 5,
                                  height: barHeight,
                                  decoration: BoxDecoration(
                                    color: _isRecording && !_isPaused
                                        ? (_mode == 'DEBRIEF'
                                            ? AppColors.bodBadge
                                            : AppColors.danger)
                                        : Theme.of(context)
                                            .colorScheme
                                            .outlineVariant,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Recorder Controls
                          if (!_isRecording)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _mode == 'DEBRIEF'
                                    ? AppColors.bodBadge
                                    : AppColors.danger,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _startRecording,
                              icon: const Icon(Icons.fiber_manual_record_rounded),
                              label: Text(
                                _mode == 'DEBRIEF'
                                    ? 'Mulai Voice Debrief'
                                    : 'Mulai Rekam Rapat',
                              ),
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _togglePause,
                                  icon: Icon(
                                    _isPaused
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                  ),
                                  label: Text(_isPaused ? 'Lanjut' : 'Jeda'),
                                ),
                                const SizedBox(width: 12),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        AppColors.primaryButtonBg(context),
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () =>
                                      _stopRecording(processImmediately: false),
                                  icon: const Icon(Icons.stop_rounded),
                                  label: const Text('Selesai Rekam'),
                                ),
                              ],
                            ),

                          // 1-Tap Moment Bookmark Buttons (while recording Live!)
                          if (_isRecording && _mode == 'LIVE') ...[
                            const SizedBox(height: 18),
                            const Divider(),
                            const SizedBox(height: 8),
                            const Text(
                              'Tandai Momen Penting (1 Ketuk Tanpa Mengetik):',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                ActionChip(
                                  avatar: Icon(
                                    Icons.gavel_rounded,
                                    size: 16,
                                    color: AppColors.bodAccent(context),
                                  ),
                                  label: const Text('Keputusan'),
                                  onPressed: () => _addQuickBookmark('DECISION'),
                                ),
                                ActionChip(
                                  avatar: Icon(
                                    Icons.assignment_turned_in_rounded,
                                    size: 16,
                                    color: AppColors.tealAccent(context),
                                  ),
                                  label: const Text('Action Item'),
                                  onPressed: () => _addQuickBookmark('ACTION'),
                                ),
                                ActionChip(
                                  avatar: Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: AppColors.warningAccent(context),
                                  ),
                                  label: const Text('Penting'),
                                  onPressed: () => _addQuickBookmark('IMPORTANT'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],

                // Bookmarks preview
                if (_bookmarks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Penanda Momen (${_bookmarks.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          ..._bookmarks.map(
                            (b) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '• ${AppFormatters.duration(b.offsetSec)} [${b.tag}] ${b.note.isEmpty ? '(tanpa catatan)' : b.note}',
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // Multimodal Attachments (Whiteboard Photos + Audio Import)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lampiran Multimodal (Opsional / Mode Scan)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _pickPhoto(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined, size: 18),
                              label: const Text('Foto Whiteboard'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _pickPhoto(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined, size: 18),
                              label: const Text('Galeri'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _importAudioFile,
                              icon: const Icon(Icons.audio_file_outlined, size: 18),
                              label: const Text('Import Audio'),
                            ),
                          ],
                        ),
                        if (_attachedAudios.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ..._attachedAudios.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final a = entry.value;
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.graphic_eq_rounded,
                                color: AppColors.primaryAccent(context),
                              ),
                              title: Text(
                                'Rekaman Audio #${idx + 1} (${AppFormatters.fileSize(a.sizeBytes)})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                a.durationSec > 0
                                    ? 'Durasi ${AppFormatters.duration(a.durationSec)}'
                                    : a.mimeType,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () =>
                                    setState(() => _attachedAudios.removeAt(idx)),
                              ),
                            );
                          }),
                        ],
                        if (_attachedImages.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 84,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _attachedImages.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final img = _attachedImages[idx];
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.file(
                                        File(img.path),
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: InkWell(
                                        onTap: () => setState(
                                          () => _attachedImages.removeAt(idx),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Extra text / pasted chat notes
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: TextField(
                      controller: _notesController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Tambahan / Tempel Chat WA (Opsional)',
                        hintText:
                            'Tulis poin kunci, angka penting, atau tempel transkrip/chat rapat untuk digabung oleh AI...',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Bottom Sticky Action Bar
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
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryButtonBg(context),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: _isProcessingAi ? null : _processWithAi,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        _isRecording
                            ? 'Stop & Susun MOM dengan AI'
                            : 'Susun MOM & Action Items dengan AI',
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // AI Processing Overlay (Dim-Screen + Background Keep-Alive)
            if (_isProcessingAi)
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
                            'AI Sedang Menyusun MOM...',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _processingStep,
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
      ),
    );
  }
}
