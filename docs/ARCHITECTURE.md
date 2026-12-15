# Arsitektur Aplikasi — RuangRencana

## 1. Prinsip Arsitektur

RuangRencana dirancang dengan lima prinsip utama:

1. **Pemisahan Tanggung Jawab (*Separation of Concerns*)**: Widget Flutter hanya merender tampilan dan meneruskan interaksi pengguna. State tampilan dan alur aplikasi berada di **ViewModel** (`ChangeNotifier`), akses dan mutasi data di **Repository**, dan perhitungan akademik murni di domain calculator (`AcademicCalculator`).
2. **Organisasi *Feature-First***: Setiap fitur bisnis dikelompokkan dalam foldernya sendiri (`onboarding`, `courses`, `schedule`, `tasks`, `academic/{terms,scales,grades}`, `calendar`, `profile`, `dashboard`, `settings`) agar mudah diuji, dikembangkan, atau direfaktor secara terisolasi.
3. **Pola Repositori Terabstraksi (*Abstract Repository Pattern*)**: ViewModel hanya bergantung pada kontrak antarmuka abstrak (`CourseRepository`, `TaskRepository`, `TermRepository`, `GradingScaleRepository`, `SettingsRepository`, dsb.), bukan langsung pada driver SQLite. Setiap repositori memiliki implementasi SQLite (`Sqlite*Repository`) dan implementasi *in-memory* untuk pengujian.
4. **Strategi *Cache-Backed / Offline-First***: Repositori membaca dari SQLite saat bootstrap dan memelihara cache lokal dalam memori untuk pembacaan UI sinkron yang cepat. Setiap mutasi data langsung dieksekusi ke SQLite melalui kueri terparameterisasi dan transaksi atomik.
5. **Sinkronisasi Berbasis Event (*Event-Driven*) & Waktu Terinjeksi**: Mutasi repositori memancarkan event bertipe melalui `AppEventBus` (`TasksChanged`, `CoursesChanged`, `SchedulesChanged`, `TermChanged`, `GradingScaleChanged`, `SettingsChanged`, `ProfileChanged`, serta `DataReloaded` pasca-onboarding/demo/reset massal). Perubahan hari dan kembalinya aplikasi ke layar depan dipancarkan oleh `DayTicker` dan `AppLifecycleListener` (`DayChanged`, `AppResumed`). Seluruh logika waktu menginjeksi abstraksi `Clock` agar deterministik dan mudah diuji.

---

## 2. Alur Eksekusi Aplikasi dari `main.dart`

```text
lib/main.dart (_BootstrapShell)
   │  WidgetsFlutterBinding.ensureInitialized()
   │  LicenseRegistry.addLicense(...)                ──► Lisensi SIL OFL 1.1 Plus Jakarta Sans
   │  SystemChrome.setEnabledSystemUIMode(edgeToEdge)
   │  AppBootstrap.initialize()  ──► Satu jalur inisialisasi tunggal (K2)
   │    1. initializeDateFormatting('id_ID')         ──► Lokalisasi tanggal via intl
   │    2. PlatformDynamicColorService.load()        ──► Warna Material You Android 12+ (opsional)
   │    3. AppDatabase.open()                        ──► PRAGMA foreign_keys = ON, Skema V2 / Migrasi V1→V2
   │    4. BaseDataSeeder.ensureBaseData()           ──► Skala default & 7 kategori tugas bawaan (non-pribadi)
   │    5. SqliteSettingsRepository.load()           ──► Preferensi bertipe + migrasi kunci v1
   │    6. Sqlite*Repository.load()                  ──► Muat seluruh repositori domain ke cache memori
   │    * Bila gagal: tampilkan layar pemulihan ramah + tombol "Coba lagi"
   ▼
lib/app/app.dart (RuangRencanaApp)
   ├─ Mendaftarkan AppLifecycleListener (onResume → AppResumed + DayTicker.checkNow())
   ├─ Memulai DayTicker (timer tengah malam lokal → DayChanged)
   ├─ Menyusun Provider & ChangeNotifierProvider (termasuk SettingsViewModel & DynamicColorService)
   ├─ Memantau SettingsViewModel untuk theme, darkTheme, themeMode, accent, Material You, textScale (max 2.0), reduceMotion
   └─ Merender MaterialApp.router(
        locale: Locale('id', 'ID'),
        supportedLocales: [Locale('id', 'ID')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates, // dari material_ui
        theme / darkTheme: AppTheme.forAccent(...) + AppSemanticColors + AppCourseColors,
        themeMode: settings.themeMode,
        builder: AnnotatedRegion(edge-to-edge) + AppMotionScope + MediaQuery(textScale & 24h),
        routerConfig: _router,
      )
         │
         ▼
lib/app/router/app_router.dart
   ├─ Guard redirect (refreshListenable: SettingsViewModel):
   │    • onboardingCompleted == false → /onboarding
   │    • onboardingCompleted == true  → larang kembali ke /onboarding (arahkan ke startTab)
   ├─ /onboarding (di luar shell) -> OnboardingView (7 langkah, commit atomik 1 transaksi)
   ├─ StatefulShellRoute (FadeThroughBranchContainer) -> AppShellScaffold (Bottom Navigation Bar)
   │    ├─ /beranda   -> DashboardView
   │    ├─ /jadwal    -> ScheduleView
   │    ├─ /tugas     -> TasksView
   │    ├─ /akademik  -> AcademicView
   │    └─ /profil    -> ProfileView
   └─ Rute sekunder (rootNavigatorKey, CustomTransitionPage shared axis horizontal / vertical slide-up)
        ├─ /pengaturan                -> SettingsView
        ├─ /pengaturan/tampilan       -> AppearanceSettingsView
        ├─ /pengaturan/jadwal         -> ScheduleSettingsView
        ├─ /pengaturan/tugas          -> TaskSettingsView
        ├─ /pengaturan/tugas/kategori -> TaskCategoriesView
        ├─ /kalender                  -> CalendarView
        ├─ /mata-kuliah               -> CoursesView
        ├─ /mata-kuliah/tambah        -> CourseFormView
        ├─ /mata-kuliah/:courseId     -> CourseDetailView
        ├─ /tugas/tambah              -> TaskFormView (mode tambah)
        ├─ /tugas/:taskId             -> TaskDetailView
        ├─ /tugas/:taskId/edit        -> TaskFormView (mode ubah & hapus)
        ├─ /akademik/simulasi-nilai   -> GradeSimulatorView
        ├─ /akademik/semester         -> SemesterListView
        ├─ /akademik/semester/tambah  -> SemesterFormView
        ├─ /akademik/skala-nilai      -> GradingScaleListView
        └─ /akademik/skala-nilai/...  -> GradingScaleFormView
```

> **Catatan Lokalisasi `material_ui`**: Proyek memakai `package:material_ui/material_ui.dart` yang sudah mengekspor `GlobalMaterialLocalizations.delegates` (termasuk lokalisasi `id_ID` bawaannya). `flutter_localizations` tetap dicantumkan di `pubspec.yaml` untuk aset lokal SDK, namun file yang mengimpor `material_ui.dart` tidak perlu mengimpor `package:flutter_localizations/flutter_localizations.dart` agar tidak terjadi konflik simbol.

---

## 3. Alur Data Melalui Lapisan MVVM, SQLite, dan `AppEventBus`

```text
  [ User Interaction di UI ]
              │ (1. Panggil metode ViewModel, mis. saveNewAssignment)
              ▼
    [ TasksViewModel ]
              │ (2. Panggil TaskRepository.addAssignment)
              ▼
   [ SqliteTaskRepository ]
              │ (3. Parameterized INSERT ke SQLite)
              ▼
    [ AppDatabase (SQLite) ]  ──► Disimpan permanen ke disk
              │ (4. Segarkan cache memori)
              ▼
   [ SqliteTaskRepository ]
              │ (5. eventBus.emit(const TasksChanged()))
              ▼
      [ AppEventBus ] ──► broadcast Stream<AppEvent>
         │        │        │
         ▼        ▼        ▼
  [ TasksVM ] [ DashVM ] [ CalendarVM ] ──► reload / refresh() → notifyListeners()
                                               │
                                               ▼
                                  [ UI Widgets (watch/select) ]
```

Setiap ViewModel berlangganan hanya pada tipe event yang relevan dan membatalkan `StreamSubscription` di `dispose()`. Tidak ada lagi rantai callback sinkronisasi manual di `lib/app/app.dart`.

---

## 4. Lapisan Arsitektur dan Tanggung Jawab

| Lapisan | Lokasi | Tanggung Jawab |
| --- | --- | --- |
| **Design System & Tema** | `lib/app/theme/`, `lib/core/platform/` | Token warna mentah internal (`AppColors`), 6 preset aksen (`AppAccent`) + Material You native Android 12+ (`DynamicColorService`), `ThemeExtension` (`AppSemanticColors`, `AppCourseColors` 12 warna + `CourseColor.resolve`), tipografi **Plus Jakarta Sans** (`AppTypography` + `tabularFigures`), `AppSpacing`/`AppRadius`/`AppMotion`, dan `AppTheme.build`. |
| **Motion & Komponen Bersama** | `lib/core/widgets/`, `lib/core/widgets/motion/` | `FadeSlideIn`, `AnimatedCount`, `PressableScale`, `AnimatedCheckCircle`, `ExpandableSection`, `FadeThroughSwitcher`, `FadeThroughBranchContainer`, `AppHaptics`, `AppCard`, `StatusBadge`, `EmptyState`, `SectionHeader`, `MetricTile`, `CourseColorDot`/`CourseChip`, `CourseVisuals`/`CourseIconBadge`/`CourseIconPicker` (16 ikon akademik), `ColorSwatchPicker`, `showAppBottomSheet`/`showConfirmSheet`, `AppSnackbar`, `SettingsSection`/`SettingsTile`. |
| **Bootstrap & Lifecycle** | `lib/core/bootstrap/`, `lib/core/lifecycle/` | `AppBootstrap` (jalur inisialisasi tunggal), `DayTicker` (deteksi pergantian hari tengah malam & resume). |
| **Event Bus & Settings** | `lib/core/events/`, `lib/core/settings/` | `AppEventBus` (sinkronisasi lintas fitur), `AppSettings` & `SettingsRepository` (preferensi bertipe di atas `app_preferences`). |
| **Error & Logging** | `lib/core/errors/` | `AppFailure` (error domain berkode), `ErrorMapper` (pemetaan error ke pesan Bahasa Indonesia ramah), `AppLogger` (`debugPrint` terstruktur). |
| **Database Layer** | `lib/core/database/` | `AppDatabase` (koneksi & transaksi), `DatabaseSchema` (Skema V2), `DatabaseSchemaV1` (DDL V1 beku), `DatabaseMigrations` & `MigrationV1ToV2`, `BaseDataSeeder` (data wajib non-pribadi), `DemoDataSeeder` (data contoh fiktif, hanya dipanggil eksplisit). |
| **Core & Domain Utils** | `lib/core/utils/`, `features/{tasks,schedule}/data/services/` | `AcademicCalculator` (fungsi murni IPS/IPK), `ClassTimelineService` (fungsi murni kelas berlangsung/berikutnya, jeda, bentrok, hari libur & rentang semester), `TaskRecurrenceCalculator` (fungsi murni jadwal pengulangan tugas), `TaskListOrganizer` (fungsi murni filter/urut/pengelompokan tugas), `Clock` (injeksi waktu), `EntityId` (konversi ID tunggal), `DateFormatter` (`intl` `id_ID` + dukungan 12/24 jam), `buildSafeDatePickerRange`. |
| **Repository** | `features/<fitur>/data/repositories/` | Kontrak abstrak + implementasi SQLite & in-memory. `SqliteTaskRepository` memakai pembaruan cache inkremental (tanpa reload seluruh tabel pada tiap mutasi — K5) serta mendukung pemulihan tugas utuh (`restoreAssignment`) dan centang subtugas langsung (`toggleSubtask`). Pada domain akademik dan mata kuliah, repositori telah dipecah per tanggung jawab: `TermRepository`, `GradingScaleRepository`, `AcademicOverviewService`, `AssessmentComponentRepository`, `TaskCategoryRepository`, `AcademicEventRepository`, dan `OnboardingRepository` (commit atomik onboarding, pemuatan data contoh v2, serta reset bersih kembali ke onboarding). `AcademicRepository` dipertahankan sementara sebagai *facade* tipis untuk kompatibilitas selama masa transisi fase. |
| **Model** | `features/<fitur>/data/models/` | Entitas domain immutable dengan `copyWith` berbasis sentinel agar field nullable dapat disetel ke `null` secara eksplisit. |
| **ViewModel** | `features/<fitur>/presentation/view_models/` | State UI berbasis `ChangeNotifier`, berlangganan `AppEventBus`, memakai `Clock` dan `ErrorMapper`. |
| **View & Widgets** | `features/<fitur>/presentation/views/` & `widgets/` | Merender state dan meneruskan aksi pengguna; tidak memuat SQL, rumus akademik, atau pesan exception mentah. |

---

## 5. Strategi Masa Depan Menuju Integrasi REST API

Arsitektur saat ini dirancang agar siap diintegrasikan dengan backend REST API bila dibutuhkan di masa mendatang:

1. **Titik Sinkronisasi pada Repositori**: Repositori tetap menjadi satu-satunya sumber data bagi ViewModel sehingga strategi *Offline-First* / *SyncAdapter* dapat ditambahkan tanpa merombak UI.
2. **Kontrak Terpisah per Domain**: Pemecahan `TermRepository`, `GradingScaleRepository`, `AssessmentComponentRepository`, `TaskCategoryRepository`, dan `AcademicEventRepository` memudahkan sinkronisasi per entitas secara inkremental.
3. **Pemisahan Identitas dan Token**: Sesi otentikasi dapat disimpan aman terpisah dari database akademik lokal.

---

## 6. Integritas Data, Waktu UTC, dan Privasi Offline-First

1. **Otoritas Relasional Murni**: Tabel `academic_terms` menjadi satu-satunya sumber kebenaran semester aktif; `ProfileRepository` hanya mengelola identitas mahasiswa dan tidak lagi menulis ke `academic_terms`.
2. **Tidak Ada Fallback Diam-Diam**: Pembuatan/pembaruan tugas tidak pernah mengaitkan tugas ke mata kuliah pertama secara otomatis. `courseId = null` berarti tugas pribadi; `courseId` tidak valid menghasilkan `AppFailure(..., code: 'COURSE_NOT_FOUND')`.
3. **Perlindungan Penghapusan Mata Kuliah**: `CourseRepository` tetap mewajibkan konfirmasi eksplisit (`force: true`) bila mata kuliah memiliki data nilai, dan pada Skema V2 penghapusan mata kuliah mengubah tugas terkait menjadi tugas pribadi (`ON DELETE SET NULL`) alih-alih menghapusnya.
4. **Waktu UTC & Privasi**: Seluruh stempel waktu tersimpan sebagai ISO-8601 UTC dan dikonversi ke zona waktu lokal hanya di lapisan presentasi. Aplikasi tidak memuat data pribadi nyata dan tidak menjalankan *auto-seeding* data demo pada instalasi baru (`DemoDataSeeder.seed()` hanya dipanggil eksplisit).
