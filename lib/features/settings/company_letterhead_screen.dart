import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/export/mom_export_service.dart';

class CompanyLetterheadScreen extends ConsumerStatefulWidget {
  const CompanyLetterheadScreen({super.key});

  @override
  ConsumerState<CompanyLetterheadScreen> createState() =>
      _CompanyLetterheadScreenState();
}

class _CompanyLetterheadScreenState
    extends ConsumerState<CompanyLetterheadScreen> {
  final _companyCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _managerCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();

  String _logoPath = '';
  String _audioPolicy = 'never';
  bool _loaded = false;
  bool _regenerating = false;
  String _regenProgress = '';

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _subtitleCtrl.dispose();
    _managerCtrl.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final profile = await ref.read(companyProfileProvider.future);
    if (!mounted) return;
    setState(() {
      _companyCtrl.text = profile.companyName;
      _subtitleCtrl.text = profile.companySubtitle;
      _managerCtrl.text = profile.managerName;
      _deptCtrl.text = profile.managerDepartment;
      _logoPath = profile.companyLogoPath;
      _audioPolicy = profile.autoDeleteAudioPolicy;
      _loaded = true;
    });
  }

  Future<void> _pickLogoFromGallery() async {
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    } finally {
      lockNotifier.release();
    }
    if (picked == null) return;
    final savedPath =
        await ref.read(audioEngineProvider).saveCompanyLogo(picked.path);
    if (!mounted) return;
    setState(() => _logoPath = savedPath);
  }

  Future<void> _pickLogoFile() async {
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(type: FileType.image);
    } finally {
      lockNotifier.release();
    }
    final path = picked?.path;
    if (path == null) return;
    final savedPath = await ref.read(audioEngineProvider).saveCompanyLogo(path);
    if (!mounted) return;
    setState(() => _logoPath = savedPath);
  }

  Future<void> _removeLogo() async {
    setState(() => _logoPath = '');
  }

  Future<void> _runRegeneratePdfs({
    required CompanyProfile profile,
    required bool includeAllMeetings,
  }) async {
    setState(() {
      _regenerating = true;
      _regenProgress = 'Menyiapkan dokumen MOM...';
    });
    try {
      final count = await MomExportService.regenerateAllPdfs(
        db: ref.read(databaseProvider),
        profile: profile,
        includeAllMeetings: includeAllMeetings,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _regenProgress = 'Memperbarui PDF $done / $total...';
            });
          }
        },
      );
      if (!mounted) return;
      setState(() => _regenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            count > 0
                ? 'Berhasil regenerate $count dokumen PDF dengan kop & logo terbaru!'
                : 'Belum ada dokumen PDF rapat untuk diperbarui.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _regenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Gagal regenerate PDF: $e'),
        ),
      );
    }
  }

  Future<void> _save() async {
    final result = await ref.read(companyProfileProvider.notifier).save(
          CompanyProfile(
            companyName: _companyCtrl.text.trim(),
            companySubtitle: _subtitleCtrl.text.trim(),
            companyLogoPath: _logoPath,
            managerName: _managerCtrl.text.trim(),
            managerDepartment: _deptCtrl.text.trim(),
            autoDeleteAudioPolicy: _audioPolicy,
          ),
        );

    if (!mounted) return;
    final meetings = await ref.read(databaseProvider).getMeetingsWithSummary();
    final archivedPdfCount = meetings
        .where((m) => m.meeting.lastPdfPath.trim().isNotEmpty)
        .length;

    if (result.letterheadChanged && meetings.isNotEmpty && mounted) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Data Master Kop PDF Berubah'),
          content: Text(
            archivedPdfCount > 0
                ? 'Terdapat $archivedPdfCount file PDF arsip (dari total ${meetings.length} rapat) yang masih memakai kop/logo lama. Ingin regenerate PDF sekarang?'
                : 'Master Kop PDF & logo baru telah disimpan. Ingin langsung men-generate arsip PDF terbaru untuk seluruh ${meetings.length} rapat Anda?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'later'),
              child: const Text('Nanti Saja'),
            ),
            if (archivedPdfCount > 0)
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, 'archived'),
                child: Text('Regenerate $archivedPdfCount PDF'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'all'),
              child: Text('Regenerate Semua (${meetings.length})'),
            ),
          ],
        ),
      );
      if (choice == 'archived') {
        await _runRegeneratePdfs(
          profile: result.saved,
          includeAllMeetings: false,
        );
      } else if (choice == 'all') {
        await _runRegeneratePdfs(
          profile: result.saved,
          includeAllMeetings: true,
        );
      }
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil perusahaan & kop PDF tersimpan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(companyProfileProvider);
    final meetingsAsync = ref.watch(meetingsSummaryProvider);

    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final hasLogo = _logoPath.trim().isNotEmpty && File(_logoPath).existsSync();
    final savedProfile = profileAsync.asData?.value ?? const CompanyProfile();
    final meetings = meetingsAsync.asData?.value ?? const [];
    final archivedCount = meetings
        .where((m) => m.meeting.lastPdfPath.trim().isNotEmpty)
        .length;
    final outdatedCount = meetings
        .where(
          (m) =>
              m.meeting.lastPdfPath.trim().isNotEmpty &&
              m.meeting.lastPdfLetterheadVersion <
                  savedProfile.letterheadVersion,
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kop PDF & Profil Perusahaan'),
        actions: [
          TextButton(
            onPressed: _regenerating ? null : _save,
            child: const Text('Simpan'),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Live Executive PDF Letterhead Preview
              const Text(
                'Pratinjau Kop PDF Resmi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.only(bottom: 8),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.primaryNavy,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (hasLogo) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.file(
                                File(_logoPath),
                                width: 44,
                                height: 44,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ] else
                            Container(
                              width: 44,
                              height: 44,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: const Icon(
                                Icons.business_rounded,
                                color: AppColors.primaryNavy,
                                size: 22,
                              ),
                            ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _companyCtrl.text.trim().isEmpty
                                      ? 'NAMA PERUSAHAAN ANDA'
                                      : _companyCtrl.text.trim().toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.primaryNavy,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                if (_subtitleCtrl.text.trim().isNotEmpty)
                                  Text(
                                    _subtitleCtrl.text.trim(),
                                    style: const TextStyle(
                                      color: Color(0xFF475569),
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: AppColors.primaryNavy),
                            ),
                            child: const Text(
                              'MOM/2026/11/001',
                              style: TextStyle(
                                color: AppColors.primaryNavy,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MINUTES OF MEETING (MOM)',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            'Rapat Koordinasi BOD & Antar-Manager',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Upload Logo Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Logo Perusahaan (Kop PDF)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gunakan PNG transparan atau JPG resolusi jernih. Logo disimpan 100% lokal di HP Anda.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: Text(hasLogo ? 'Ganti dari Galeri' : 'Upload dari Galeri'),
                            onPressed: _pickLogoFromGallery,
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.upload_file_rounded, size: 18),
                            label: const Text('Pilih File PNG/JPG'),
                            onPressed: _pickLogoFile,
                          ),
                          if (hasLogo)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    AppColors.dangerAccent(context),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              label: const Text('Hapus Logo'),
                              onPressed: _removeLogo,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Master Data Form
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Identitas Perusahaan & Penyusun MOM',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _companyCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Nama Perusahaan (Kop PDF & WA)',
                          hintText: 'PT Maju Bersama Nusantara',
                          prefixIcon: Icon(Icons.business_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _subtitleCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Subjudul / Alamat / Divisi (Opsional)',
                          hintText: 'Jl. Jenderal Sudirman Kav. 10, Jakarta • Operational HQ',
                          prefixIcon: Icon(Icons.location_city_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _managerCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Anda (Blok Tanda Tangan Penyusun)',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _deptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Jabatan / Departemen Anda',
                          hintText: 'Operations Manager',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _audioPolicy,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kebijakan Auto-Delete Audio',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'never',
                            child: Text('Simpan manual (tidak auto-hapus)'),
                          ),
                          DropdownMenuItem(
                            value: 'after_final',
                            child: Text('Hapus segera setelah MOM Final (BOD Safe)'),
                          ),
                          DropdownMenuItem(
                            value: 'after_7_days',
                            child: Text('Hapus otomatis setelah 7 hari'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _audioPolicy = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _regenerating ? null : _save,
                          icon: const Icon(Icons.save_rounded),
                          label: const Text('Simpan Master Kop PDF'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Batch Regenerate PDF Card
              Card(
                color: outdatedCount > 0
                    ? AppColors.warningAccent(context).withValues(alpha: 0.12)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.autorenew_rounded,
                            color: outdatedCount > 0
                                ? AppColors.warningAccent(context)
                                : AppColors.primaryAccent(context),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Regenerate Arsip PDF',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          if (outdatedCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningAccent(context)
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$outdatedCount perlu update',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.warningAccent(context),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        outdatedCount > 0
                            ? 'Ada $outdatedCount file PDF arsip yang dibuat sebelum perubahan kop/logo terakhir. Regenerate agar seluruh PDF seragam.'
                            : 'Total ${meetings.length} rapat tersimpan ($archivedCount arsip PDF sudah memakai kop versi v${savedProfile.letterheadVersion}).',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (archivedCount > 0)
                            OutlinedButton.icon(
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text('Regenerate Arsip ($archivedCount)'),
                              onPressed: _regenerating
                                  ? null
                                  : () => _runRegeneratePdfs(
                                        profile: savedProfile,
                                        includeAllMeetings: false,
                                      ),
                            ),
                          FilledButton.tonalIcon(
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                            label: Text(
                              'Regenerate Semua Rapat (${meetings.length})',
                            ),
                            onPressed: _regenerating || meetings.isEmpty
                                ? null
                                : () => _runRegeneratePdfs(
                                      profile: savedProfile,
                                      includeAllMeetings: true,
                                    ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (_regenerating)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(32),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text(_regenProgress),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
