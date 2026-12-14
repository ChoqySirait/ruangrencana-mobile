# F11 — Pengujian Menyeluruh & Quality Gate (FASE TERAKHIR)

## Peran
Senior QA/Test Engineer untuk Flutter yang menulis test bermakna (menguji perilaku, bukan implementasi), stabil, dan cepat.

## Tujuan
Mengunci kualitas v2: test lama diperbaiki, logika kritis tercakup, UI utama terlindungi dari regresi, dan ada daftar uji manual yang bisa saya jalankan sendiri. **Ini satu-satunya fase yang menjalankan `flutter test`.**

## Langkah

### 1. Pulihkan test lama
- Jalankan `flutter analyze` (seluruh proyek, termasuk `test/`) lalu `flutter test`. Kelompokkan kegagalan: (a) API berubah, (b) perilaku sengaja berubah di v2 (mis. tidak ada seeding otomatis, hero beranda), (c) bug nyata.
- (a) dan (b): perbarui test sesuai perilaku baru, rujuk fase/temuan yang mengubahnya di komentar. (c): **perbaiki kodenya**, bukan melemahkan test. Laporkan setiap bug nyata yang ditemukan.
- Siapkan *test harness* bersama: DB in-memory via `sqflite_common_ffi`, `FakeClock`, `FakeNotificationScheduler`, builder data uji (`TestData.course()`, `TestData.task()`), dan `pumpApp(...)` dengan tema/lokal/settings yang bisa diatur.

### 2. Unit test (prioritas tertinggi)
- **Migrasi DB v1 → v2**: buat DB v1 dari DDL lama berisi data demo lama → buka dengan app v2 → verifikasi semua baris terbawa, `status` terpetakan, `email` pindah ke profil, preferensi lama termigrasi, `PRAGMA foreign_key_check` kosong, dan instal baru langsung v2.
- **AcademicCalculator & turunan F06**: nilai minimal per target (semua kasus tepi di DoD F06), pembulatan ambang, IPS/IPK, koma desimal.
- **Recurrence** (F04): mingguan, 2 mingguan, bulanan, akhir bulan, `until`, zona waktu.
- **ClassTimelineService** (F05): sedang berlangsung, berikutnya, lintas hari, akhir pekan, libur, di luar semester, Minggu aktif.
- **NotificationPlanner** (F08): jendela 14 hari, id deterministik & unik, libur, tugas selesai/tanpa tenggat/lewat, jam tenang, batas jumlah.
- **Dashboard hero selector** (F07): keenam kondisi prioritas.
- **Backup** (F09): *round-trip* ekspor → impor identik; tolak berkas rusak, format salah, versi lebih baru; rollback saat gagal di tengah.
- **SettingsRepository**: default, persist, JSON rusak → default, migrasi kunci lama, `dashboardLayout` dengan bagian baru.
- **TasksViewModel**: optimistic update + rollback saat repository gagal, pengelompokan, filter, debounce pencarian (pakai `fakeAsync`).

### 3. Widget test
Pada viewport 393×852 **dan** 360×640, terang & gelap, skala teks 1.0 & 2.0 (minimal untuk layar utama):
- Onboarding: alur "Mulai" lengkap & alur "Coba dengan data contoh".
- Beranda: bagian sesuai layout, atur ulang, empty state.
- Tugas: tambah cepat, centang + Urungkan, swipe hapus + Urungkan, pengelompokan.
- Jadwal: pindah hari, tampilan minggu, kelas Minggu.
- Detail mata kuliah: nilai minimal berubah saat memilih huruf target.
- Pengaturan: ganti tema/aksen/ukuran teks berlaku langsung.
- Tidak ada `RenderFlex overflow` di semua kombinasi di atas (gagal test bila ada).
- Opsional: *golden test* untuk 4 layar utama (terang & gelap) bila stabil di lingkungan saya; jika font menyebabkan perbedaan antar-mesin, lewati dan jelaskan.

### 4. Integration test (`integration_test/`)
Satu *smoke test* di emulator Android: instal bersih → onboarding → tambah mata kuliah + jadwal → tambah tugas dengan pengingat → centang → buka Akademik → ekspor backup. Sertakan perintah menjalankannya.

### 5. Quality gate & laporan
- `dart format --set-exit-if-changed .`, `flutter analyze` (0 issue), `flutter test` (semua lulus), `flutter test --coverage` lalu laporkan cakupan per folder; target minimal **80% untuk `lib/core/` dan logika domain**, UI tidak dipaksa angka tertentu.
- (Opsional) workflow GitHub Actions `.github/workflows/ci.yml`: format, analyze, test pada setiap push/PR.
- Tulis `docs/QA_CHECKLIST.md`: daftar uji manual di perangkat nyata (notifikasi, restart perangkat, izin ditolak, ganti zona waktu, restore backup, TalkBack, mode gelap, Android 13/14/15) dengan kolom hasil yang bisa saya isi.

## Definition of Done
- [ ] Semua test lulus; tidak ada test yang di-*skip* tanpa alasan tertulis.
- [ ] Setiap bug nyata yang ditemukan sudah diperbaiki dan punya test regresi.
- [ ] Laporan cakupan + daftar area yang sengaja tidak dites beserta alasannya.
- [ ] `docs/QA_CHECKLIST.md` tersedia.
- [ ] Walkthrough akhir: ringkasan seluruh v2, risiko tersisa, saran langkah berikutnya (mis. widget layar utama Android, sinkronisasi cloud) + commit lokal `test: …`.
