# Audit Teknis & UX — RuangRencana Mobile

**Basis audit**: branch `fix/task-improvements` (75 file Dart, 20.041 baris termasuk test), skema DB versi 1.
**Verifikasi F00**: diverifikasi pada 2026-12-15 terhadap tree `fix/task-improvements` (`b5c77f0`). **Catatan Git**: branch kerja aktif `feat/v2-experience` (`fecfd35`) saat ini bercabang dari `main` (`c707aca`, Tahap 0 *in-memory*) dan tertinggal 14 commit dari `fix/task-improvements` — wajib disamakan sebelum F01.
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

| ID | Tingkat | Temuan | Bukti | Status F00 |
|---|---|---|---|---|
| A1 | Tinggi | Warna di-*hardcode*: **247** referensi `AppColors.*` di **22** file di luar folder tema (ditambah literal `Colors.*`/`Color(0x…)` di fitur), sementara hanya **3** pemakaian `Theme.of`/`colorScheme`. Akibatnya mode gelap, warna aksen, dan tema apa pun mustahil tanpa refactor menyeluruh. | `grep -rn "AppColors\." lib \| grep -v lib/app/theme/` | **Tidak akurat (detail angka)** — `AppColors.*` luar tema tepat 247 di 22 file; `Colors.*` luar tema = 8 (`white`/`transparent`), `Color(0x…)` = 0; `Theme.of`/`colorScheme` di luar `lib/app/theme/` hanya **1** (`academic_view.dart:423`; 2 lainnya di `app_theme.dart`). |
| A2 | Tinggi | Hanya ada tema terang (`AppTheme.light`); tidak ada `darkTheme`/`themeMode`. | `lib/app/theme/app_theme.dart`, `lib/app/app.dart` | **Terkonfirmasi** |
| A3 | Sedang | Tipografi memakai Roboto bawaan; dokumen menyebut Inter tetapi aset font tidak pernah ditambahkan. Hierarki visual datar: banyak kartu putih ber-border yang setara bobotnya. | `app_text_styles.dart:7-9` | **Terkonfirmasi** |
| A4 | Sedang | Tidak ada token elevasi/permukaan berlapis (`surfaceContainer*`), sehingga semua kartu terlihat sama dan layar terasa "spreadsheet". | `app_theme.dart` | **Terkonfirmasi** |
| A5 | Sedang | Mata kuliah tidak punya warna identitas walau roadmap Tahap 2 menyebut "warna identitas". Jadwal/tugas/kalender jadi sulit dipindai. | `database_schema.dart` (tabel `courses` tanpa kolom warna) | **Terkonfirmasi** |
| A6 | Sedang | Form panjang memakai `AlertDialog` (contoh: ubah profil = 7 `TextField` dalam dialog), tanpa validasi dan tanpa `textInputAction`. | `profile_view.dart:18-120` | **Terkonfirmasi (meluas)** — ada guard `name.trim().isEmpty` tanpa pesan error di baris 89; 3 form `AlertDialog` multi-field lain juga ada di `course_detail_view.dart:601,925,1135` (lihat `K8`). |
| A7 | Rendah | Target sentuh checkbox tugas dipaksa 24×24 dp (di bawah standar 48 dp). | `assignment_card.dart:52` | **Terkonfirmasi** (`assignment_card.dart:51-54`) |

## B. Motion & Interaksi ("terasa kaku")

| ID | Tingkat | Temuan | Status F00 |
|---|---|---|---|
| B1 | Tinggi | **Nyaris nol animasi** di seluruh aplikasi: tidak ada `Hero`, `AnimatedSwitcher`, transisi halaman kustom, animasi daftar, atau animasi angka. Satu-satunya kemunculan adalah `AlwaysStoppedAnimation` pada progress bar. | **Terkonfirmasi** (`course_detail_view.dart:446` adalah satu-satunya) |
| B2 | Tinggi | Centang tugas → `updateAssignment` → **reload seluruh tabel** → baru UI berubah. Tidak ada *optimistic update*, sehingga checkbox terasa lambat; tidak ada haptic, tidak ada "Urungkan". | **Terkonfirmasi** (`task_repository.dart:199,212`, 0 `HapticFeedback`) |
| B3 | Sedang | Tidak ada gestur yang diharapkan di aplikasi produktivitas: swipe untuk selesai/hapus tugas, swipe antar-hari di jadwal, swipe antar-bulan di kalender. | **Terkonfirmasi** (0 `Dismissible`, 0 `PageView`) |
| B4 | Sedang | Pindah tab tanpa transisi; pemilih hari jadwal berganti warna secara instan. | **Terkonfirmasi** (`app_router.dart:64`, `schedule_view.dart`) |
| B5 | Rendah | Pencarian tugas tanpa *debounce*; daftar dihitung ulang dan diurutkan pada setiap build. | **Terkonfirmasi** (`tasks_view.dart:133`, `tasks_view_model.dart:30`) |

## C. Personalisasi

| ID | Tingkat | Temuan | Status F00 |
|---|---|---|---|
| C1 | Tinggi | **Tidak ada halaman Pengaturan.** Satu-satunya preferensi adalah tiga toggle notifikasi (yang belum berfungsi, lihat D1). | **Terkonfirmasi** |
| C2 | Tinggi | Beranda tetap: urutan dan isi kartu tidak bisa diatur; aksi cepat tetap 3 tombol. | **Terkonfirmasi** (`dashboard_view.dart`) |
| C3 | Sedang | Hari kuliah dikunci Senin–Sabtu (`activeDays = [1..6]`) padahal DB mengizinkan Minggu (weekday 7). Kampus dengan kelas Minggu/akhir pekan tidak terlayani. | **Terkonfirmasi** (`schedule_view_model.dart:17,41-44`) |
| C4 | Sedang | Kategori tugas tidak ada; prioritas tetap 3 tingkat; batas "mendesak" 48 jam di-*hardcode*. | **Terkonfirmasi** (`assignment_item.dart:99-108`) |
| C5 | Sedang | Format jam, awal minggu, tampilan jadwal (harian/mingguan) tidak bisa diatur. | **Terkonfirmasi** |

Bukti C3: `schedule_view_model.dart:17`. Bukti C4: `assignment_item.dart` (`isUrgentAt`, `<= 48`).

## D. Fitur yang Belum Jujur / Belum Berfungsi

| ID | Tingkat | Temuan | Bukti | Status F00 |
|---|---|---|---|---|
| D1 | **Kritis** | Toggle **Pengingat Kelas / Tenggat / Ringkasan Mingguan hanya menyimpan boolean**. Tidak ada plugin notifikasi sama sekali. User mengira akan diingatkan, padahal tidak. | `profile_view.dart` (bagian Preferensi Notifikasi), `pubspec.yaml` | **Terkonfirmasi** |
| D2 | Tinggi | Sheet "Skala Konversi Nilai" di Profil masih bertuliskan *"…akan dapat diubah penuh pada fase implementasi database lokal"*, padahal manajemen skala nilai sudah ada di rute lain. Profil tidak menautkan ke fitur sebenarnya. | `profile_view.dart:149` | **Terkonfirmasi** |
| D3 | **Kritis** | Ubah Profil menulis teks bebas "Tahun Akademik" & "Semester Aktif" langsung ke baris `academic_terms` yang aktif → menimpa data dari Manajemen Semester. Ada dua sumber kebenaran yang saling bertabrakan. | `profile_repository.dart:135-147` | **Terkonfirmasi** (`profile_repository.dart:131-148`) |
| D4 | Tinggi | Instal baru **selalu** diisi data demo ("Mahasiswa Demo", mata kuliah fiktif). Tidak ada onboarding, tidak ada cara memulai bersih, tidak ada "hapus data contoh". | `main.dart:20`, `app.dart:156` | **Terkonfirmasi** |
| D5 | Sedang | Tidak ada backup/restore. Ganti HP atau hapus data aplikasi = semua riwayat akademik hilang. | — | **Terkonfirmasi** |
| D6 | Sedang | `target_graduation_sks` sudah disimpan tetapi tidak bisa diubah user dari UI mana pun. | `academic_repository.dart:283` | **Terkonfirmasi** (`database_seeder.dart:87`, `academic_repository.dart:283-285`) |

## E. Logika & Bug

| ID | Tingkat | Temuan | Bukti | Status F00 |
|---|---|---|---|---|
| E1 | Tinggi | Beranda: jika hari ini Minggu **atau tidak ada kelas hari ini**, yang ditampilkan adalah jadwal **Senin** dengan judul "Kelas Senin". Contoh: Rabu kosong → user melihat kelas Senin. Menyesatkan. Yang benar adalah konsep "kelas berikutnya". | `dashboard_repository.dart:34-40` | **Terkonfirmasi** |
| E2 | Sedang | "Tugas Mendatang" di Beranda = 3 tugas belum selesai pertama, termasuk yang **sudah terlambat**, tanpa pemisahan. | `dashboard_repository.dart:63` | **Terkonfirmasi** (`dashboard_repository.dart:42-45,63`) |
| E3 | Sedang | Sapaan, status "Terlambat", dan "x jam lagi" dihitung saat build saja; tidak diperbarui saat app kembali dari background atau saat berganti hari (tidak ada `AppLifecycleListener`/ticker). | `dashboard_view_model.dart` | **Terkonfirmasi** (0 `AppLifecycleListener`, 0 `Clock`) |
| E4 | **Kritis** | `addAssignment`: jika `courseId` tidak bisa di-resolve, tugas **diam-diam** dimasukkan ke mata kuliah pertama, atau `id = 1` bila tabel kosong (akan gagal FK). Risiko korupsi data. | `task_repository.dart:118-132` | **Terkonfirmasi** (+ `updateAssignment` baris 187-190 diam-diam mengabaikan `courseId` tak valid) |
| E5 | Tinggi | Tugas wajib terikat mata kuliah (`course_id NOT NULL`): tugas organisasi/pribadi/kepanitiaan tidak bisa dicatat. | `database_schema.dart` (tabel `assignments`) | **Terkonfirmasi** (`database_schema.dart:107`) |
| E6 | Sedang | Date picker tugas dikunci 2024–2030. Mengedit tugas lama dengan tanggal < 2024 memicu *assertion* `initialDate` (crash di debug). | `task_form_view.dart:73-74` | **Terkonfirmasi** (`semester_form_view.dart:90-91` juga statis 2010–2040 tanpa clamping) |
| E7 | Sedang | Date/time picker tampil **berbahasa Inggris & format AM/PM**: `MaterialApp.router` tidak memasang `localizationsDelegates`/`supportedLocales`/`locale`. | `app.dart` | **Terkonfirmasi** (`app.dart:219-224`, tanpa `intl`/`flutter_localizations`) |
| E8 | Rendah | Pola `copyWith` tidak bisa meng-*set* `null` (contoh `completedAt: null` diabaikan). Kebetulan aman karena repo menulis `NULL` sendiri, tetapi rapuh. | `assignment_item.dart` `copyWith` | **Terkonfirmasi** (sudah menjadi bug nyata di `InMemoryTaskRepository.reopenAssignment` baris 316; juga terjadi pada model nullable lain) |
| E9 | Rendah | ID tugas sementara `tgs-<millis>` dan banyak `int.tryParse(...) ?? id` → tipe ID campur aduk antara model (String) dan DB (INTEGER). | `tasks_view_model.dart`, `task_repository.dart` | **Terkonfirmasi** (`tasks_view_model.dart:234`, `task_repository.dart:118,164,187,239`) |
| E10 | **Tinggi** | *(Temuan F00)* `app.dart` memanggil `_scheduleViewModel.selectDay(_scheduleViewModel.selectedDayOfWeek)` untuk merefresh jadwal, tetapi `selectDay` melakukan early-return jika hari sama (`if (_selectedDayOfWeek == dayOfWeek) return;`). Akibatnya `ScheduleView` **tidak pernah di-refresh** saat semester/matkul berubah atau initial load selesai. | `app.dart:126,142,164`, `schedule_view_model.dart:30-34` | **Baru (F00)** — target perbaikan F01 (`AppEventBus`) |
| E11 | **Tinggi** | *(Temuan F00)* Celah sinkronisasi lintas-fitur: (1) ganti semester aktif di `app.dart:119-129` tidak me-reload `ProfileRepository`/`ProfileViewModel` (label semester di Beranda/Profil basi) maupun `TasksViewModel`; (2) `CourseFormView` tidak memberi tahu `CoursesViewModel`/`AcademicViewModel`/`DashboardViewModel` setelah simpan; (3) `GradingScaleListView` & `GradingScaleFormView` tidak mengoper `onScalesChanged`/`onSaved` yang sudah ada di konstruktor ViewModel-nya. | `app.dart:119-129`, `course_form_view.dart:76-100`, `grading_scale_list_view.dart:19-23`, `grading_scale_form_view.dart:21-25` | **Baru (F00)** — target perbaikan F01 (`AppEventBus`) |
| E12 | **Tinggi** | *(Temuan F00)* (1) `TaskFormView._submit` memanggil `orElse: () => _courses.first` yang melempar `StateError` jika daftar mata kuliah kosong (pasti terjadi pada instal bersih di F03); (2) `DatabaseSeeder` menyimpan `due_at` tugas memakai `DateTime` lokal tanpa `.toUtc()`, melanggar aturan ISO-8601 UTC. | `task_form_view.dart:123-126`, `database_seeder.dart:560-561,633` | **Baru (F00)** — target perbaikan F01 & F03 |
| E13 | Sedang | *(Temuan F00)* `DatabaseMigrationManager.executeMigrations` memanggil `db.transaction(...)` di dalam callback `onUpgrade` sqflite yang sudah transaksional — berisiko deadlock saat `MigrationV1ToV2` dijalankan. | `database_migrations.dart:48-50`, `app_database.dart:69-75` | **Baru (F00)** — wajib diperbaiki di F01 |
| E14 | Sedang | *(Temuan F00)* `ProfileView._showEditProfileDialog` memanggil `vm.updateProfile(...)` (async) tanpa `await` sebelum `Navigator.pop(true)` dan langsung menampilkan snackbar sukses meski penyimpanan bisa gagal. | `profile_view.dart:88-121` | **Baru (F00)** — target perbaikan F01/F09 |

## K. Arsitektur & Kode

| ID | Tingkat | Temuan | Bukti | Status F00 |
|---|---|---|---|---|
| K1 | Tinggi | Error ditelan diam-diam (`catch (_) {}` ×3) dan error mentah `e.toString()` (×12) dikirim ke UI. | `app.dart:171`, `course_detail_view_model.dart:120`, `grading_scale_form_view_model.dart:105` | **Tidak akurat (jumlah lebih besar)** — `catch (_) {}` tepat ×3, tetapi kebocoran error mentah ke UI total **20×** di ViewModel (`e.toString()` ×7 di `tasks_view_model.dart` + interpolasi `'$e'` ×13 di `grading_scale_*`, `semester_view_model`, `course_*_view_model`) + ×2 di `app_database.dart:84,98`. |
| K2 | Sedang | Inisialisasi ganda: `main.dart` dan `RuangRencanaApp._loadInitialData` sama-sama melakukan seed + load. | `main.dart`, `app.dart:150-175` | **Terkonfirmasi** (`app.dart:148` akan selalu terpicu ulang saat daftar matkul kosong di instal bersih F03) |
| K3 | Sedang | Sinkronisasi antar-fitur memakai *callback* manual di `app.dart` (`onDataChanged`, `onCoursesChanged`, …) yang memanggil `load()` berantai. Sulit dirawat dan rawan lupa refresh. | `app.dart:100-145` | **Terkonfirmasi** (bukti nyata celah refresh ada di `E10`, `E11`) |
| K4 | Sedang | *God file*: `academic_repository.dart` (1.602 baris: semester + skala nilai + overview), `course_repository.dart` (1.111), `course_detail_view.dart` (1.468). | — | **Terkonfirmasi (meluas)** — ukuran persis; lihat juga `K8` untuk 7 view > 400 baris & `database_seeder.dart` (652 baris). |
| K5 | Sedang | Repository memuat ulang seluruh tabel setelah setiap mutasi (lihat B2). Aman untuk data kecil, tetapi buruk untuk responsivitas UI. | `task_repository.dart` | **Terkonfirmasi** (`task_repository.dart:157,199,247`; pola sama di course & schedule repo) |
| K6 | Rendah | `analysis_options.yaml` hanya `flutter_lints` default tanpa aturan tambahan. | — | **Terkonfirmasi** |
| K7 | Rendah | Format tanggal Indonesia ditulis manual; lebih aman memakai `intl` dengan lokal `id_ID`. | `core/utils/date_formatter.dart` | **Terkonfirmasi** |
| K8 | Sedang | *(Temuan F00)* Selain 3 *god file* di `K4`, ada 7 view lain yang melampaui ambang ~400 baris (`grading_scale_form_view.dart` 610, `calendar_view.dart` 523, `academic_view.dart` 515, `grading_scale_list_view.dart` 453, `grade_simulator_view.dart` 447, `task_form_view.dart` 412, `profile_view.dart` 403), `database_seeder.dart` (652 baris), dan 3 dialog form multi-field di `course_detail_view.dart:601,925,1135`. | Hasil hitung baris `fix/task-improvements` | **Baru (F00)** — dipecah bertahap di F01, F05, F06, F09 |
| K9 | **Kritis (Prasyarat)** | *(Temuan F00)* Branch kerja aktif `feat/v2-experience` (`fecfd35`) bercabang dari `main` (`c707aca`, Tahap 0 *in-memory*, 36 file `lib/`) dan **tertinggal 14 commit** dari `fix/task-improvements` (`b5c77f0`, v1 SQLite, 64 file `lib/`). Terdapat pula file untracked `test/core/database/repository_persistence_test.dart` dan satu `git stash` (`285db6f`). | `git rev-list --left-right --count fix/task-improvements...feat/v2-experience` (`14 3`) | **Baru (F00)** — wajib disinkronkan user sebelum F01 |

## G. Model Data (kebutuhan skema V2) — *Terkonfirmasi (F00)*

- `courses`: tambah `color_value` (dan opsional `icon_key`).
- `assignments`: `course_id` menjadi **nullable** (tugas pribadi), tambah `category_id`, `recurrence_rule`, `completed_at` jadi sumber status (kolom `status` cukup `open|completed`).
- Tabel baru: `task_categories`, `assignment_subtasks`, `assignment_reminders`, `academic_events` (UTS/UAS/libur/tenggat KRS).
- `student_profiles`: tambah `email` (pindah dari `app_preferences`).
- `class_schedules`: tambah `session_type` (Kuliah/Praktikum/Responsi/Lainnya).
- `app_preferences` tetap key-value, tetapi diakses lewat `SettingsRepository` bertipe (bukan string mentah tersebar).

## H. Kesiapan Rilis — *Terkonfirmasi (F00)*

- Ikon peluncur & splash masih bawaan Flutter.
- Build release ditandatangani dengan kunci **debug** (`android/app/build.gradle.kts:39`), tanpa `isMinifyEnabled`/`isShrinkResources`.
- `applicationId` `com.ruangrencana.ruangrencana`: tetapkan ID final sebelum publikasi pertama karena tidak bisa diganti setelah terbit.
- Belum ada dukungan *predictive back* (`enableOnBackInvokedCallback` absen di `AndroidManifest.xml`) & penanganan *edge-to-edge* (wajib saat target SDK 35+).
- Aksesibilitas: `Semantics` = **0** pemakaian di seluruh `lib/`, belum diuji dengan TalkBack.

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
