# Rancangan dan Realisasi Model Data SQLite — RuangRencana

Dokumen ini mendokumentasikan skema basis data relasional SQLite (`sqflite`) **Versi 2** (`lib/core/database/database_schema.dart`), migrasi dari **Versi 1 → Versi 2** (`lib/core/database/migrations/migration_v1_to_v2.dart`), serta batasan (*constraints*) dan indeks performanya. DDL versi 1 yang dibekukan tersimpan utuh di `lib/core/database/database_schema_v1.dart` untuk pengujian migrasi.

---

## 1. Diagram Relasi Entitas Relasional (ERD — Skema V2)

```text
student_profiles (1)                    app_preferences (Key-Value bertipe via SettingsRepository)

grading_scales (1) ──< (1..N) grading_scale_ranges
       │ (1)
       │ (referensi skala penilaian, ON DELETE RESTRICT)
       ▼ (N)
academic_terms (1) ──< (0..N) academic_events (ON DELETE CASCADE; academic_term_id nullable)
       │
       └──< (0..N) courses (ON DELETE CASCADE)
                      │
                      ├──< (0..N) class_schedules (ON DELETE CASCADE)
                      ├──< (0..N) assessment_components (ON DELETE CASCADE)
                      │              └──< (0..1) assessment_scores (ON DELETE CASCADE)
                      └──< (0..N) assignments (course_id NULLABLE, ON DELETE SET NULL)
                                     ▲
task_categories (1) ──< (0..N) ──────┤ (category_id NULLABLE, ON DELETE SET NULL)
                                     ├──< (0..N) assignment_subtasks (ON DELETE CASCADE)
                                     ├──< (0..N) assignment_reminders (ON DELETE CASCADE)
                                     └──< (0..N) assignments [recurrence_parent_id NULLABLE, ON DELETE SET NULL]
```

---

## 2. Struktur Tabel SQLite (Skema Versi 2 — 14 Tabel)

### 2.1 `student_profiles`
Menyimpan identitas mahasiswa dan atribut profil lokal (tidak lagi menulis ke `academic_terms`).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier unik profil |
| `full_name` | `TEXT` | `NOT NULL` | Nama lengkap mahasiswa |
| `nickname` | `TEXT` | `NOT NULL DEFAULT ''` | *(V2)* Nama panggilan untuk sapaan Beranda |
| `student_number` | `TEXT` | `NULLABLE` | Nomor Induk Mahasiswa (NIM, opsional) |
| `email` | `TEXT` | `NOT NULL DEFAULT ''` | *(V2)* Email (dipindahkan dari `app_preferences`) |
| `avatar_color` | `INTEGER` | `NULLABLE` | *(V2)* Warna avatar inisial pilihan pengguna |
| `study_program` | `TEXT` | `NOT NULL` | Program studi |
| `institution_name` | `TEXT` | `NOT NULL` | Nama perguruan tinggi / institut |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu terakhir diubah (ISO-8601 UTC) |

### 2.2 `grading_scales`
Master skala konversi penilaian milik pengguna.

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier skala |
| `scale_name` | `TEXT` | `NOT NULL` | Nama skala |
| `is_default` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1))` | Penanda skala default |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.3 `grading_scale_ranges`
Rentang batas nilai angka menuju huruf dan bobot mutu (*grade point*).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier rentang |
| `grading_scale_id` | `INTEGER` | `NOT NULL REFERENCES grading_scales(id) ON DELETE CASCADE` | Tautan ke master skala |
| `minimum_score` | `REAL` | `NOT NULL CHECK (minimum_score >= 0.0 AND minimum_score <= 100.0)` | Batas bawah inklusif |
| `maximum_score` | `REAL` | `NOT NULL CHECK (maximum_score >= 0.0 AND maximum_score <= 100.0)` | Batas atas inklusif |
| `letter_grade` | `TEXT` | `NOT NULL` | Simbol huruf (`A`, `A-`, `AB`, dst.) |
| `grade_point` | `REAL` | `NOT NULL CHECK (grade_point >= 0.0)` | Bobot mutu |

*Konstrain Tambahan:* `CHECK (minimum_score <= maximum_score)`.

### 2.4 `academic_terms`
Periode semester akademik (sumber kebenaran tunggal untuk semester aktif & riwayat).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier semester |
| `academic_year` | `TEXT` | `NOT NULL` | Tahun ajaran (mis. `2025/2026`) |
| `semester_name` | `TEXT` | `NOT NULL` | Nama semester (mis. `Semester 4 (Genap)`) |
| `semester_number` | `INTEGER` | `NOT NULL CHECK (semester_number > 0)` | Urutan semester kronologis |
| `start_date` | `TEXT` | `NULLABLE` | Tanggal mulai (`YYYY-MM-DD`) |
| `end_date` | `TEXT` | `NULLABLE` | Tanggal selesai (`YYYY-MM-DD`) |
| `grading_scale_id` | `INTEGER` | `NOT NULL REFERENCES grading_scales(id) ON DELETE RESTRICT` | Skala nilai yang berlaku |
| `is_active` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (is_active IN (0, 1))` | Penanda semester aktif |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.5 `courses`
Mata kuliah yang diambil pada semester tertentu.

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier mata kuliah |
| `academic_term_id` | `INTEGER` | `NOT NULL REFERENCES academic_terms(id) ON DELETE CASCADE` | Semester tempat MK diambil |
| `course_code` | `TEXT` | `NOT NULL` | Kode mata kuliah |
| `course_name` | `TEXT` | `NOT NULL` | Nama mata kuliah |
| `credits` | `INTEGER` | `NOT NULL CHECK (credits > 0)` | Bobot SKS |
| `lecturer_name` | `TEXT` | `NOT NULL DEFAULT ''` | Nama dosen pengampu |
| `color_value` | `INTEGER` | `NULLABLE` | *(V2)* Warna identitas MK (`null` = hash kode MK) |
| `icon_key` | `TEXT` | `NULLABLE` | *(V2)* Kunci ikon akademik opsional |
| `archived_at` | `TEXT` | `NULLABLE` | Waktu arsip (ISO-8601 UTC) |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.6 `class_schedules`
Slot jadwal kelas perkuliahan mingguan.

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier slot |
| `course_id` | `INTEGER` | `NOT NULL REFERENCES courses(id) ON DELETE CASCADE` | Tautan mata kuliah |
| `weekday` | `INTEGER` | `NOT NULL CHECK (weekday BETWEEN 1 AND 7)` | `1` = Senin, ..., `7` = Minggu |
| `start_time` | `TEXT` | `NOT NULL` | Jam mulai `HH:mm` |
| `end_time` | `TEXT` | `NOT NULL` | Jam selesai `HH:mm` |
| `classroom` | `TEXT` | `NOT NULL DEFAULT ''` | Ruang kuliah / lab |
| `session_type` | `TEXT` | `NOT NULL DEFAULT 'lecture' CHECK (session_type IN ('lecture','lab','tutorial','other'))` | *(V2)* Jenis sesi (Kuliah/Praktikum/Responsi/Lainnya) |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.7 `task_categories` *(Baru di V2)*
Kategori pengelompokan tugas (termasuk 7 kategori sistem default: Tugas, Kuis, Praktikum, Proyek, Ujian, Organisasi, Pribadi).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier kategori |
| `name` | `TEXT` | `NOT NULL COLLATE NOCASE UNIQUE` | Nama unik (case-insensitive) |
| `color_value` | `INTEGER` | `NULLABLE` | Warna kategori dari palet kurasi |
| `icon_key` | `TEXT` | `NULLABLE` | Kunci ikon kategori |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Urutan tampilan |
| `is_system` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (is_system IN (0, 1))` | Penanda kategori bawaan sistem |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.8 `assignments` *(Di-rebuild di V2)*
Daftar tugas akademik maupun pribadi.

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier tugas |
| `course_id` | `INTEGER` | `NULL REFERENCES courses(id) ON DELETE SET NULL` | *(V2)* Nullable (tugas pribadi jika `NULL`) |
| `category_id` | `INTEGER` | `NULL REFERENCES task_categories(id) ON DELETE SET NULL` | *(V2)* Kategori tugas opsional |
| `title` | `TEXT` | `NOT NULL` | Judul tugas |
| `description` | `TEXT` | `NOT NULL DEFAULT ''` | Deskripsi / catatan |
| `due_at` | `TEXT` | `NULLABLE` | *(V2)* Waktu tenggat ISO-8601 UTC (boleh `NULL` untuk tanpa tenggat) |
| `priority` | `TEXT` | `NOT NULL CHECK (priority IN ('low', 'medium', 'high'))` | Tingkat prioritas |
| `status` | `TEXT` | `NOT NULL CHECK (status IN ('open', 'completed'))` | *(V2)* Status tersimpan (`overdue` dihitung dinamis) |
| `completed_at` | `TEXT` | `NULLABLE` | Waktu diselesaikan (ISO-8601 UTC) |
| `recurrence_rule` | `TEXT` | `NULLABLE` | *(V2)* JSON aturan pengulangan (hanya valid jika `due_at` terisi) |
| `recurrence_parent_id` | `INTEGER` | `NULL REFERENCES assignments(id) ON DELETE SET NULL` | *(V2)* Tautan ke tugas induk berulang |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.9 `assignment_subtasks` *(Baru di V2)*
Checklist subtugas di dalam satu tugas.

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier subtugas |
| `assignment_id` | `INTEGER` | `NOT NULL REFERENCES assignments(id) ON DELETE CASCADE` | Tugas induk |
| `title` | `TEXT` | `NOT NULL` | Judul subtugas |
| `is_done` | `INTEGER` | `NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1))` | Status selesai |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Urutan tampilan |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.10 `assignment_reminders` *(Baru di V2)*
Daftar offset pengingat per tugas (dalam menit sebelum `due_at`).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier pengingat |
| `assignment_id` | `INTEGER` | `NOT NULL REFERENCES assignments(id) ON DELETE CASCADE` | Tugas induk |
| `offset_minutes` | `INTEGER` | `NOT NULL CHECK (offset_minutes >= 0)` | Menit sebelum tenggat |

*Konstrain Tambahan:* `UNIQUE (assignment_id, offset_minutes)`.

### 2.11 `academic_events` *(Baru di V2)*
Agenda akademik (UTS, UAS, hari libur, registrasi KRS, lainnya).

| Kolom | Tipe Data | Batasan / Konstrain | Keterangan |
| --- | --- | --- | --- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | Identifier agenda |
| `academic_term_id` | `INTEGER` | `NULL REFERENCES academic_terms(id) ON DELETE CASCADE` | Semester terkait (opsional) |
| `title` | `TEXT` | `NOT NULL` | Judul agenda |
| `event_type` | `TEXT` | `NOT NULL CHECK (event_type IN ('exam_mid','exam_final','holiday','registration','other'))` | Jenis agenda |
| `start_date` | `TEXT` | `NOT NULL` | Tanggal mulai (`YYYY-MM-DD`) |
| `end_date` | `TEXT` | `NOT NULL` | Tanggal selesai (`YYYY-MM-DD`) |
| `notes` | `TEXT` | `NOT NULL DEFAULT ''` | Catatan opsional |
| `created_at` | `TEXT` | `NOT NULL` | Waktu dibuat (ISO-8601 UTC) |
| `updated_at` | `TEXT` | `NOT NULL` | Waktu diperbarui (ISO-8601 UTC) |

### 2.12 `assessment_components` & `assessment_scores`
Struktur komponen penilaian dan skor tetap kompatibel penuh dengan V1:
- `assessment_components`: `id`, `course_id` (`ON DELETE CASCADE`), `component_name`, `weight_percentage` (`0..100`), `is_required` (`0|1`), `sort_order`, `created_at`, `updated_at`.
- `assessment_scores`: `id`, `assessment_component_id` (`ON DELETE CASCADE`), `score` (`0..100`), `graded_at`, `notes`.

### 2.13 `app_preferences`
Pasangan kunci-nilai (`preference_key UNIQUE`, `preference_value`, `updated_at`) yang diakses melalui `SettingsRepository` bertipe (tidak lagi memakai kunci string mentah tersebar di fitur).

---

## 3. Indeks Performa Query (20 Indeks)

1. `idx_academic_terms_is_active` ON `academic_terms(is_active)`
2. `idx_academic_terms_grading_scale` ON `academic_terms(grading_scale_id)`
3. `idx_courses_academic_term` ON `courses(academic_term_id)`
4. `idx_courses_archived_at` ON `courses(archived_at)`
5. `idx_class_schedules_course` ON `class_schedules(course_id)`
6. `idx_class_schedules_weekday` ON `class_schedules(weekday)`
7. `idx_task_categories_sort_order` ON `task_categories(sort_order)`
8. `idx_assignments_course` ON `assignments(course_id)`
9. `idx_assignments_category` ON `assignments(category_id)`
10. `idx_assignments_due_at` ON `assignments(due_at)`
11. `idx_assignments_status` ON `assignments(status)`
12. `idx_assignments_recurrence_parent` ON `assignments(recurrence_parent_id)`
13. `idx_assignment_subtasks_assignment` ON `assignment_subtasks(assignment_id)`
14. `idx_assignment_reminders_assignment` ON `assignment_reminders(assignment_id)`
15. `idx_academic_events_term` ON `academic_events(academic_term_id)`
16. `idx_academic_events_dates` ON `academic_events(start_date, end_date)`
17. `idx_assessment_components_course` ON `assessment_components(course_id)`
18. `idx_assessment_scores_component` ON `assessment_scores(assessment_component_id)`
19. `idx_grading_scale_ranges_scale` ON `grading_scale_ranges(grading_scale_id)`
20. `idx_app_preferences_key` ON `app_preferences(preference_key)`

---

## 4. Catatan Migrasi V1 → V2 (`MigrationV1ToV2`)

1. **Transaksi tunggal `sqflite`**: `DatabaseMigrationManager.executeMigrations` menggunakan langsung `DatabaseExecutor` dari callback `onUpgrade` tanpa membuka transaksi bersarang agar tidak deadlock.
2. **Pemindahan `email`**: Nilai `email` dari `app_preferences` disalin ke `student_profiles.email`, lalu baris `preference_key = 'email'` dihapus.
3. **Table rebuild `assignments`**:
   - Membuat tabel sementara `assignments_v2` dengan skema v2 (`course_id` dan `due_at` nullable, `status IN ('open','completed')`).
   - Menyalin seluruh baris v1 dengan mempertahankan `id`, memetakan `upcoming`/`overdue` → `open`, serta menormalisasi stempel waktu ke ISO-8601 UTC.
   - Menghapus tabel `assignments` lama, me-rename `assignments_v2` → `assignments`, lalu membangun ulang kelima indeksnya sebelum membuat `assignment_subtasks` dan `assignment_reminders`.
4. **Konsekuensi `ON DELETE SET NULL` pada `assignments.course_id`**: Berbeda dari V1 (`ON DELETE CASCADE`), menghapus mata kuliah secara permanen pada V2 **tidak** menghapus tugas terkait; tugas tetap tersimpan sebagai tugas pribadi (`course_id = NULL`).
5. **Verifikasi integritas**: Migrasi menutup rangkaian langkah dengan `PRAGMA foreign_key_check;`. Jika ada pelanggaran, migrasi melempar `AppFailure(..., code: 'DB_FOREIGN_KEY_VIOLATION')` sehingga transaksi `onUpgrade` di-rollback utuh.

---

## 5. Prinsip Integritas Data & Non-Persistensi IPS/IPK

1. **Foreign Key Enforcement**: `PRAGMA foreign_keys = ON;` aktif pada setiap koneksi melalui `onConfigure`.
2. **Data Turunan Dihitung**: Status *terlambat*, IPS, dan IPK tidak disimpan secara statis, melainkan dihitung dinamis menggunakan `AcademicCalculator` dan fungsi murni model.
3. **Pemisahan Simulasi**: Nilai hipotetis di `GradeSimulatorViewModel` terisolasi penuh di memori dan tidak pernah menulis ke `assessment_scores`.
