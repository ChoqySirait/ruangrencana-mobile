# RuangRencana Mobile

> **"Rencanakan kuliah. Pahami progres."**

**RuangRencana** adalah aplikasi mobile *Android-first* berbasis Flutter untuk membantu mahasiswa Indonesia merencanakan dan memantau aktivitas akademik secara terintegrasi — mulai dari semester, mata kuliah, jadwal kuliah, tugas, komponen penilaian, nilai sementara dan akhir, hingga IPS, IPK, serta simulasi nilai.

---

## Status Proyek

Saat ini proyek telah menyelesaikan **Fase 1 (F01) — Fondasi Teknis V2** di atas implementasi basis data SQLite v1:

- Fondasi proyek Flutter (Android-first) dengan arsitektur **MVVM** dan struktur *feature-first*.
- Sistem desain **Material Design 3** (Mode Terang; perluasan tema gelap & aksen dijadwalkan di F02).
- Navigasi lima halaman utama persisten menggunakan **GoRouter** (`StatefulShellRoute`) beserta rute sekunder (Kalender, Mata Kuliah, Detail Mata Kuliah, Tambah/Detail/Ubah Tugas, Semester, Skala Nilai, Simulasi Nilai).
- Lapisan basis data relasional **SQLite Skema V2** (`sqflite`) dengan **14 tabel** ternormalisasi, **20 indeks** query, penegakan *foreign key*, transaksi atomik, DDL V1 beku (`DatabaseSchemaV1`), serta migrasi `MigrationV1ToV2` (termasuk *table rebuild* `assignments` dengan `course_id` dan `due_at` nullable serta verifikasi `PRAGMA foreign_key_check`).
- Repositori terintegrasi penuh ke SQLite dengan pemecahan tanggung jawab (`TermRepository`, `GradingScaleRepository`, `AcademicOverviewService`, `AssessmentComponentRepository`, `TaskCategoryRepository`, `AcademicEventRepository`, `CourseRepository`, `ScheduleRepository`, `TaskRepository`, `ProfileRepository`, `SettingsRepository`) dan strategi *cache-backed / offline-first*.
- `SettingsRepository` bertipe (`AppSettings`) di atas `app_preferences` dengan migrasi otomatis preferensi lama dan pemulihan nilai JSON rusak.
- Sinkronisasi lintas fitur melalui `AppEventBus`, deteksi pergantian hari & *app resume* melalui `DayTicker` dan `AppLifecycleListener`, serta abstraksi `Clock`.
- Jalur inisialisasi tunggal `AppBootstrap` dengan layar pemulihan ramah ("Coba lagi"), pemetaan error terpusat (`ErrorMapper` & `AppLogger`), serta pemisahan `BaseDataSeeder` (data wajib non-pribadi) dan `DemoDataSeeder` (eksplisit, tidak berjalan otomatis).
- Lokalisasi penuh `id_ID` (`intl` + `GlobalMaterialLocalizations.delegates` dari `material_ui`), dukungan format 12/24 jam, dan rentang *date picker* dinamis yang aman.
- Perhitungan akademik murni terpisah di `AcademicCalculator` (provisional grade, kesiapan final grade, IPS/IPK dinamis, isolasi simulasi nilai).

---

## Teknologi Utama

| Komponen | Teknologi |
| --- | --- |
| Framework | Flutter (SDK 3.50.0, stable) |
| Bahasa | Dart (3.14.0) |
| Sistem Desain | Material Design 3 (`material_ui`) |
| Arsitektur | MVVM (*feature-first*) + Repository Pattern |
| State Management | `provider` (`ChangeNotifier`) |
| Navigasi | `go_router` (`StatefulShellRoute.indexedStack`) |
| Persistensi Lokal | SQLite melalui `sqflite` & `path` (Skema V2) |
| Lokalisasi & Format | `flutter_localizations` + `intl` (`id_ID`) |
| Pengujian Database Lokal | `sqflite_common_ffi` (diperbarui terpusat di Fase 11) |

---

## Struktur Direktori

```text
lib/
├── main.dart                     # Entry point & _BootstrapShell (pemulihan error)
├── app/
│   ├── app.dart                  # Root widget, Provider DI, AppLifecycle, DayTicker, Lokalisasi
│   ├── router/app_router.dart    # Definisi rute utama & sekunder
│   └── theme/                    # Token warna, spasi, tipografi, ThemeData
├── core/
│   ├── bootstrap/                # AppBootstrap (jalur inisialisasi tunggal)
│   ├── constants/                # Konstanta global aplikasi
│   ├── database/                 # AppDatabase, Skema V2, V1 beku, migrasi, Base & Demo Seeder
│   ├── errors/                   # AppFailure, ErrorMapper, AppLogger
│   ├── events/                   # AppEventBus (sinkronisasi lintas fitur)
│   ├── lifecycle/                # DayTicker (deteksi ganti hari)
│   ├── settings/                 # AppSettings & SettingsRepository bertipe
│   ├── utils/                    # AcademicCalculator, Clock, EntityId, DateFormatter (intl), DatePickerHelper
│   └── widgets/                  # Widget presentasi bersama (shell, badge, kartu)
└── features/
    ├── dashboard/                # Beranda
    ├── schedule/                 # Jadwal kuliah mingguan
    ├── calendar/                 # Kalender bulanan & agenda akademik
    ├── tasks/                    # Daftar tugas, kategori, detail, tambah/ubah tugas
    ├── courses/                  # Mata kuliah, komponen nilai, dan detail mata kuliah
    ├── academic/
    │   ├── terms/                # Manajemen semester (TermRepository)
    │   ├── scales/               # Manajemen skala nilai (GradingScaleRepository)
    │   ├── grades/               # Agregasi IPS/IPK & overview akademik
    │   └── simulator/            # Simulasi nilai hipotetis (terpisah dari data asli)
    └── profile/                  # Profil mahasiswa & preferensi
```

---

## Prasyarat & Cara Menjalankan

### Prasyarat

- Flutter SDK stabil (`>= 3.50.0`) dan Dart SDK (`^3.14.0`).
- Android SDK & Android Studio / Android Emulator (atau perangkat fisik Android dengan *USB Debugging*).

### Menjalankan Secara Lokal

```bash
# 1. Unduh dependensi
flutter pub get

# 2. Jalankan analisis statis & pengujian
flutter analyze
flutter test

# 3. Jalankan pada emulator / perangkat Android
flutter emulators --launch <emulator_id>
flutter run

# 4. Build APK debug Android
flutter build apk --debug
```

---

## Dokumentasi Proyek

- [Ruang Lingkup Produk](docs/PRODUCT_SCOPE.md)
- [Arsitektur Aplikasi](docs/ARCHITECTURE.md)
- [Rancangan Model Data](docs/DATA_MODEL.md)
- [Aturan Kalkulasi Akademik](docs/ACADEMIC_CALCULATION_RULES.md)
- [Peta Jalan Implementasi](docs/IMPLEMENTATION_ROADMAP.md)

---

## Catatan Data & Privasi

Seluruh nama mahasiswa, NIM (`DEMO-001`), email, dan data perkuliahan di dalam repositori ini adalah **data demonstrasi fiktif**. Jangan pernah menyimpan NIM asli, kredensial, atau data pribadi ke dalam repositori publik.
