import 'package:material_ui/material_ui.dart';
import 'package:notula_ai/core/theme/app_theme.dart';
import 'package:notula_ai/features/settings/ai_settings_screen.dart';
import 'package:notula_ai/features/settings/company_letterhead_screen.dart';
import 'package:notula_ai/features/wifi_sync/wifi_sync_screen.dart';

enum GuideTopic {
  overview,
  setupAndPrivacy,
  captureAndMom,
  audioAndRegenerate,
  actionsAndFollowUp,
  wifiSync,
}

/// Reusable `(?)` help icon button placed consistently across AppBars so users
/// can open context-aware guidance from any screen in 1 tap.
class GuideHelpButton extends StatelessWidget {
  const GuideHelpButton({
    super.key,
    this.initialTopic = GuideTopic.overview,
  });

  final GuideTopic initialTopic;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Panduan Penggunaan (How to Use)',
      icon: const Icon(Icons.help_outline_rounded),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AppGuideScreen(initialTopic: initialTopic),
          ),
        );
      },
    );
  }
}

class AppGuideScreen extends StatelessWidget {
  const AppGuideScreen({
    super.key,
    this.initialTopic = GuideTopic.overview,
  });

  final GuideTopic initialTopic;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan NotulaAI'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 3-Step Visual Quick Start Card
          Card(
            color: AppColors.primaryAccent(context).withValues(alpha: 0.11),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.rocket_launch_rounded,
                        color: AppColors.primaryAccent(context),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Mulai Cepat dalam 3 Langkah',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'NotulaAI dirancang offline-first khusus Manager & BOD agar hasil rapat langsung jadi MOM rapi, tereksekusi, dan tidak ada yang lupa.',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  const _QuickStepRow(
                    number: '1',
                    title: 'Atur AI (BYOK) & Logo Kop PDF',
                    detail:
                        'Masukkan API Key Gemini atau 9Router di Setelan, lalu unggah logo perusahaan untuk kop PDF resmi.',
                  ),
                  const SizedBox(height: 8),
                  const _QuickStepRow(
                    number: '2',
                    title: 'Tangkap Rapat dengan 1 Ketuk',
                    detail:
                        'Tekan "Catat Rapat" → pilih Rekam Live, Voice Debrief BOD, atau Foto Whiteboard / Import Audio.',
                  ),
                  const SizedBox(height: 8),
                  const _QuickStepRow(
                    number: '3',
                    title: 'Review 30 Detik, Bagikan & Kawal',
                    detail:
                        'Cek keputusan, rincian revisi & PIC → bagikan via WhatsApp, PDF Formal, atau Sync Wi-Fi Lokal.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: AppColors.bodAccent(context),
                        ),
                        label: const Text('Buka Pengaturan AI'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AiSettingsScreen(),
                            ),
                          );
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.business_rounded,
                          size: 16,
                          color: AppColors.tealAccent(context),
                        ),
                        label: const Text('Atur Kop & Logo PDF'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CompanyLetterheadScreen(),
                            ),
                          );
                        },
                      ),
                      ActionChip(
                        avatar: Icon(
                          Icons.wifi_tethering_rounded,
                          size: 16,
                          color: AppColors.infoAccent(context),
                        ),
                        label: const Text('Buka Sync Wi-Fi'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const WifiSyncScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          _GuideSectionCard(
            icon: Icons.mic_rounded,
            accent: AppColors.dangerAccent(context),
            title: '1. Cara Merekam & Menangkap Rapat',
            subtitle: 'Rekam Live, Voice Debrief BOD & Foto Whiteboard',
            initiallyExpanded: initialTopic == GuideTopic.captureAndMom ||
                initialTopic == GuideTopic.overview,
            steps: const [
              'Tekan tombol "Catat Rapat" di pojok kanan bawah dari layar mana saja.',
              'Mode Rekam Live: merekam audio terus berjalan aman walau layar HP terkunci. Gunakan tombol cepat Bookmark (Keputusan / Action / Penting) saat momen krusial terjadi tanpa perlu mengetik.',
              'Mode Voice Debrief (BOD Sensitif): bila rapat tidak boleh direkam, cukup ceritakan ulang inti rapat selama 1–2 menit seusai rapat dan AI langsung menyusun MOM formalnya.',
              'Mode Scan / Import: foto papan tulis/slide atau import rekaman Zoom/Teams/WhatsApp untuk dirangkum AI.',
              'Generate AI Anti-Putus (Layar Redup & Background): saat AI menyusun MOM, layar otomatis diredupkan (tetap menyala hemat baterai — tersedia tombol Terangkan/Redupkan Layar) dan dilindungi layanan latar belakang + WifiLock agar proses AI tetap berjalan aman walau layar HP dikunci.',
              'Simpan profil suara (5–10 detik) di Direktori BOD & Manager agar AI dapat mengenali siapa yang berbicara & menghitung jumlah peserta secara otomatis.',
            ],
          ),

          const SizedBox(height: 10),

          _GuideSectionCard(
            icon: Icons.graphic_eq_rounded,
            accent: AppColors.primaryAccent(context),
            title: '2. Putar Ulang Audio, Detail Revisi & Regenerate AI',
            subtitle: 'Geser progress bar audio, cek revisi & proses ulang AI',
            initiallyExpanded: initialTopic == GuideTopic.audioAndRegenerate,
            steps: const [
              'Pemutar Audio Interaktif: di Detail MOM, geser progress bar (slider) langsung ke menit/detik yang diinginkan, gunakan tombol -15d / +15d, ubah kecepatan putar (1.0x s/d 2.0x), atau ketuk chip Bookmark untuk melompat tepat ke momen tersebut.',
              'Bagikan Voice Note Saja ke WhatsApp / Telegram: ketuk tombol "Share WA / TG" langsung pada kartu rekaman suara (atau menu ⋮ → Bagikan Voice Note Saja) untuk mengirim file audio saja tanpa teks MOM dengan nama file rapi.',
              'Rincian Revisi & Perubahan: perubahan spesifik (mis. Google Form soal no.1 → rating 1 s/d 10) tercatat item per item. Ketuk kartu revisi untuk mengedit atau menandainya Privat.',
              'Regenerate MOM dengan AI: ketuk tombol "Regenerate" di Detail Rapat jika ingin melengkapi MOM. Anda bisa menulis instruksi tambahan (atau pilih chip cepat), menambah foto whiteboard yang tertinggal, atau merekam Voice Note susulan.',
              'Status Action Item yang sudah dicentang Selesai otomatis dipertahankan saat Regenerate MOM.',
            ],
          ),

          const SizedBox(height: 10),

          _GuideSectionCard(
            icon: Icons.wifi_tethering_rounded,
            accent: AppColors.infoAccent(context),
            title: '3. Share & Sync via Wi-Fi Lokal (MOM & Rekaman Suara)',
            subtitle: 'Transfer langsung antar-HP NotulaAI tanpa internet',
            initiallyExpanded: initialTopic == GuideTopic.wifiSync,
            steps: const [
              'Pastikan kedua HP (Pengirim & Penerima) terhubung ke jaringan Wi-Fi atau Hotspot HP yang sama.',
              'Pengirim: buka "Sync Wi-Fi" dari Beranda, Daftar Rapat, atau langsung ketuk "Kirim Audio (Wi-Fi)" pada kartu pemutar audio di Detail MOM.',
              'Pilih Mode Berbagi: "MOM + Audio" (lengkap), "Audio Saja" (kirim file rekaman suara langsung tanpa teks MOM), atau "MOM Saja" (ringkas tanpa audio).',
              'Tekan "Aktifkan Berbagi via Wi-Fi" → layar menampilkan PIN 6 Digit dan Alamat Manual (IP:Port). Semua data & rekaman suara dienkripsi end-to-end dengan AES-256-GCM.',
              'Penerima: buka tab "Terima / Sync" → ketuk nama pengirim yang muncul otomatis (atau masukkan IP:Port manual jika Wi-Fi kantor membatasi broadcast) → masukkan PIN 6 digit → pilih rapat → Sync!',
              'Anti-Duplikat: saat menerima mode "Audio Saja" untuk rapat yang sudah ada, rekaman suara otomatis digabungkan tanpa menimpa MOM yang sudah Anda buat.',
            ],
          ),

          const SizedBox(height: 10),

          _GuideSectionCard(
            icon: Icons.task_alt_rounded,
            accent: AppColors.tealAccent(context),
            title: '4. Tindak Lanjut Anti-Lupa, Follow-Up WA & PDF Resmi',
            subtitle: 'Pengingat H-2/H-1/Hari-H, WA 3 nada & Kop PDF Berlogo',
            initiallyExpanded: initialTopic == GuideTopic.actionsAndFollowUp,
            steps: const [
              'Buka tab "Tindak Lanjut" untuk memantau tugas Terlambat, Tugas Saya, dan Delegasi ke PIC lain. Geser kartu ke kanan untuk menandai Selesai dengan cepat.',
              'Ketuk "Follow-Up WA" pada tugas mana saja untuk menyusun pesan penagihan otomatis dengan 3 pilihan nada: Rekan Manager, Tegas H-0, atau Update BOD — langsung membuka chat WhatsApp PIC.',
              'Gunakan "Pre-Meeting Brief" di Beranda sebelum masuk rapat rutin agar semua tugas tertunda dari rapat sebelumnya langsung siap ditagih (dan bisa di-carry-over otomatis).',
              'Di Detail MOM, ketuk "Share WhatsApp" (4 format: Lengkap, Action, Per PIC, Per Suara) atau "PDF Formal" untuk ekspor dokumen A4 berlogo perusahaan.',
              'Jika nama/logo perusahaan diubah di Setelan, NotulaAI otomatis menawarkan Regenerate PDF agar seluruh arsip mengikuti kop terbaru.',
            ],
          ),

          const SizedBox(height: 10),

          _GuideSectionCard(
            icon: Icons.shield_outlined,
            accent: AppColors.bodAccent(context),
            title: '5. Persiapan AI (BYOK), Privasi BOD & Backup',
            subtitle: 'Gemini / 9Router, item Privat, PIN Biometrik & .notula',
            initiallyExpanded: initialTopic == GuideTopic.setupAndPrivacy,
            steps: const [
              'Pengaturan AI (BYOK): pilih Gemini API (langsung pakai API Key Google AI Studio) atau 9Router (OpenAI-compatible) di Setelan → Pengaturan AI.',
              'Privasi Rapat BOD: tandai keputusan, revisi, atau action item sebagai "Privat", atau isi "Catatan Pribadi Manager" — item bertanda Privat tidak pernah ikut terkirim ke WhatsApp, PDF, maupun Wi-Fi Sync (kecuali Anda aktifkan manual).',
              'Kunci Aplikasi: aktifkan PIN 6 Digit + Sidik Jari/Wajah di Setelan. Kunci otomatis ditangguhkan sementara saat Anda sedang merekam rapat atau melakukan Wi-Fi Sync.',
              'Backup Offline Terenkripsi: simpan seluruh database MOM ke file `.notula` terenkripsi AES-256-GCM sebelum berganti HP.',
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickStepRow extends StatelessWidget {
  const _QuickStepRow({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primaryAccent(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: accent,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              Text(
                detail,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideSectionCard extends StatelessWidget {
  const _GuideSectionCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.steps,
    this.initiallyExpanded = false,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final List<String> steps;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: accent, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: steps.asMap().entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.key + 1}. ',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: accent,
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 13, height: 1.42),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
