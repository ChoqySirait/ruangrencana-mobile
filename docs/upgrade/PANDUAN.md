# Panduan Memakai Paket Upgrade RuangRencana v2 di Antigravity

## Isi paket

```text
AGENTS.md                         ← aturan proyek; dibaca otomatis oleh Antigravity
docs/upgrade/
├── PANDUAN.md                    ← berkas ini
├── AUDIT.md                      ← hasil audit + keputusan apa yang bisa/tidak bisa diatur user
└── prompts/
    ├── F00_orientasi.md
    ├── F01_fondasi_arsitektur_data.md
    ├── F02_design_system_tema_motion.md
    ├── F03_onboarding_first_run.md
    ├── F04_tugas_v2.md
    ├── F05_jadwal_matkul_kalender.md
    ├── F06_akademik_v2.md
    ├── F07_beranda_kustom.md
    ├── F08_notifikasi_lokal.md
    ├── F09_pengaturan_profil_backup.md
    ├── F10_polish_aksesibilitas_rilis.md
    └── F11_testing_qa.md
```

## Persiapan (sekali saja)

1. **Samakan branch dulu.** Branch `fix/task-improvements` tertinggal dari `main`. Gabungkan dulu (PR/merge ke `main`), lalu buat branch kerja baru dari `main` yang terbaru:
   ```bash
   git checkout main && git pull
   git checkout -b feat/v2-experience
   ```
2. Ekstrak isi paket ini ke **root repo** (sejajar `pubspec.yaml`), lalu commit:
   ```bash
   git add AGENTS.md docs/upgrade
   git commit -m "docs: tambah rencana dan aturan upgrade v2"
   ```
3. Buka folder repo di Antigravity. Pastikan `AGENTS.md` terdeteksi sebagai rule (menu *Customizations → Rules*).
4. Pilih model terkuat yang tersedia dan gunakan mode **Planning**, bukan *Fast*, supaya agen membuat Implementation Plan yang bisa kamu tinjau.

## Cara menjalankan tiap fase

Ketik di panel agen (cukup satu baris; agen akan membaca berkasnya sendiri):

```text
Kerjakan @docs/upgrade/prompts/F01_fondasi_arsitektur_data.md sesuai @AGENTS.md. Mulai dengan Implementation Plan.
```

Lalu:
1. **Tinjau Implementation Plan.** Komentari langsung jika ada yang melenceng. Setujui bila sudah sesuai.
2. Biarkan agen bekerja. Jika ia mulai mengerjakan hal di luar fase, ketik: *"Berhenti. Kembali ke ruang lingkup F0X saja; catat temuan itu untuk fase berikutnya."*
3. Baca **Walkthrough** di akhir fase.
4. **Jalankan app sendiri** (`flutter run`) dan coba langkah uji manual di walkthrough. Ini bukan "testing" formal, cukup 3–5 menit untuk memastikan arahnya benar.
5. Jika puas, biarkan commit lokalnya; jika tidak, minta revisi di sesi yang sama sebelum lanjut.
6. Mulai **percakapan baru** untuk fase berikutnya (konteks bersih = hasil lebih akurat).

## Urutan & ketergantungan

| Fase | Isi | Bergantung pada |
|---|---|---|
| F00 | Orientasi, verifikasi audit (tanpa ubah kode) | — |
| F01 | Skema DB v2, settings, event bus, lokal id_ID, perbaikan bug inti | F00 |
| F02 | Design system, mode gelap, warna aksen, font, motion, Pengaturan → Tampilan | F01 |
| F03 | Onboarding & data contoh opsional | F01, F02 |
| F04 | Tugas 2.0 (tugas pribadi, kategori, subtugas, pengingat, berulang, swipe) | F01, F02 |
| F05 | Jadwal timeline/mingguan, warna matkul, kalender + agenda akademik | F01, F02 |
| F06 | Akademik: nilai minimal, target IPK, grafik tren | F05 |
| F07 | Beranda cerdas & bisa diatur | F04, F05, F06 |
| F08 | Notifikasi lokal nyata | F04, F05 |
| F09 | Pusat Pengaturan, Profil, Backup/Restore | F02–F08 |
| F10 | Polish, aksesibilitas, performa, siap rilis | semua |
| F11 | Testing & quality gate (satu-satunya fase yang menjalankan test) | semua |

F04 dan F05 boleh ditukar urutannya. Fase lain sebaiknya berurutan.

## Soal testing

Sesuai permintaanmu, `flutter test` **hanya** dijalankan di F11. Di setiap fase lain agen hanya menjalankan `dart format` dan `flutter analyze lib` (beberapa detik) supaya error kompilasi tidak menumpuk. Fase yang menyentuh konfigurasi Android (F08, F09, F10) juga menjalankan `flutter build apk --debug`, karena kesalahan Gradle/manifest tidak terdeteksi oleh analyzer.

Konsekuensinya: test lama memang akan "merah" sementara sejak F01. Itu disengaja dan dibereskan di F11.

## Tips agar hasilnya maksimal

- **Satu fase = satu percakapan.** Jangan menggabungkan dua fase dalam satu sesi.
- F01 sengaja dibagi dua gelombang (A dan B). Tunggu checkpoint-nya.
- Jika agen bertanya hal yang sudah dijawab di `AUDIT.md` bagian I (apa yang bisa/tidak bisa diatur), arahkan ke bagian itu.
- Kalau ada keputusan yang ingin kamu ubah (mis. font, preset aksen, kategori default), ubah langsung di berkas prompt **sebelum** menjalankan fasenya, agar agen dan dokumen tetap sinkron.
- Simpan semua walkthrough. Isinya berguna untuk laporan atau presentasi proyek.
