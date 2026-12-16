# NotulaAI — Asisten MOM & Action Accountability untuk Manager (Offline-First + AI BYOK)

**NotulaAI** adalah aplikasi mobile Flutter (*Android-first*, siap iOS) yang dirancang khusus untuk **Manager yang sering rapat dengan BOD maupun antar-Manager departemen lain** agar setiap keputusan rapat tidak pernah menguap dan benar-benar tereksekusi.

---

## Unduh APK (Gratis via GitHub Releases)

👉 Unduh versi terbaru di **[Halaman Releases NotulaAI](https://github.com/unang168/notula-ai/releases/latest)** lalu pilih file **`NotulaAI-v1.5.0-arm64-v8a.apk`** (untuk sebagian besar HP Android modern 64-bit).

### Cara Install di HP Android
1. Unduh file `NotulaAI-v1.5.0-arm64-v8a.apk` dari menu **Releases** di HP Android Anda.
2. Ketuk file APK hasil unduhan.
3. Jika Android menampilkan peringatan keamanan, pilih **Setelan / Settings** → aktifkan **Izinkan dari sumber ini (*Install unknown apps*)** untuk browser/File Manager Anda.
4. Ketuk **Install** dan buka **NotulaAI**.

> **Catatan Update di Masa Depan:** Semua rilis resmi ditandatangani dengan *release keystore* yang sama sehingga saat ada versi baru (`v1.0.1`, `v1.1.0`, dst.), Anda cukup mengunduh dan meng-install APK baru langsung di atas versi lama **tanpa kehilangan data**.

---

## Fitur Utama

- **100% Offline-First & Single-Player First:** Seluruh data MOM, keputusan, action item, dan direktori PIC tersimpan lokal di SQLite (Drift) HP Anda. BOD dan Manager lain **tidak wajib install aplikasi** — hasil MOM & follow-up mengalir langsung lewat **WhatsApp & PDF Formal**.
- **3 Mode Tangkap Rapat (*Zero-Friction Capture*):**
  1. **Rekam Live + 1-Tap Moment Bookmark:** Rekaman audio AAC `.m4a` (16 kHz / 48 kbps Mono) berjalan aman di *background* via Android *Foreground Service* (layar terkunci tetap merekam) + tombol cepat tandai `Keputusan`, `Action Item`, dan `Penting` tanpa perlu mengetik.
  2. **Voice Debrief Pasca-Rapat (Mode BOD Sensitif):** Tanpa merekam rapat langsung — cukup cerita 60–120 detik seusai rapat, AI langsung menyusun MOM formal lengkap dengan PIC dan tenggat waktu.
  3. **Multimodal Scan & Import:** Foto papan tulis/slide/catatan (otomatis terkompresi) atau import rekaman audio Zoom/Teams (`.m4a`, `.mp3`, `.wav`, dll.).
- **AI BYOK Fleksibel & Cepat (Gemini API & 9Router):**
  - **Gemini Interactions API + Files API:** Pemrosesan audio panjang + foto whiteboard sekaligus dalam 1 panggilan multimodal dengan *structured JSON output*. File audio sementara di Gemini Files API **otomatis dihapus segera setelah ekstraksi selesai** demi menjaga kerahasiaan rapat BOD.
  - **9Router / OpenAI-Compatible:** Muat daftar model otomatis (`/v1/models`), mendukung 2 tahap (`/v1/audio/transcriptions` → `/v1/chat/completions`) maupun `input_audio` langsung, mendukung *streaming* langsung, pengaturan **Model Cepat (Follow-Up / Tanya AI)** terpisah, serta optimasi `reasoning_effort` & transkrip kronologis ringkas agar generate MOM & Follow-Up jauh lebih cepat.
- **Generate AI Anti-Putus (Layar Redup Hemat Baterai + Background Service & WifiLock):** Saat AI sedang menyusun atau me-regenerate MOM, layar otomatis dijaga tetap menyala dalam mode redup (~8% dengan tombol 1-ketuk *Terangkan/Redupkan Layar*) dan dilindungi Android *Foreground Service* (`PARTIAL_WAKE_LOCK` + `WifiLock` + progres real-time di notifikasi) sehingga koneksi AI tetap aman berjalan walau layar HP dikunci/mati.
- **Pengenalan Suara Peserta & Analisa Pembahasan (*Speaker Diarization & Voiceprint*):**
  - AI otomatis menghitung **jumlah peserta rapat dari perbedaan suara**, memperkirakan **porsi bicara (%)**, serta merangkum **poin pembahasan & komitmen setiap peserta** secara terpisah.
  - Mendukung **Profil Suara (Voiceprint)** di Direktori BOD & Manager — rekam 5–10 detik atau *import* Voice Note WhatsApp mereka agar AI otomatis mengenali nama pembicara walau tidak disebut saat rapat.
  - Pembicara yang belum dikenali (`Pembicara 3`, dst.) bisa langsung diberi nama dengan 1 ketuk, dan identitasnya otomatis diperbarui ke daftar hadir serta Action Item terkait.
- **Review Cepat 30 Detik & Distribusi 1 Ketuk:**
  - Verifikasi PIC (dipetakan otomatis dari **Direktori BOD & Manager** termasuk panggilan/alias), tenggat waktu, serta tandai item/catatan **Privat** agar tidak pernah bocor saat di-share.
  - **Share WhatsApp 4 Mode:** *MOM Lengkap*, *Action Items Saja*, *Per PIC*, atau *Per Suara/Pembicara*.
  - **Export PDF Formal A4 Ber-Kop & Logo Perusahaan:** Upload logo perusahaan (PNG transparan/JPG), nama & subjudul/alamat perusahaan dengan pratinjau langsung, kode dokumen otomatis (`MOM/YYYY/MM/NNN`), lencana *Konfidensial*, daftar peserta, pembahasan per peserta, tabel keputusan & Action Plan, serta **Regenerate PDF (satuan & massal)** otomatis ketika data master kop/logo diperbarui.
- **Accountability & Anti-Lupa Engine:**
  - **Action Tracker:** Pisahkan `Tugas Saya` vs `Delegasi (PIC Lain)` vs `Terlambat (Overdue)`, kelompokkan per PIC, geser kanan untuk tandai selesai, serta export deadline ke Kalender (`.ics`).
  - **AI Follow-Up Composer (*Tone-Aware*):** Draf pesan WA siap kirim dengan 3 pilihan nada (`Rekan Manager`, `Tegas H-0`, `Update BOD`), langsung membuka chat WA PIC terkait (`wa.me`) beserta catatan riwayat penagihan (*Follow-Up Log*).
  - **Notifikasi Lokal Android:** Pengingat otomatis **H-2**, **H-1**, **Hari-H**, dan **Morning Briefing** hari kerja walaupun aplikasi tertutup.
  - **Meeting Series, Auto Carry-Over & Pre-Meeting Brief:** Tugas belum selesai otomatis terbawa ke rapat seri berikutnya + contekan pembuka rapat 1 layar sebelum masuk ruang rapat.
  - **Tanya Memori Rapat (AI Q&A):** Ajukan pertanyaan lintas seluruh riwayat MOM lengkap dengan sitasi kode & tanggal rapat.
- **Rincian Revisi Granular ("Dari Apa → Menjadi Apa"):** AI diinstruksikan khusus agar tidak meringkas secara dangkal — setiap poin revisi spesifik (mis. Google Form soal no. 1 diubah menjadi skala rating 1 s/d 10, no. 2 hanya menanyakan hal belum lengkap) dipecah rapi per item ke bagian **Rincian Revisi & Perubahan** di aplikasi, WhatsApp, dan tabel PDF formal.
- **Regenerate MOM Interaktif (Catatan + Foto + Voice Note Tambahan):** Pada rapat yang sudah memiliki MOM, ketuk tombol ✨ **Regenerate MOM** untuk menambahkan instruksi khusus ke AI (*preset* atau manual), mengunggah foto whiteboard yang tertinggal, atau merekam/import *voice note* klarifikasi tambahan tanpa kehilangan Action Item yang sudah selesai.
- **Pemutar Audio Interaktif & Share Voice Note Saja (WhatsApp / Telegram):** Geser *progress bar* (slider presisi) ke menit/detik mana saja, tombol lompat cepat `-15d` / `+15d`, kecepatan putar `1.0x–2.0x`, lompat ke momen Bookmark, serta **Share Voice Note Saja** (1 ketuk tombol **Share WA / TG** pada setiap rekaman atau *Share Semua*) untuk mengirim file audio saja tanpa teks MOM dengan nama file rapi & MIME `audio/mp4` yang langsung bisa diputar di WhatsApp/Telegram.
- **Sync & Share Rapat & Rekaman Suara via Wi-Fi Lokal (Antar-Pengguna NotulaAI):** Bagikan **MOM + Audio**, **Audio Saja** (kirim file rekaman suara langsung tanpa teks MOM), atau **MOM Saja** ke sesama pengguna NotulaAI di Wi-Fi / Hotspot sama tanpa internet. Mendukung penemuan otomatis (*LAN UDP*), fallback `IP:Port` manual, keamanan **PIN 6 digit + enkripsi AES-256-GCM**, progres transfer `MB/%`, dan penggabungan audio anti-duplikat.
- **Panduan Interaktif `(?)` & UI/UX Lebih Ringkas:** Ikon bantuan **`(?)`** kontekstual di seluruh layar utama + *Quick Action Bar* berlabel jelas di Detail Rapat dan pintasan cepat di Beranda.
- **Keamanan Korporat & Mode Gelap:** Kunci PIN 6 digit + Biometrik (*auto-lock*), kebijakan **Auto-Delete Audio** (*setelah MOM Final* atau *setelah 7 hari*), dukungan Mode Gelap/Terang/Sistem berkontras tinggi, serta **Backup & Restore Terenkripsi (`.notula` — PBKDF2 + AES-256-GCM)**.

---

## Cara Build APK (via Docker `flutter-dev`)

```bash
docker exec -w /workspace/notula_ai flutter-dev flutter pub get
docker exec -w /workspace/notula_ai flutter-dev dart run build_runner build
docker exec -w /workspace/notula_ai flutter-dev flutter test
docker exec -w /workspace/notula_ai flutter-dev flutter build apk --release --split-per-abi --target-platform android-arm64
```
