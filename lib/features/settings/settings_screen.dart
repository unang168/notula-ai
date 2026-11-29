import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notula_ai/core/notifications/action_notification_service.dart';
import 'package:notula_ai/core/providers/app_providers.dart';
import 'package:notula_ai/core/security/backup_crypto_service.dart';
import 'package:notula_ai/core/security/secure_storage_service.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/directory/directory_screen.dart';
import 'package:notula_ai/features/settings/ai_settings_screen.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  ActionNotificationSettings _notifSettings = const ActionNotificationSettings(
    enabled: true,
    reminderHour: 8,
    morningBriefEnabled: true,
  );
  bool _lockEnabled = false;
  bool _bioEnabled = false;
  bool _canBio = false;

  @override
  void initState() {
    super.initState();
    _refreshLocalState();
  }

  Future<void> _refreshLocalState() async {
    final ns = await ref.read(notificationServiceProvider).loadSettings();
    final lockSvc = ref.read(appLockServiceProvider);
    final lock = await lockSvc.isLockEnabled();
    final bio = await lockSvc.isBiometricEnabled();
    final canBio = await lockSvc.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _notifSettings = ns;
      _lockEnabled = lock;
      _bioEnabled = bio;
      _canBio = canBio;
    });
  }

  Future<void> _editCompanyProfile(CompanyProfile current) async {
    final compCtrl = TextEditingController(text: current.companyName);
    final nameCtrl = TextEditingController(text: current.managerName);
    final deptCtrl = TextEditingController(text: current.managerDepartment);
    var audioPolicy = current.autoDeleteAudioPolicy;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Profil Manager & Kop PDF'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: compCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Perusahaan (Kop PDF & WA)',
                    hintText: 'PT Maju Bersama Nusantara',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Anda (Penyusun MOM)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Departemen / Jabatan',
                    hintText: 'Operations Manager',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: audioPolicy,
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
                    if (v != null) setModalState(() => audioPolicy = v);
                  },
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
      await ref.read(companyProfileProvider.notifier).save(
            CompanyProfile(
              companyName: compCtrl.text.trim(),
              managerName: nameCtrl.text.trim(),
              managerDepartment: deptCtrl.text.trim(),
              autoDeleteAudioPolicy: audioPolicy,
            ),
          );
    }
  }

  Future<void> _setupPinDialog() async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Atur PIN Keamanan 6 Digit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Masukkan 6 Digit PIN'),
            ),
            TextField(
              controller: confirmCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Konfirmasi PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aktifkan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final pin = pinCtrl.text.trim();
      if (pin.length != 6 || pin != confirmCtrl.text.trim()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PIN harus 6 digit angka dan cocok dengan konfirmasi.'),
          ),
        );
        return;
      }
      await ref.read(appLockServiceProvider).setPin(pin);
      await _refreshLocalState();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kunci PIN 6 digit berhasil diaktifkan.')),
      );
    }
  }

  Future<void> _exportEncryptedBackup() async {
    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup Terenkripsi (.notula)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Data seluruh MOM, Keputusan, Action Items, dan Direktori PIC akan dienkripsi menggunakan AES-256-GCM.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password Enkripsi (min. 4 karakter)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Export'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    try {
      final payload = await ref.read(databaseProvider).exportBackupPayload();
      final bytes = await BackupCryptoService.encryptPayload(
        payload: payload,
        password: passCtrl.text.trim(),
      );
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final file = File(p.join(dir.path, 'NotulaAI_Backup_$stamp.notula'));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Backup Terenkripsi NotulaAI',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal export backup: $e')),
      );
    } finally {
      lockNotifier.release();
    }
  }

  Future<void> _restoreEncryptedBackup() async {
    final lockNotifier = ref.read(suppressAutoLockProvider.notifier);
    lockNotifier.acquire();
    PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(type: FileType.any);
    } finally {
      lockNotifier.release();
    }
    if (picked == null || !mounted) return;

    final passCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup Terenkripsi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Perhatian: Data lokal saat ini akan diganti dengan isi file backup.',
              style: TextStyle(fontSize: 13, color: AppColors.danger),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Masukkan Password Backup',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    try {
      final bytes = await picked.readAsBytes();
      final payload = await BackupCryptoService.decryptPayload(
        encryptedBytes: bytes,
        password: passCtrl.text.trim(),
      );
      await ref.read(databaseProvider).importBackupPayload(payload);
      await ref.read(notificationServiceProvider).rescheduleAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Restore backup berhasil! Seluruh data MOM pulih.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Restore gagal (password salah / file rusak): $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final peopleAsync = ref.watch(peopleListProvider);
    final aiConfigAsync = ref.watch(aiConfigProvider);
    final profile = ref.watch(companyProfileProvider).asData?.value ??
        const CompanyProfile();
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Setelan & Direktori')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Core Setup Card
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.groups_rounded,
                    color: AppColors.primaryAccent(context),
                  ),
                  title: const Text(
                    'Direktori BOD, Manager & PIC',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${peopleAsync.asData?.value.length ?? 0} kontak terdaftar (kamus nama AI & nomor WA)',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DirectoryScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.bodAccent(context),
                  ),
                  title: const Text(
                    'Pengaturan AI (BYOK)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    aiConfigAsync.asData?.value.isConfigured == true
                        ? 'Aktif: ${aiConfigAsync.asData!.value.activeModelLabel}'
                        : 'Belum dikonfigurasi — ketuk untuk atur Gemini / 9Router',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AiSettingsScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.business_rounded,
                    color: AppColors.tealAccent(context),
                  ),
                  title: const Text(
                    'Profil Perusahaan, Kop PDF & Audio',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      if (profile.companyName.isNotEmpty) profile.companyName,
                      if (profile.managerName.isNotEmpty) profile.managerName,
                      'Audio: ${profile.autoDeleteAudioPolicy}',
                    ].join(' • '),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editCompanyProfile(profile),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Notifications Card
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(
                    'Pengingat Anti-Lupa (Notifikasi Lokal)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Aktifkan Pengingat H-2, H-1 & Hari-H'),
                  subtitle: const Text(
                    'Berjalan lokal di HP walau aplikasi tertutup',
                  ),
                  value: _notifSettings.enabled,
                  onChanged: (v) async {
                    await ref.read(keyStoreProvider).write(
                          StorageKeys.notificationsEnabled,
                          v ? 'true' : 'false',
                        );
                    final svc = ref.read(notificationServiceProvider);
                    if (v) {
                      await svc.requestPermissions();
                      await svc.rescheduleAll();
                    } else {
                      await svc.cancelAll();
                    }
                    await _refreshLocalState();
                  },
                ),
                SwitchListTile(
                  title: const Text('Morning Briefing Hari Kerja'),
                  subtitle: Text(
                    'Ringkasan tugas terlambat & hari ini pukul ${_notifSettings.reminderHour.toString().padLeft(2, '0')}:00',
                  ),
                  value: _notifSettings.morningBriefEnabled,
                  onChanged: _notifSettings.enabled
                      ? (v) async {
                          await ref.read(keyStoreProvider).write(
                                StorageKeys.morningBriefEnabled,
                                v ? 'true' : 'false',
                              );
                          await ref
                              .read(notificationServiceProvider)
                              .rescheduleAll();
                          await _refreshLocalState();
                        }
                      : null,
                ),
                ListTile(
                  title: const Text('Jam Pengingat Harian'),
                  trailing: DropdownButton<int>(
                    value: _notifSettings.reminderHour,
                    underline: const SizedBox.shrink(),
                    items: List.generate(
                      12,
                      (i) => DropdownMenuItem(
                        value: i + 6,
                        child: Text('${(i + 6).toString().padLeft(2, '0')}:00'),
                      ),
                    ),
                    onChanged: (h) async {
                      if (h == null) return;
                      await ref
                          .read(keyStoreProvider)
                          .write(StorageKeys.reminderHour, '$h');
                      await ref
                          .read(notificationServiceProvider)
                          .rescheduleAll();
                      await _refreshLocalState();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.notifications_active_outlined, size: 18),
                    label: const Text('Tes Notifikasi (10 Detik)'),
                    onPressed: () async {
                      try {
                        await ref
                            .read(notificationServiceProvider)
                            .scheduleTestInSeconds(seconds: 10);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Tes notifikasi dijadwalkan! Tutup app dan tunggu 10 detik.',
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Gagal tes notifikasi: $e')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Security & Encrypted Backup Card
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Text(
                    'Keamanan Rapat BOD & Backup Terenkripsi',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Kunci Aplikasi (PIN 6 Digit)'),
                  subtitle: const Text('Auto-lock saat aplikasi ditinggalkan'),
                  value: _lockEnabled,
                  onChanged: (v) async {
                    if (v) {
                      await _setupPinDialog();
                    } else {
                      await ref.read(appLockServiceProvider).disableLock();
                      await _refreshLocalState();
                    }
                  },
                ),
                if (_lockEnabled && _canBio)
                  SwitchListTile(
                    title: const Text('Buka Kunci dengan Sidik Jari / Wajah'),
                    value: _bioEnabled,
                    onChanged: (v) async {
                      await ref
                          .read(appLockServiceProvider)
                          .setBiometricEnabled(v);
                      await _refreshLocalState();
                    },
                  ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.enhanced_encryption_outlined),
                  title: const Text('Export Backup Terenkripsi (.notula)'),
                  subtitle: const Text('PBKDF2 + AES-256-GCM offline'),
                  onTap: _exportEncryptedBackup,
                ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore dari File Backup (.notula)'),
                  onTap: _restoreEncryptedBackup,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Appearance
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tema Tampilan',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Terang'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Gelap'),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (v) => ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(v.first),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
