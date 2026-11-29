import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/database/app_database.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/core/utils/formatters.dart';

class DirectoryScreen extends ConsumerWidget {
  const DirectoryScreen({super.key});

  Future<void> _showPersonSheet(
    BuildContext context,
    WidgetRef ref, {
    PeopleTableData? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PersonEditorSheet(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peopleAsync = ref.watch(peopleListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Direktori BOD & Manager'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPersonSheet(context, ref),
        backgroundColor: AppColors.primaryButtonBg(context),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah PIC'),
      ),
      body: peopleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (people) {
          if (people.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.groups_2_outlined,
                      size: 56,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Direktori Masih Kosong',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Daftarkan BOD, rekan Manager, dan profil Anda sendiri (beserta sampel suara 5–10 detik atau Voice Note WA) agar AI dapat mengenali suara pembicara secara otomatis saat rapat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: people.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final p = people[i];
              final hasVoice = p.voiceSamplePath.trim().isNotEmpty &&
                  File(p.voiceSamplePath).existsSync();
              final roleColor = switch (p.role) {
                'BOD' => AppColors.bodAccent(context),
                'MANAGER' => AppColors.primaryAccent(context),
                _ => AppColors.tealAccent(context),
              };
              return Card(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: roleColor.withValues(alpha: 0.14),
                    child: Text(
                      p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: roleColor,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (hasVoice)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.tealAccent(context)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 12,
                                  color: AppColors.tealAccent(context),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  p.voiceSampleDurationSec > 0
                                      ? '${p.voiceSampleDurationSec}d'
                                      : 'Suara',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.tealAccent(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (p.isSelf)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent(context)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'SAYA',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryAccent(context),
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    [
                      AppFormatters.roleLabel(p.role),
                      if (p.department.isNotEmpty) p.department,
                      if (p.phoneWa.isNotEmpty) 'WA: ${p.phoneWa}',
                    ].join(' • '),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () => _showPersonSheet(context, ref, existing: p),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PersonEditorSheet extends ConsumerStatefulWidget {
  const _PersonEditorSheet({this.existing});

  final PeopleTableData? existing;

  @override
  ConsumerState<_PersonEditorSheet> createState() => _PersonEditorSheetState();
}

class _PersonEditorSheetState extends ConsumerState<_PersonEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _aliasCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;

  late String _role;
  late bool _isSelf;
  String _voiceSamplePath = '';
  int _voiceSampleDurationSec = 0;

  bool _recordingSample = false;
  int _recElapsed = 0;
  Timer? _recTimer;
  bool _playingSample = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _aliasCtrl = TextEditingController(text: e?.aliases ?? '');
    _deptCtrl = TextEditingController(text: e?.department ?? '');
    _phoneCtrl = TextEditingController(text: e?.phoneWa ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _role = e?.role ?? 'MANAGER';
    _isSelf = e?.isSelf ?? false;
    _voiceSamplePath = e?.voiceSamplePath ?? '';
    _voiceSampleDurationSec = e?.voiceSampleDurationSec ?? 0;
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    if (_recordingSample) {
      ref.read(audioEngineProvider).stopRecording();
      ref.read(suppressAutoLockProvider.notifier).release();
    }
    if (_playingSample) {
      ref.read(audioEngineProvider).stopPlayback();
    }
    _nameCtrl.dispose();
    _aliasCtrl.dispose();
    _deptCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecordSample() async {
    final audio = ref.read(audioEngineProvider);
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);

    if (_recordingSample) {
      await _stopSampleRecording();
      return;
    }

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
        const SnackBar(content: Text('Izin mikrofon dibutuhkan untuk rekam profil suara.')),
      );
      return;
    }

    final outPath = await audio.createAudioOutputPath(prefix: 'voiceprint');
    lockNotifier.acquire();
    try {
      await audio.startRecording(
        path: outPath,
        title: 'Merekam Profil Suara (5–10 detik)',
      );
      setState(() {
        _recordingSample = true;
        _recElapsed = 0;
      });
      _recTimer?.cancel();
      _recTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        if (!mounted) return;
        setState(() => _recElapsed++);
        // Auto-stop at 12 seconds to keep voiceprint lightweight (~70 KB)
        if (_recElapsed >= 12) {
          await _stopSampleRecording();
        }
      });
    } catch (e) {
      lockNotifier.release();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal rekam sampel suara: $e')),
      );
    }
  }

  Future<void> _stopSampleRecording() async {
    _recTimer?.cancel();
    if (!_recordingSample) return;
    final res = await ref.read(audioEngineProvider).stopRecording();
    ref.read(suppressAutoLockProvider.notifier).release();
    if (!mounted) return;
    setState(() {
      _recordingSample = false;
      if (res.path != null && res.path!.isNotEmpty) {
        _voiceSamplePath = res.path!;
        _voiceSampleDurationSec =
            res.durationSec > 0 ? res.durationSec : _recElapsed;
      }
    });
  }

  Future<void> _importVoiceNote() async {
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

    final file = File(path);
    if (await file.length() > 700 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pilih klip suara singkat (5–20 detik, maks. 700 KB) seperti Voice Note WA agar analisa cepat.',
          ),
        ),
      );
      return;
    }

    final saved = await ref.read(audioEngineProvider).copyImportedAudio(path);
    if (!mounted) return;
    setState(() {
      _voiceSamplePath = saved.path;
      _voiceSampleDurationSec = 0;
    });
  }

  Future<void> _togglePlaySample() async {
    if (_voiceSamplePath.isEmpty || !File(_voiceSamplePath).existsSync()) return;
    final audio = ref.read(audioEngineProvider);
    if (_playingSample) {
      await audio.stopPlayback();
      setState(() => _playingSample = false);
      return;
    }
    try {
      await audio.playAudio(_voiceSamplePath);
      setState(() => _playingSample = true);
    } catch (_) {}
  }

  Future<void> _removeSample() async {
    if (_playingSample) {
      await ref.read(audioEngineProvider).stopPlayback();
    }
    if (_voiceSamplePath.isNotEmpty) {
      try {
        final f = File(_voiceSamplePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _playingSample = false;
      _voiceSamplePath = '';
      _voiceSampleDurationSec = 0;
    });
  }

  Future<void> _save() async {
    if (_recordingSample) {
      await _stopSampleRecording();
    }
    if (_nameCtrl.text.trim().isEmpty) return;
    await ref.read(databaseProvider).upsertPerson(
          id: widget.existing?.id,
          name: _nameCtrl.text.trim(),
          aliases: _aliasCtrl.text.trim(),
          role: _role,
          department: _deptCtrl.text.trim(),
          phoneWa: _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          voiceSamplePath: _voiceSamplePath,
          voiceSampleDurationSec: _voiceSampleDurationSec,
          isSelf: _isSelf,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasVoice = _voiceSamplePath.trim().isNotEmpty &&
        File(_voiceSamplePath).existsSync();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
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
                  widget.existing == null
                      ? 'Tambah BOD / Manager / PIC'
                      : 'Edit Kontak PIC',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (widget.existing != null)
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.dangerAccent(context),
                    ),
                    onPressed: () async {
                      Navigator.pop(context);
                      await ref
                          .read(databaseProvider)
                          .softDeletePerson(widget.existing!.id);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap *',
                hintText: 'Contoh: Budi Santoso',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _aliasCtrl,
              decoration: const InputDecoration(
                labelText: 'Panggilan / Alias (Pisahkan koma)',
                hintText: 'Pak Budi, Mas Budi IT (membantu akurasi AI)',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: const InputDecoration(labelText: 'Peran'),
                    items: const [
                      DropdownMenuItem(
                        value: 'BOD',
                        child: Text('BOD / Direksi'),
                      ),
                      DropdownMenuItem(
                        value: 'MANAGER',
                        child: Text('Manager'),
                      ),
                      DropdownMenuItem(
                        value: 'STAFF',
                        child: Text('Tim / PIC'),
                      ),
                      DropdownMenuItem(
                        value: 'EXTERNAL',
                        child: Text('Eksternal'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _role = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _deptCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Departemen',
                      hintText: 'Finance / IT / Ops',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp (untuk Follow-Up 1 Ketuk)',
                hintText: '0812xxxxxxxx',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (Opsional)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),

            // Voiceprint Reference Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tealAccent(context).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.tealAccent(context).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.graphic_eq_rounded,
                        size: 18,
                        color: AppColors.tealAccent(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Profil Suara AI (Pengenalan Pembicara)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.tealAccent(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasVoice
                        ? 'Profil suara tersimpan${_voiceSampleDurationSec > 0 ? ' ($_voiceSampleDurationSec detik)' : ''}. AI otomatis mencocokkan suara ini saat rapat.'
                        : 'Rekam suara 5–10 detik atau import Voice Note WA orang ini agar AI otomatis mengenali suaranya saat rapat.',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: _recordingSample
                              ? AppColors.danger
                              : null,
                          foregroundColor:
                              _recordingSample ? Colors.white : null,
                        ),
                        onPressed: _toggleRecordSample,
                        icon: Icon(
                          _recordingSample
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          size: 16,
                        ),
                        label: Text(
                          _recordingSample
                              ? 'Stop (${_recElapsed}d / 12d)'
                              : (hasVoice ? 'Rekam Ulang' : 'Rekam 5–10d'),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _recordingSample ? null : _importVoiceNote,
                        icon: const Icon(Icons.audio_file_outlined, size: 16),
                        label: const Text('Import Voice Note'),
                      ),
                      if (hasVoice && !_recordingSample) ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: _togglePlaySample,
                          icon: Icon(
                            _playingSample
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 16,
                          ),
                          label: Text(_playingSample ? 'Stop' : 'Putar'),
                        ),
                        IconButton(
                          tooltip: 'Hapus sampel suara',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.dangerAccent(context),
                          ),
                          onPressed: _removeSample,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ini Profil Saya (Manager Pengguna App)'),
              subtitle: const Text(
                'AI otomatis menandai tugas Anda ke tab "Tugas Saya".',
                style: TextStyle(fontSize: 12),
              ),
              value: _isSelf,
              onChanged: (v) => setState(() => _isSelf = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Simpan ke Direktori'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
