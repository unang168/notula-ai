import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';

class RegenerateMediaDraft {
  const RegenerateMediaDraft({
    required this.path,
    required this.sizeBytes,
    required this.mimeType,
    this.durationSec = 0,
    this.label = '',
  });

  final String path;
  final int sizeBytes;
  final String mimeType;
  final int durationSec;
  final String label;
}

class RegenerateMomInput {
  const RegenerateMomInput({
    required this.extraNote,
    required this.newImages,
    required this.newAudios,
    required this.includePreviousMomContext,
    required this.preserveCompletedActions,
  });

  final String extraNote;
  final List<RegenerateMediaDraft> newImages;
  final List<RegenerateMediaDraft> newAudios;
  final bool includePreviousMomContext;
  final bool preserveCompletedActions;
}

/// Interactive bottom-sheet popup shown when a Manager wants to regenerate an
/// existing meeting's MOM with AI — allowing extra refinement instructions,
/// missing whiteboard/document photos, or a supplementary voice note.
class RegenerateMomSheet extends ConsumerStatefulWidget {
  const RegenerateMomSheet({
    super.key,
    required this.bundle,
  });

  final MeetingDetailBundle bundle;

  static Future<RegenerateMomInput?> show(
    BuildContext context, {
    required MeetingDetailBundle bundle,
  }) {
    return showModalBottomSheet<RegenerateMomInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => RegenerateMomSheet(bundle: bundle),
    );
  }

  @override
  ConsumerState<RegenerateMomSheet> createState() => _RegenerateMomSheetState();
}

class _RegenerateMomSheetState extends ConsumerState<RegenerateMomSheet> {
  final _noteCtrl = TextEditingController();
  final _newImages = <RegenerateMediaDraft>[];
  final _newAudios = <RegenerateMediaDraft>[];

  bool _includePreviousMomContext = true;
  bool _preserveCompletedActions = true;

  // Supplementary voice note recorder state
  bool _isRecordingVoiceNote = false;
  bool _hasLockSuppression = false;
  int _recordElapsedSec = 0;
  String? _activeVoicePath;
  Timer? _recordTimer;

  static const _quickInstructions = <({String chip, String prompt})>[
    (
      chip: 'Detailkan poin revisi (dari → menjadi)',
      prompt:
          'Detailkan setiap poin revisi secara lengkap item per item (nomor soal/bagian/kolom, dari kondisi awal menjadi apa, beserta rentang/aturan pastinya). Jangan diringkas terlalu umum.',
    ),
    (
      chip: 'Lengkapi angka & syarat teknis',
      prompt:
          'Cantumkan seluruh angka, budget, persentase, tenggat, dan syarat teknis yang disebut di rapat secara presisi.',
    ),
    (
      chip: 'Perjelas PIC & deadline tiap tugas',
      prompt:
          'Pastikan setiap Action Item memiliki PIC yang jelas, departemen, detail pekerjaan spesifik, dan tanggal tenggat yang akurat.',
    ),
    (
      chip: 'Rinci pembahasan per peserta',
      prompt:
          'Lengkapi poin masukan dan komitmen masing-masing peserta rapat secara detail pada analisa pembicara.',
    ),
  ];

  @override
  void dispose() {
    _recordTimer?.cancel();
    if (_isRecordingVoiceNote) {
      ref.read(audioEngineProvider).stopRecording();
    }
    _setLockSuppression(false);
    _noteCtrl.dispose();
    super.dispose();
  }

  void _setLockSuppression(bool active) {
    if (active == _hasLockSuppression) return;
    _hasLockSuppression = active;
    final notifier = ref.read(suppressAutoLockProvider.notifier);
    if (active) {
      notifier.acquire();
    } else {
      notifier.release();
    }
  }

  void _appendPresetInstruction(String promptText) {
    final current = _noteCtrl.text.trim();
    if (current.contains(promptText)) return;
    final updated = current.isEmpty ? promptText : '$current\n• $promptText';
    setState(() {
      _noteCtrl.text = updated;
      _noteCtrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _noteCtrl.text.length),
      );
    });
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
      _newImages.add(
        RegenerateMediaDraft(
          path: saved.path,
          sizeBytes: saved.sizeBytes,
          mimeType: saved.mimeType,
          label: 'Foto tambahan (Regenerate MOM)',
        ),
      );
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
      _newAudios.add(
        RegenerateMediaDraft(
          path: saved.path,
          sizeBytes: saved.sizeBytes,
          mimeType: saved.mimeType,
          label: 'Audio tambahan (${picked?.name ?? 'File import'})',
        ),
      );
    });
  }

  Future<void> _toggleRecordVoiceNote() async {
    final audio = ref.read(audioEngineProvider);
    if (_isRecordingVoiceNote) {
      _recordTimer?.cancel();
      final res = await audio.stopRecording();
      _setLockSuppression(false);
      final path = res.path ?? _activeVoicePath;
      if (!mounted) return;
      setState(() {
        _isRecordingVoiceNote = false;
      });
      if (path != null && await File(path).exists()) {
        final size =
            res.sizeBytes > 0 ? res.sizeBytes : await File(path).length();
        final dur = res.durationSec > 0 ? res.durationSec : _recordElapsedSec;
        setState(() {
          _newAudios.add(
            RegenerateMediaDraft(
              path: path,
              sizeBytes: size,
              mimeType: 'audio/m4a',
              durationSec: dur,
              label:
                  'Voice Note Tambahan Manager (${AppFormatters.duration(dur)})',
            ),
          );
        });
      }
      return;
    }

    var granted = await audio.hasMicPermission();
    if (!granted) {
      _setLockSuppression(true);
      try {
        granted = await audio.requestMicPermission();
      } finally {
        if (!granted) _setLockSuppression(false);
      }
    }
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin mikrofon diperlukan untuk merekam voice note.'),
        ),
      );
      return;
    }

    _setLockSuppression(true);
    try {
      final path = await audio.createAudioOutputPath(prefix: 'regen_vn');
      final started = await audio.startRecording(
        path: path,
        title: 'Voice Note Tambahan — ${widget.bundle.meeting.title}',
      );
      if (!started) {
        _setLockSuppression(false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memulai rekaman voice note.')),
        );
        return;
      }
      setState(() {
        _isRecordingVoiceNote = true;
        _recordElapsedSec = 0;
        _activeVoicePath = path;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        final snap = await audio.getRecordingStatus();
        if (!mounted) return;
        setState(() {
          _recordElapsedSec =
              snap.elapsedSec > 0 ? snap.elapsedSec : _recordElapsedSec + 1;
          if (!snap.isRecording) {
            _isRecordingVoiceNote = false;
            _recordTimer?.cancel();
            _setLockSuppression(false);
          }
        });
      });
    } catch (e) {
      _setLockSuppression(false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal merekam voice note: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (_isRecordingVoiceNote) {
      await _toggleRecordVoiceNote();
    }
    if (!mounted) return;
    Navigator.of(context).pop(
      RegenerateMomInput(
        extraNote: _noteCtrl.text.trim(),
        newImages: List<RegenerateMediaDraft>.from(_newImages),
        newAudios: List<RegenerateMediaDraft>.from(_newAudios),
        includePreviousMomContext: _includePreviousMomContext,
        preserveCompletedActions: _preserveCompletedActions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existingAudioCount =
        widget.bundle.media.where((m) => m.mediaType == 'AUDIO').length;
    final existingImageCount =
        widget.bundle.media.where((m) => m.mediaType == 'IMAGE').length;
    final bookmarkCount = widget.bundle.bookmarks.length;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.84,
        maxChildSize: 0.95,
        minChildSize: 0.55,
        builder: (_, scrollCtrl) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent(context)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.primaryAccent(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Regenerate MOM dengan AI',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Bahan saat ini: $existingAudioCount audio • $existingImageCount foto • $bookmarkCount bookmark',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 1. Extra instructions / refinement note
                  const Text(
                    '1. Catatan / Instruksi Tambahan untuk AI (Opsional)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _noteCtrl,
                    maxLines: 4,
                    minLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Contoh: Detailkan juga poin-poin yang direvisi dari apa menjadi apa (mis. Google Form soal no.1 → rating 1 s/d 10, no.2 → hanya menanyakan hal yang belum lengkap), atau perbaiki PIC...',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _quickInstructions.map((preset) {
                      return ActionChip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          Icons.add_rounded,
                          size: 15,
                          color: AppColors.primaryAccent(context),
                        ),
                        label: Text(
                          preset.chip,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () => _appendPresetInstruction(preset.prompt),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // 2. Additional Whiteboard / Document Photos
                  const Text(
                    '2. Foto Whiteboard / Dokumen Tambahan (Opsional)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tambahkan foto papan tulis, slide, atau form yang tertinggal agar ikut dianalisa AI.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Foto Kamera'),
                          onPressed: () => _pickPhoto(ImageSource.camera),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Pilih Galeri'),
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                        ),
                      ),
                    ],
                  ),
                  if (_newImages.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _newImages.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final img = _newImages[idx];
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(img.path),
                                  width: 110,
                                  height: 92,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _newImages.removeAt(idx)),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 4,
                                bottom: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'BARU',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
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

                  const SizedBox(height: 16),

                  // 3. Additional Voice Note
                  const Text(
                    '3. Voice Note Tambahan / Klarifikasi Lisan (Opsional)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rekam penjelasan singkat tambahan (mis. koreksi detail revisi) atau lampirkan rekaman susulan.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _isRecordingVoiceNote
                                ? AppColors.danger
                                : AppColors.primaryButtonBg(context),
                            foregroundColor: Colors.white,
                          ),
                          icon: Icon(
                            _isRecordingVoiceNote
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _isRecordingVoiceNote
                                ? 'Stop (${AppFormatters.duration(_recordElapsedSec)})'
                                : 'Rekam Voice Note',
                          ),
                          onPressed: _toggleRecordVoiceNote,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.audio_file_outlined, size: 18),
                          label: const Text('Import'),
                          onPressed:
                              _isRecordingVoiceNote ? null : _importAudioFile,
                        ),
                      ),
                    ],
                  ),
                  if (_newAudios.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ..._newAudios.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final aud = entry.value;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.graphic_eq_rounded,
                            color: AppColors.bodAccent(context),
                          ),
                          title: Text(
                            aud.label.isNotEmpty
                                ? aud.label
                                : 'Voice Note Tambahan #${idx + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            AppFormatters.fileSize(aud.sizeBytes),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _newAudios.removeAt(idx)),
                          ),
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: 12),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Sertakan hasil MOM & lampiran sebelumnya',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'AI menyempurnakan MOM sebelumnya dengan instruksi & bahan baru agar poin penting tidak hilang.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _includePreviousMomContext,
                    onChanged: (v) =>
                        setState(() => _includePreviousMomContext = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Pertahankan Action Item yang sudah Selesai',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Tugas yang sudah dicentang Selesai tidak akan di-reset ulang.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _preserveCompletedActions,
                    onChanged: (v) =>
                        setState(() => _preserveCompletedActions = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryButtonBg(context),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Regenerate MOM'),
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
