# F10 — Polish Menyeluruh, Aksesibilitas, Performa & Kesiapan Rilis

## Peran
Principal Mobile Engineer yang melakukan *release hardening* dan *design QA* akhir.

## Tujuan
Menyapu seluruh aplikasi agar **konsisten, halus, aksesibel, cepat**, dan siap dipasang sebagai APK/AAB rilis yang layak.

Temuan yang diselesaikan: **B1–B5 (sisa)**, **H** (seluruhnya), aksesibilitas.

## Ruang Lingkup

### 1. Design QA menyeluruh
Telusuri **setiap layar & state** (kosong, berisi sedikit, berisi banyak, error, loading) dalam: terang & gelap, aksen navy & senja, skala teks 1.0 / 1.3 / 2.0, layar 360×640 & 393×852 & tablet kecil (600 dp lebar). Perbaiki:
- inkonsistensi spasi, radius, ukuran ikon, gaya judul, tombol utama;
- teks terpotong/overflow, elemen yang tumpang tindih saat keyboard muncul;
- empty state & pesan error yang belum mengikuti pedoman `AGENTS.md` §6;
- copywriting: konsisten istilah (mis. "Tugas" bukan campur "Assignment"), tanpa bahasa Inggris tersisa di UI.
Buat daftar temuan + perbaikan di walkthrough.

### 2. Motion pass
- Pastikan semua transisi memakai `AppMotion`; tidak ada durasi/kurva liar.
- Tambahkan yang masih kurang: `AnimatedSwitcher` saat ganti filter/segmen, animasi angka di metrik, perubahan tinggi kartu yang halus, umpan balik tekan pada semua kartu yang bisa diketuk.
- Uji ulang mode "Kurangi animasi" + pengaturan aksesibilitas sistem "Hapus animasi".

### 3. Aksesibilitas
- Label `Semantics` untuk ikon tanpa teks, kartu (gabungkan konten bermakna: "Tugas Laporan Praktikum, Basis Data, tenggat besok 23.59, prioritas tinggi, belum selesai"), grafik (ringkasan teks), indikator warna (jangan hanya warna).
- Aksi swipe tersedia lewat `CustomSemanticsAction`/menu.
- Urutan fokus logis; target sentuh ≥ 48 dp; kontras AA.
- Uji alur utama dengan **TalkBack** (tambah tugas, centang tugas, lihat jadwal hari ini, cek IPK) dan catat hasilnya.

### 4. Performa
- Jalankan dalam mode `--profile` di perangkat/emulator: periksa jank saat scroll daftar tugas (≥ 100 item data uji sementara), geser jadwal, buka detail mata kuliah, ganti tema.
- Kurangi rebuild (`context.select`, `const`, memisah widget), gunakan `ListView.builder`/sliver untuk daftar panjang, hindari pekerjaan berat di `build`.
- Pastikan startup tidak memuat data yang tidak perlu secara berurutan bila bisa paralel; ukur waktu hingga frame pertama sebelum & sesudah.

### 5. Kesiapan rilis Android
- **Ikon peluncur**: buat ikon adaptif (foreground + background) yang sederhana dan selaras identitas navy/teal, plus **ikon monokrom** untuk *themed icons* Android 13+. Gunakan `flutter_launcher_icons` (dev dependency). Jika aset desain belum ada, buat versi vektor sederhana dan jelaskan agar bisa diganti desainer nanti.
- **Splash**: `flutter_native_splash` dengan dukungan API splash Android 12+, warna latar terang/gelap, ikon di tengah; tanpa "kedipan putih" di mode gelap.
- **Predictive back**: `android:enableOnBackInvokedCallback="true"` dan pastikan semua `PopScope` (form belum disimpan) tetap benar.
- **Edge-to-edge**: verifikasi tidak ada konten tertutup status/navigation bar di Android 15+.
- **Signing rilis**: konfigurasi `key.properties` (di-*gitignore*) + `signingConfigs.release`; fallback ke debug **hanya** jika berkas tidak ada, dengan peringatan jelas di log build. Jangan pernah commit keystore/kata sandi. Tulis langkah membuat keystore di `docs/RELEASE.md`.
- **R8/shrink**: aktifkan `isMinifyEnabled`/`isShrinkResources` untuk release; tambahkan aturan keep yang dibutuhkan plugin (notifikasi, dll.) dan verifikasi build rilis berjalan normal.
- **Versi**: `version` di `pubspec.yaml` → `2.0.0+<build>`; tampil di Pengaturan → Tentang.
- **applicationId**: **jangan diubah otomatis**. Tulis rekomendasi di walkthrough (ID final harus ditetapkan sebelum publikasi pertama karena tidak bisa diganti) dan tunggu keputusan saya.

### 6. Dokumentasi
Perbarui `README.md` (fitur v2, tangkapan layar placeholder, cara build), `docs/ARCHITECTURE.md` (event bus, settings, notifikasi, backup), `docs/PRODUCT_SCOPE.md`, `docs/IMPLEMENTATION_ROADMAP.md` (centang tahap yang selesai), buat `docs/RELEASE.md` dan `CHANGELOG.md` (v2.0.0).

## Definition of Done
- [ ] Laporan design QA (tabel layar × kondisi) dengan semua temuan tertutup atau dicatat beralasan.
- [ ] Alur utama lolos TalkBack.
- [ ] Tidak ada jank mencolok di skenario performa (lampirkan angka/catatan dari DevTools).
- [ ] Ikon adaptif + monokrom, splash terang/gelap, predictive back, edge-to-edge berfungsi.
- [ ] `flutter build apk --release` (atau `appbundle`) sukses dengan signing rilis bila `key.properties` ada.
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `chore(release): …`.
