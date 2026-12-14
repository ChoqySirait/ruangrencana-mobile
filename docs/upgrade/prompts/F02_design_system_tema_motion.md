# F02 — Design System, Tema Dinamis & Sistem Motion

## Peran
Senior Flutter UI Engineer dengan kepekaan desain produk (Material 3, aksesibilitas, motion design).

## Tujuan
Mengubah RuangRencana dari tampilan "kartu putih seragam" menjadi aplikasi yang **terasa premium, hidup, dan konsisten**, sambil **mempertahankan identitas** navy `#17324D` + teal `#2D8C83`. Setelah fase ini seluruh layar mendukung mode gelap, warna aksen pilihan user, ukuran teks, dan memiliki gerak yang halus.

Temuan yang diselesaikan: **A1, A2, A3, A4, A7, B1 (fondasi), B4**, sebagian **C1** (Pengaturan → Tampilan).

## Arah Visual (wajib diikuti)
- **Kalem, fokus, akademik-modern.** Navy sebagai warna utama, teal untuk progres/hal positif. Tidak ramai, tidak "dashboard korporat".
- Hierarki lewat **permukaan berlapis** (`surface`, `surfaceContainerLow/Container/High`) dan tipografi, bukan border di mana-mana. Border tipis (`outlineVariant`) hanya untuk pemisahan yang memang perlu.
- Satu elemen *hero* per layar boleh memakai warna penuh (navy atau aksen); sisanya netral.
- Angka penting (IPS, IPK, SKS, jam) memakai **tabular figures** agar tidak "loncat" saat beranimasi.
- Sudut membulat konsisten, bayangan sangat tipis atau tanpa bayangan.

## Ruang Lingkup

### 1. Token & tema
- `lib/app/theme/` menjadi satu-satunya tempat warna mentah. Buat:
  - `AppAccent` (enum preset): `navy` (default, primary light **tepat** `#17324D`), `teal` (`#2D8C83`), `samudra` (biru), `lavender` (ungu), `daun` (hijau), `senja` (jingga). Skema dibentuk dengan `ColorScheme.fromSeed(..., dynamicSchemeVariant: DynamicSchemeVariant.fidelity)` untuk terang dan gelap, lalu override `primary` preset navy di mode terang agar identitas tetap tepat.
  - **Material You** (opsional user): jika perangkat Android 12+ mendukung, pakai warna dinamis dari wallpaper. Gunakan paket `dynamic_color` **hanya jika** kompatibel dengan `material_ui` (lihat `AGENTS.md` §2); jika tidak, implementasikan lewat platform channel kecil atau tunda opsi ini dan jelaskan.
  - `ThemeExtension<AppSemanticColors>`: `success`, `warning`, `danger`, `info` + `*Container` + `on*Container`, versi terang & gelap. **Tidak** mengikuti aksen.
  - `ThemeExtension<AppCourseColors>`: palet kurasi **12 warna** mata kuliah, masing-masing punya pasangan `container`/`onContainer` untuk terang & gelap, semuanya lolos kontras AA terhadap teksnya. Sediakan `CourseColor.resolve(colorValue, code)` (null → warna deterministik dari hash kode matkul).
  - `AppRadius` (8/12/16/20/28/pill), `AppSpacing` (pertahankan skala 8-poin), `AppMotion` (durasi + kurva M3: `emphasized`, `emphasizedDecelerate`, `emphasizedAccelerate`, `standard`), `AppElevation` bila perlu.
- `AppTheme.build({required Brightness, required ColorScheme})` menghasilkan `ThemeData` lengkap dengan component theme: `AppBar`, `NavigationBar` (indikator pill, label selalu tampil), `Card`, `ListTile`, `Chip`, `SegmentedButton`, `FilledButton`/`OutlinedButton`/`TextButton`, `FloatingActionButton`, `InputDecoration`, `BottomSheet` (drag handle), `Dialog`, `SnackBar` (floating), `Switch`, `Checkbox`, `ProgressIndicator`, `DatePicker`/`TimePicker`, `Divider`, `Tooltip`, dan `PageTransitionsTheme` (lihat bagian 3).
- `MaterialApp.router`: `theme`, `darkTheme`, `themeMode` dari `AppSettings`; `themeAnimationDuration`/`Curve` dari `AppMotion` agar pergantian tema mulus.
- Edge-to-edge: status bar & navigation bar transparan, ikon menyesuaikan kecerahan tema (`AnnotatedRegion<SystemUiOverlayStyle>`). Pastikan tidak ada konten tertutup system bar.

### 2. Tipografi
- Bundel font **Plus Jakarta Sans** (lisensi SIL OFL 1.1; desain tipografer Indonesia) sebagai aset lokal (bobot 400, 500, 600, 700, 800). **Jangan** memakai unduhan runtime. Sertakan berkas lisensi OFL di `assets/fonts/` dan daftarkan via `LicenseRegistry` agar muncul di halaman lisensi.
- Petakan ke skala tipe M3 (`display*`, `headline*`, `title*`, `body*`, `label*`) dengan line-height yang nyaman untuk Bahasa Indonesia. `AppTextStyles` lama boleh dipertahankan sebagai alias sementara, tetapi warnanya harus dari tema (bukan konstan).
- Skala teks: `textScale` dari settings dikalikan skala sistem, di-*clamp* maksimal 2.0, diterapkan sekali di `MaterialApp.builder`.

### 3. Sistem motion
Buat di `lib/core/widgets/motion/` (semua menghormati `AppMotion.of(context)` yang mengembalikan durasi nol/fade saja bila `reduceMotion` atau `MediaQuery.disableAnimations` aktif):
- `FadeSlideIn` — masuk dengan fade + geser 8–12 dp; dukung `staggerIndex` (maksimal 8 item pertama beranimasi, sisanya langsung tampil).
- `AnimatedCount` — tween angka (IPS/IPK/SKS/hitungan) dengan format desimal tetap.
- `PressableScale` — umpan balik tekan (skala ~0.97) untuk kartu yang bisa diketuk.
- `AnimatedCheckCircle` — centang tugas: lingkaran terisi + ikon centang tergambar, dipasangkan dengan teks yang tercoret halus.
- `ExpandableSection` — buka/tutup dengan `AnimatedSize` + chevron berputar.
- `FadeThroughSwitcher` — `AnimatedSwitcher` dengan pola *fade through* untuk konten yang berganti (filter, hari, bulan).
- Transisi halaman:
  - Antar-tab utama: *fade through* singkat. Gunakan `StatefulShellRoute` dengan `navigatorContainerBuilder` kustom, **tetap** mempertahankan state tiap tab.
  - Rute sekunder (detail/form): *shared axis* horizontal lewat `CustomTransitionPage`; form "tambah" boleh *shared axis* vertikal/slide-up.
  - Dukung *predictive back* Android (`PredictiveBackPageTransitionsBuilder` di `PageTransitionsTheme`) bila tersedia di versi Flutter proyek.
  - Kartu tugas/mata kuliah → detail: `Hero` untuk judul/chip warna (atau *container transform* dari paket `animations` bila kompatibel dengan `material_ui`).
- `AppHaptics` — pembungkus `HapticFeedback` (selection, light, medium) dipakai untuk centang, swipe, ganti tab/segmen.

### 4. Komponen bersama (di `lib/core/widgets/`)
`AppCard` (varian filled/outlined/hero), `StatusBadge` (ganti `InfoBadge`, berbasis warna semantik), `EmptyState` (ikon tersusun + judul + deskripsi + aksi), `SectionHeader` (rapi, opsional aksi), `MetricTile` (pakai `AnimatedCount`, opsional delta/tren), `CourseColorDot`/`CourseChip`, `ColorSwatchPicker` (palet kurasi), `showAppBottomSheet`, `showConfirmSheet` (aksi destruktif), `AppSnackbar.show(message, {undo})`, `SettingsTile`/`SettingsSection`. Semua aksesibel (Semantics, target sentuh ≥ 48 dp).

### 5. Migrasi seluruh layar
- Ganti **semua** pemakaian `AppColors.*` di luar `lib/app/theme/`, serta `Colors.*`/`Color(0x…)` di widget fitur, dengan `colorScheme`/extension.
- Terapkan komponen bersama & motion pada layar yang ada: Beranda, Jadwal, Tugas (+detail/form), Akademik, Mata Kuliah (+detail/form), Semester, Skala Nilai, Simulator, Kalender, Profil. Fokus fase ini adalah **tampilan & gerak**; perombakan fitur dilakukan di F04–F07, jadi jangan ubah alur bisnis.
- Perbaiki target sentuh checkbox tugas (A7).
- Periksa setiap layar di mode terang & gelap dengan minimal 2 aksen (navy & lavender) dan skala teks 1.3: tidak ada teks tak terbaca, overflow, atau elemen yang "hilang" di gelap.

### 6. Pengaturan → Tampilan (kerangka Pengaturan)
- Rute baru `/pengaturan` (`AppRoutes.settings`), diakses dari ikon gerigi di AppBar Profil.
- Halaman Pengaturan berisi daftar grup (Tampilan, Beranda, Jadwal, Tugas, Notifikasi, Akademik, Data, Tentang); grup yang belum diimplementasi **tidak ditampilkan** (bukan "segera hadir").
- **Tampilan**: Tema (`SegmentedButton` Terang/Gelap/Sistem), Warna aksen (`ColorSwatchPicker` + pratinjau mini kartu yang berubah langsung), Material You (hanya muncul bila didukung), Ukuran teks (4 pilihan + pratinjau), Kurangi animasi. Perubahan berlaku seketika dan tersimpan.

## Di Luar Lingkup
Onboarding, perubahan alur/fitur tugas, beranda yang bisa diatur, notifikasi, backup.

## Definition of Done
- [ ] `grep -rn "AppColors\." lib | grep -v "lib/app/theme/"` → **0** hasil. Tidak ada `Colors.<warna>` atau `Color(0x…)` di `lib/features/`.
- [ ] Semua layar benar di terang & gelap, 6 aksen, skala teks 0.9–1.3, dan tetap bisa dipakai di 2.0.
- [ ] Pergantian tema/aksen/ukuran teks dari Pengaturan berlaku seketika dengan transisi halus dan bertahan setelah app ditutup.
- [ ] Transisi antar-tab, ke detail, dan ke form sudah beranimasi; "Kurangi animasi" mematikannya.
- [ ] Font Plus Jakarta Sans terbundel + lisensi tampil di `showLicensePage`.
- [ ] Kontras teks utama ≥ 4.5:1 di kedua mode (sebutkan cara kamu memeriksanya).
- [ ] `dart format lib`, `flutter analyze lib` 0 error 0 warning. Tidak menjalankan `flutter test`.
- [ ] Walkthrough menyertakan daftar komponen bersama + contoh pemakaian singkat, lalu commit lokal `feat(theme): …`.
