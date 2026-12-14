# F01 — Fondasi Teknis: Skema Data V2, Settings, Event Bus, Lokalisasi & Perbaikan Inti

## Peran
Senior Flutter Engineer dengan keahlian SQLite & arsitektur aplikasi offline-first.

## Tujuan
Menyiapkan **fondasi** yang dibutuhkan semua fase berikutnya, tanpa mengubah tampilan secara berarti. Setelah fase ini: skema DB v2 siap, preferensi user punya repositori bertipe, antar-fitur tersinkron lewat event, lokal `id_ID` aktif, dan bug inti hilang.

Temuan yang diselesaikan: **D3, E4, E6, E7, E8, E9, K1, K2, K3, K4, K6, K7**, fondasi untuk **A5, C1–C5, D5, G**.

## Cara Eksekusi
Fase ini besar. Kerjakan dalam **dua gelombang** dengan checkpoint:
- **Gelombang A**: bagian 1–2 (skema v2, model, repository, pemecahan file). Berhenti, laporkan ringkasan, tunggu "lanjut".
- **Gelombang B**: bagian 3–7 (settings, event bus, bootstrap, lokalisasi, lint).

## Ruang Lingkup

### 1. Migrasi Skema V1 → V2 (`MigrationV1ToV2`)
Naikkan `DatabaseSchema.version` ke 2. `onCreate` untuk instal baru membuat skema v2 langsung; `onUpgrade` menjalankan migrasi. **Bekukan** DDL v1 yang sekarang ke `DatabaseSchemaV1` (konstanta, tidak diubah lagi) agar migrasi bisa diuji dari DB v1 asli di F11. Perubahan:

- `courses`: `color_value INTEGER` (nullable; null = pakai warna default berbasis hash kode matkul), `icon_key TEXT` (nullable).
- `student_profiles`: `nickname TEXT NOT NULL DEFAULT ''` (nama panggilan untuk sapaan; kosong = pakai kata pertama nama lengkap), `email TEXT NOT NULL DEFAULT ''`, `avatar_color INTEGER` (nullable). Pindahkan nilai `email` dari `app_preferences` lalu hapus key lama.
- `class_schedules`: `session_type TEXT NOT NULL DEFAULT 'lecture' CHECK (session_type IN ('lecture','lab','tutorial','other'))`.
- Tabel baru `task_categories`: `id`, `name` (unik, case-insensitive), `color_value`, `icon_key`, `sort_order`, `is_system` (0/1), `created_at`, `updated_at`. Seed kategori default (fiktif-netral, bukan data pribadi): Tugas, Kuis, Praktikum, Proyek, Ujian, Organisasi, Pribadi.
- **Rebuild** `assignments` (karena `course_id` harus nullable):
  - `course_id INTEGER NULL REFERENCES courses(id) ON DELETE SET NULL` — keputusan: jika mata kuliah dihapus paksa, tugas tidak ikut hilang tetapi menjadi tugas pribadi. Jelaskan konsekuensinya di walkthrough.
  - `category_id INTEGER NULL REFERENCES task_categories(id) ON DELETE SET NULL`.
  - `status TEXT NOT NULL CHECK (status IN ('open','completed'))` — petakan `upcoming`/`overdue` lama → `open`.
  - `due_at TEXT NULL` — tugas boleh **tanpa tenggat** (catatan pribadi/organisasi). Semua kode yang mengurutkan/menghitung status harus menangani null (tanpa tenggat = tidak pernah terlambat, diurutkan paling akhir).
  - `recurrence_rule TEXT NULL` (format JSON sederhana, dipakai F04; hanya valid jika `due_at` terisi), `recurrence_parent_id INTEGER NULL`.
  - Pertahankan semua kolom lain & data; buat ulang indeksnya.
- Tabel baru `assignment_subtasks`: `id`, `assignment_id` (FK CASCADE), `title`, `is_done`, `sort_order`, `created_at`, `updated_at`.
- Tabel baru `assignment_reminders`: `id`, `assignment_id` (FK CASCADE), `offset_minutes INTEGER NOT NULL CHECK (offset_minutes >= 0)`, unik `(assignment_id, offset_minutes)`.
- Tabel baru `academic_events`: `id`, `academic_term_id` (FK CASCADE, nullable), `title`, `event_type` (`exam_mid`,`exam_final`,`holiday`,`registration`,`other`), `start_date`, `end_date`, `notes`, `created_at`, `updated_at`.
- Tambah indeks yang dibutuhkan kolom/tabel baru.
- Setelah migrasi: `PRAGMA foreign_key_check` harus kosong; jika tidak, lempar `AppFailure` dengan kode jelas.
- Ingat: `onUpgrade` sqflite sudah transaksional. Sesuaikan `DatabaseMigrationManager` agar **tidak** membuka transaksi bersarang di dalam `onUpgrade` (gunakan executor yang diberikan).
- Perbarui `docs/DATA_MODEL.md` (ERD teks + catatan migrasi).

### 2. Model & Repository mengikuti skema v2
- `CourseItem`: `colorValue`, `iconKey`. `ScheduleItem`: `sessionType`, plus `courseColorValue` (hasil join) agar jadwal bisa berwarna.
- `AssignmentItem`: `courseId` nullable, `categoryId`, `subtasks`, `reminderOffsets`, `recurrenceRule`. Getter `isPersonal`.
- `StudentProfile`: `email` dari tabel profil. **Hapus** kemampuan profil menulis `academic_year`/`semester_name` ke `academic_terms` (D3). Semester aktif hanya dibaca dari Manajemen Semester.
- `addAssignment`/`updateAssignment`: hapus fallback ke "mata kuliah pertama"/`id 1` (E4). `courseId` null = tugas pribadi; `courseId` tidak valid = lempar `AppFailure('Mata kuliah tidak ditemukan', code: 'COURSE_NOT_FOUND')`.
- ID: model memakai `String`, tetapi buat helper tunggal `EntityId` (parse/format) dan hilangkan ID sementara `tgs-<millis>`; ID diambil dari hasil `insert` (E9).
- Perbaiki pola `copyWith` untuk field nullable di semua model (E8).
- Pecah *god file* (K4) **tanpa mengubah perilaku**:
  - `academic_repository.dart` → `term_repository.dart` (semester), `grading_scale_repository.dart` (skala), `academic_overview_service.dart` (agregasi overview). Pertahankan kontrak lama sementara sebagai *facade* bila itu memperkecil risiko, lalu catat rencana penghapusannya.
  - `course_repository.dart` → pisahkan bagian jadwal dan komponen penilaian bila masuk akal.
  - Untuk `course_detail_view.dart` cukup ekstrak dialog/sheet & tile ke file `widgets/` terpisah (redesign ada di F05).

### 3. `SettingsRepository` bertipe
- Lapisan di atas `app_preferences`. Satu kelas `AppSettings` immutable (dengan `copyWith` yang benar) + `SettingsRepository` (load/save/watch).
- Kunci & default (semua dipakai fase berikutnya; di F01 cukup tersedia):
  - Tampilan: `themeMode` (system), `accentKey` (`navy`), `useDynamicColor` (false), `textScale` (1.0; pilihan 0.9/1.0/1.15/1.3), `reduceMotion` (false), `startTab` (`beranda`).
  - Jadwal: `activeWeekdays` ([1..5]), `weekStartsOn` (1), `use24HourFormat` (true), `scheduleDefaultView` (`day`).
  - Tugas: `urgentThresholdHours` (48), `defaultTaskSort`, `defaultTaskGrouping` (`by_due_bucket`), `hideCompletedAfterDays` (null = jangan sembunyikan), `defaultReminderOffsets` ([1440, 60]).
  - Notifikasi: `notifyClass` (true), `classReminderMinutes` (15), `notifyDeadline` (true), `notifyWeeklySummary` (false), `weeklySummaryWeekday` (7), `weeklySummaryTime` ("19:00"), `quietHoursStart`/`End` (null), `exactAlarms` (false).
  - Akademik: `targetIpk` (null), `targetGraduationSks` (144).
  - Beranda: `dashboardLayout` (JSON berversi: daftar `{sectionId, visible}`), `quickActions` (daftar id).
  - Sistem: `onboardingCompleted` (false), `demoDataLoaded` (false), `lastBackupAt` (null).
- Migrasikan 3 preferensi notifikasi & `target_graduation_sks` lama ke kunci baru.
- Untuk user lama, `activeWeekdays` awal = Senin–Jumat **ditambah setiap hari yang sudah punya jadwal** (agar kelas Sabtu yang ada tidak tiba-tiba tersembunyi).
- Setiap kunci punya versi skema JSON bila nilainya kompleks; nilai rusak → kembali ke default + log.

### 4. Event bus & siklus hidup
- `AppEventBus` ringan (berbasis `Stream`/`StreamController.broadcast`) dengan event bertipe: `TasksChanged`, `CoursesChanged`, `SchedulesChanged`, `TermChanged`, `GradingScaleChanged`, `SettingsChanged`, `ProfileChanged`, `DayChanged`, `AppResumed`.
- Repository memancarkan event setelah mutasi berhasil. ViewModel berlangganan event yang relevan (dan membatalkan langganan di `dispose`).
- **Hapus** rantai callback manual di `app.dart` (K3).
- `AppLifecycleListener` memancarkan `AppResumed`; `DayTicker` memancarkan `DayChanged` saat tengah malam lokal & saat resume di hari berbeda (E3).
- Abstraksi `Clock` (`now()`) yang di-inject, menggantikan `DateTime.now()` di ViewModel/repository/model logic.

### 5. Bootstrap & error handling
- Satu jalur inisialisasi (`AppBootstrap`): buka DB → migrasi → load repository → load settings. Hapus duplikasi `main.dart` vs `_loadInitialData` (K2).
- **Seeding demo tidak lagi otomatis.** Pindahkan isi seeder ke `DemoDataSeeder.seed()` yang hanya dipanggil eksplisit (dipakai F03). Tetap seed hal non-pribadi yang wajib ada: satu skala nilai default dan kategori tugas default.
  - Instal yang **sudah** punya data (seed lama `initial_seed_completed = true`): set `onboardingCompleted = true` dan `demoDataLoaded = true` agar user lama tidak dipaksa onboarding dan nanti bisa memakai "Hapus data contoh".
- `AppFailure` → `UserMessage` lewat satu `ErrorMapper` (kode → kalimat Bahasa Indonesia yang ramah). Hapus semua `catch (_) {}` dan `e.toString()` ke UI (K1). Tambahkan `debugPrint` terstruktur untuk log.
- Bila bootstrap gagal (mis. migrasi), tampilkan layar error ramah dengan tombol "Coba lagi"; jangan crash ke layar merah.

### 6. Lokalisasi & format
- Tambah `flutter_localizations` + `intl`. Pasang `localizationsDelegates`, `supportedLocales: [Locale('id','ID')]`, `locale: Locale('id','ID')` (E7).
- `initializeDateFormatting('id_ID')` di bootstrap. Implementasi ulang `DateFormatter` di atas `intl` dengan API publik yang sama, ditambah dukungan 12/24 jam dari settings.
- Date picker tugas: rentang dinamis (mis. 5 tahun ke belakang sampai 5 tahun ke depan dari hari ini) **dan** jamin `initialDate` selalu berada di dalam rentang (E6). Terapkan pola yang sama di semua picker.

### 7. Lint
- Perketat `analysis_options.yaml` (K6) dengan aturan yang masuk akal, minimal: `prefer_const_constructors`, `prefer_const_declarations`, `prefer_final_locals`, `unawaited_futures`, `avoid_print`, `use_build_context_synchronously`, `always_declare_return_types`, `prefer_single_quotes`, `sort_child_properties_last`, `use_super_parameters`. Perbaiki seluruh pelanggaran di `lib/`.

## Di Luar Lingkup Fase Ini
Perubahan visual, tema gelap, animasi, onboarding UI, layar pengaturan, notifikasi, dan fitur baru apa pun yang terlihat user. Cukup fondasi + perbaikan bug di atas. UI yang ada harus tetap berfungsi seperti sebelumnya (dengan bug yang sudah diperbaiki).

## Definition of Done
- [ ] DB baru dibuat langsung di v2; DB v1 berisi data demo lama ter-upgrade ke v2 tanpa kehilangan data, dan `PRAGMA foreign_key_check` kosong. Jelaskan di walkthrough cara kamu memverifikasinya secara manual.
- [ ] Tidak ada lagi jalur kode yang memasukkan tugas ke mata kuliah yang salah.
- [ ] Profil tidak lagi menulis ke `academic_terms`.
- [ ] `AppSettings` + `SettingsRepository` tersedia dan ter-inject lewat Provider.
- [ ] `app.dart` bebas rantai callback refresh; sinkronisasi lewat `AppEventBus`.
- [ ] Picker tanggal/jam tampil berbahasa Indonesia, format 24 jam.
- [ ] 0 `catch (_) {}` kosong, 0 `e.toString()` yang tampil ke user.
- [ ] `academic_repository.dart` sudah dipecah; tidak ada file repository > ~600 baris.
- [ ] `dart format lib` bersih, `flutter analyze lib` 0 error 0 warning.
- [ ] **Tidak** menjalankan `flutter test`.
- [ ] Docs terdampak diperbarui; walkthrough + commit lokal (`refactor(core): …` / `feat(database): skema v2 …`).
