# Audit Teknis & UX — RuangRencana Mobile

**Basis audit**: branch `fix/task-improvements` (75 file Dart, ±20.000 baris termasuk test), skema DB versi 1.
**Tujuan**: menjadi dasar bersama bagi semua prompt fase di `docs/upgrade/prompts/`. Setiap temuan punya ID (`A1`, `B2`, …) yang dirujuk oleh prompt fase.

Tingkat: **Kritis** (merusak data/menyesatkan user) · **Tinggi** (terasa langsung oleh user) · **Sedang** · **Rendah**.

---

## 0. Yang Sudah Baik (pertahankan)

- Pemisahan lapisan MVVM + Repository yang konsisten; kalkulasi akademik murni di `AcademicCalculator`.
- Integritas data cukup serius: foreign key aktif, transaksi, 13 indeks, validasi skala nilai (anti-overlap, deteksi celah), proteksi hapus mata kuliah bernilai, arsip.
- Penyimpanan waktu UTC + konversi lokal.
- Sudah ada fondasi migrasi (`DatabaseMigrationManager`) dan test yang cukup luas.
- Fitur inti akademik (semester, mata kuliah, komponen penilaian, skala nilai, simulator target IPK/IPS) sudah lengkap secara fungsi.

Masalah utamanya ada di **lapisan pengalaman** (visual, gerak, personalisasi, kejujuran fitur) dan beberapa **cacat logika** yang terasa saat dipakai sungguhan.

---

## A. Visual & Design System

| ID | Tingkat | Temuan | Bukti |
|---|---|---|---|
| A1 | Tinggi | Warna di-*hardcode*: **247** referensi `AppColors.*` di **22** file di luar folder tema (ditambah literal `Colors.*`/`Color(0x…)` di fitur), sementara hanya **3** pemakaian `Theme.of`/`colorScheme`. Akibatnya mode gelap, warna aksen, dan tema apa pun mustahil tanpa refactor menyeluruh. | `grep -rn "AppColors\." lib \| grep -v lib/app/theme/` |
| A2 | Tinggi | Hanya ada tema terang (`AppTheme.light`); tidak ada `darkTheme`/`themeMode`. | `lib/app/theme/app_theme.dart`, `lib/app/app.dart` |
| A3 | Sedang | Tipografi memakai Roboto bawaan; dokumen menyebut Inter tetapi aset font tidak pernah ditambahkan. Hierarki visual datar: banyak kartu putih ber-border yang setara bobotnya. | `app_text_styles.dart:7-9` |
| A4 | Sedang | Tidak ada token elevasi/permukaan berlapis (`surfaceContainer*`), sehingga semua kartu terlihat sama dan layar terasa "spreadsheet". | `app_theme.dart` |
| A5 | Sedang | Mata kuliah tidak punya warna identitas walau roadmap Tahap 2 menyebut "warna identitas". Jadwal/tugas/kalender jadi sulit dipindai. | `database_schema.dart` (tabel `courses` tanpa kolom warna) |
| A6 | Sedang | Form panjang memakai `AlertDialog` (contoh: ubah profil = 7 `TextField` dalam dialog), tanpa validasi dan tanpa `textInputAction`. | `profile_view.dart:18-120` |
| A7 | Rendah | Target sentuh checkbox tugas dipaksa 24×24 dp (di bawah standar 48 dp). | `assignment_card.dart:52` |

## B. Motion & Interaksi ("terasa kaku")

| ID | Tingkat | Temuan |
|---|---|---|
| B1 | Tinggi | **Nyaris nol animasi** di seluruh aplikasi: tidak ada `Hero`, `AnimatedSwitcher`, transisi halaman kustom, animasi daftar, atau animasi angka. Satu-satunya kemunculan adalah `AlwaysStoppedAnimation` pada progress bar. |
| B2 | Tinggi | Centang tugas → `updateAssignment` → **reload seluruh tabel** → baru UI berubah. Tidak ada *optimistic update*, sehingga checkbox terasa lambat; tidak ada haptic, tidak ada "Urungkan". |
| B3 | Sedang | Tidak ada gestur yang diharapkan di aplikasi produktivitas: swipe untuk selesai/hapus tugas, swipe antar-hari di jadwal, swipe antar-bulan di kalender. |
| B4 | Sedang | Pindah tab tanpa transisi; pemilih hari jadwal berganti warna secara instan. |
| B5 | Rendah | Pencarian tugas tanpa *debounce*; daftar dihitung ulang dan diurutkan pada setiap build. |

## C. Personalisasi

| ID | Tingkat | Temuan |
|---|---|---|
| C1 | Tinggi | **Tidak ada halaman Pengaturan.** Satu-satunya preferensi adalah tiga toggle notifikasi (yang belum berfungsi, lihat D1). |
| C2 | Tinggi | Beranda tetap: urutan dan isi kartu tidak bisa diatur; aksi cepat tetap 3 tombol. |
| C3 | Sedang | Hari kuliah dikunci Senin–Sabtu (`activeDays = [1..6]`) padahal DB mengizinkan Minggu (weekday 7). Kampus dengan kelas Minggu/akhir pekan tidak terlayani. |
| C4 | Sedang | Kategori tugas tidak ada; prioritas tetap 3 tingkat; batas "mendesak" 48 jam di-*hardcode*. |
| C5 | Sedang | Format jam, awal minggu, tampilan jadwal (harian/mingguan) tidak bisa diatur. |

Bukti C3: `schedule_view_model.dart:17`. Bukti C4: `assignment_item.dart` (`isUrgentAt`, `<= 48`).

## D. Fitur yang Belum Jujur / Belum Berfungsi

| ID | Tingkat | Temuan | Bukti |
|---|---|---|---|
| D1 | **Kritis** | Toggle **Pengingat Kelas / Tenggat / Ringkasan Mingguan hanya menyimpan boolean**. Tidak ada plugin notifikasi sama sekali. User mengira akan diingatkan, padahal tidak. | `profile_view.dart` (bagian Preferensi Notifikasi), `pubspec.yaml` |
| D2 | Tinggi | Sheet "Skala Konversi Nilai" di Profil masih bertuliskan *"…akan dapat diubah penuh pada fase implementasi database lokal"*, padahal manajemen skala nilai sudah ada di rute lain. Profil tidak menautkan ke fitur sebenarnya. | `profile_view.dart:149` |
| D3 | **Kritis** | Ubah Profil menulis teks bebas "Tahun Akademik" & "Semester Aktif" langsung ke baris `academic_terms` yang aktif → menimpa data dari Manajemen Semester. Ada dua sumber kebenaran yang saling bertabrakan. | `profile_repository.dart:135-147` |
| D4 | Tinggi | Instal baru **selalu** diisi data demo ("Mahasiswa Demo", mata kuliah fiktif). Tidak ada onboarding, tidak ada cara memulai bersih, tidak ada "hapus data contoh". | `main.dart:20`, `app.dart:156` |
| D5 | Sedang | Tidak ada backup/restore. Ganti HP atau hapus data aplikasi = semua riwayat akademik hilang. | — |
| D6 | Sedang | `target_graduation_sks` sudah disimpan tetapi tidak bisa diubah user dari UI mana pun. | `academic_repository.dart:283` |

## E. Logika & Bug

| ID | Tingkat | Temuan | Bukti |
|---|---|---|---|
| E1 | Tinggi | Beranda: jika hari ini Minggu **atau tidak ada kelas hari ini**, yang ditampilkan adalah jadwal **Senin** dengan judul "Kelas Senin". Contoh: Rabu kosong → user melihat kelas Senin. Menyesatkan. Yang benar adalah konsep "kelas berikutnya". | `dashboard_repository.dart:34-40` |
| E2 | Sedang | "Tugas Mendatang" di Beranda = 3 tugas belum selesai pertama, termasuk yang **sudah terlambat**, tanpa pemisahan. | `dashboard_repository.dart:63` |
| E3 | Sedang | Sapaan, status "Terlambat", dan "x jam lagi" dihitung saat build saja; tidak diperbarui saat app kembali dari background atau saat berganti hari (tidak ada `AppLifecycleListener`/ticker). | `dashboard_view_model.dart` |
| E4 | **Kritis** | `addAssignment`: jika `courseId` tidak bisa di-resolve, tugas **diam-diam** dimasukkan ke mata kuliah pertama, atau `id = 1` bila tabel kosong (akan gagal FK). Risiko korupsi data. | `task_repository.dart:118-132` |
| E5 | Tinggi | Tugas wajib terikat mata kuliah (`course_id NOT NULL`): tugas organisasi/pribadi/kepanitiaan tidak bisa dicatat. | `database_schema.dart` (tabel `assignments`) |
| E6 | Sedang | Date picker tugas dikunci 2024–2030. Mengedit tugas lama dengan tanggal < 2024 memicu *assertion* `initialDate` (crash di debug). | `task_form_view.dart:73-74` |
| E7 | Sedang | Date/time picker tampil **berbahasa Inggris & format AM/PM**: `MaterialApp.router` tidak memasang `localizationsDelegates`/`supportedLocales`/`locale`. | `app.dart` |
| E8 | Rendah | Pola `copyWith` tidak bisa meng-*set* `null` (contoh `completedAt: null` diabaikan). Kebetulan aman karena repo menulis `NULL` sendiri, tetapi rapuh. | `assignment_item.dart` `copyWith` |
| E9 | Rendah | ID tugas sementara `tgs-<millis>` dan banyak `int.tryParse(...) ?? id` → tipe ID campur aduk antara model (String) dan DB (INTEGER). | `tasks_view_model.dart`, `task_repository.dart` |

## K. Arsitektur & Kode

| ID | Tingkat | Temuan | Bukti |
|---|---|---|---|
| K1 | Tinggi | Error ditelan diam-diam (`catch (_) {}` ×3) dan error mentah `e.toString()` (×12) dikirim ke UI. | `app.dart:171`, `course_detail_view_model.dart:120`, `grading_scale_form_view_model.dart:105` |
| K2 | Sedang | Inisialisasi ganda: `main.dart` dan `RuangRencanaApp._loadInitialData` sama-sama melakukan seed + load. | `main.dart`, `app.dart:150-175` |
| K3 | Sedang | Sinkronisasi antar-fitur memakai *callback* manual di `app.dart` (`onDataChanged`, `onCoursesChanged`, …) yang memanggil `load()` berantai. Sulit dirawat dan rawan lupa refresh. | `app.dart:100-145` |
| K4 | Sedang | *God file*: `academic_repository.dart` (1.602 baris: semester + skala nilai + overview), `course_repository.dart` (1.111), `course_detail_view.dart` (1.468). | — |
| K5 | Sedang | Repository memuat ulang seluruh tabel setelah setiap mutasi (lihat B2). Aman untuk data kecil, tetapi buruk untuk responsivitas UI. | `task_repository.dart` |
| K6 | Rendah | `analysis_options.yaml` hanya `flutter_lints` default tanpa aturan tambahan. | — |
| K7 | Rendah | Format tanggal Indonesia ditulis manual; lebih aman memakai `intl` dengan lokal `id_ID`. | `core/utils/date_formatter.dart` |

## G. Model Data (kebutuhan skema V2)

- `courses`: tambah `color_value` (dan opsional `icon_key`).
- `assignments`: `course_id` menjadi **nullable** (tugas pribadi), tambah `category_id`, `recurrence_rule`, `completed_at` jadi sumber status (kolom `status` cukup `open|completed`).
- Tabel baru: `task_categories`, `assignment_subtasks`, `assignment_reminders`, `academic_events` (UTS/UAS/libur/tenggat KRS).
- `student_profiles`: tambah `email` (pindah dari `app_preferences`).
- `class_schedules`: tambah `session_type` (Kuliah/Praktikum/Responsi/Lainnya).
- `app_preferences` tetap key-value, tetapi diakses lewat `SettingsRepository` bertipe (bukan string mentah tersebar).

## H. Kesiapan Rilis

- Ikon peluncur & splash masih bawaan Flutter.
- Build release ditandatangani dengan kunci **debug** (`android/app/build.gradle.kts`).
- `applicationId` `com.ruangrencana.ruangrencana`: tetapkan ID final sebelum publikasi pertama karena tidak bisa diganti setelah terbit.
- Belum ada dukungan *predictive back* & penanganan *edge-to-edge* (wajib saat target SDK 35+).
- Aksesibilitas: `Semantics` minim, belum diuji dengan TalkBack.

---

## I. Keputusan: Apa yang Bisa dan TIDAK Bisa Diatur User

Prinsip: user mengatur **apa yang ia lihat dan bagaimana aplikasi membantu**, bukan aturan yang menjaga kebenaran data atau keterbacaan.

**Bisa diatur**
- Tampilan: tema (Terang/Gelap/Ikuti sistem), warna aksen (palet kurasi + Material You di Android 12+), ukuran teks aplikasi, "Kurangi animasi".
- Beranda: tampil/sembunyi & urutan bagian, pilihan 4 aksi cepat.
- Jadwal: hari kuliah aktif (termasuk Sabtu/Minggu), awal minggu, format 24/12 jam, tampilan default Hari/Minggu.
- Mata kuliah: warna (dari palet kurasi) dan ikon.
- Tugas: kategori (tambah/ubah/hapus/urutkan), urutan & pengelompokan default, batas "mendesak" (24/48/72 jam), sembunyikan tugas selesai setelah N hari.
- Notifikasi: tiap jenis on/off, menit sebelum kelas, offset pengingat tugas default, jam tenang, hari & jam ringkasan mingguan, mode "tepat waktu".
- Akademik: skala nilai (sudah ada), target IPK, target SKS lulus.
- Halaman pembuka saat app dibuka.

**Sengaja TIDAK bisa diatur** (beserta alasannya)
- **Rumus IPS/IPK** (rata-rata berbobot SKS): matematis baku; yang beragam antar-kampus adalah skala nilai, dan itu sudah bisa diatur.
- **Warna status semantik** (terlambat = merah, mendesak = kuning, selesai = hijau): membawa makna, harus konsisten dan lolos uji kontras.
- **Warna bebas (hex/color wheel)** untuk aksen dan mata kuliah: diganti palet kurasi agar kontras selalu aman di mode terang dan gelap.
- **Jenis font dan kepadatan layout**: konsistensi identitas dan keterbacaan; yang bisa diatur hanya ukuran teks.
- **Struktur navigasi bawah (5 tab)**: memori otot dan kesederhanaan routing; yang bisa diatur hanya halaman pembuka.
- **Definisi status tugas** (kapan disebut terlambat): logika data, bukan preferensi.
- **Kecepatan animasi**: cukup satu sakelar "Kurangi animasi" yang juga mengikuti pengaturan aksesibilitas sistem.
