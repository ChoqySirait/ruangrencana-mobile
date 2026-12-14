# AGENTS.md — Aturan Kerja Proyek RuangRencana

> Berkas ini dibaca otomatis oleh Antigravity sebagai *workspace rule*. Semua aturan di bawah berlaku untuk **setiap** sesi dan **setiap** fase pengembangan, kecuali prompt fase secara eksplisit menyatakan lain.

## 1. Identitas Proyek

- **Produk**: RuangRencana, aplikasi perencanaan akademik untuk mahasiswa Indonesia. Tagline: *"Rencanakan kuliah. Pahami progres."*
- **Platform**: Android-first, Flutter (SDK ≥ 3.50, Dart ^3.14). Viewport referensi `393 × 852`, wajib tetap rapi di `360 × 640` dan pada skala teks hingga 2.0.
- **Bahasa UI**: Bahasa Indonesia yang natural, ringkas, dan ramah (bukan terjemahan kaku). Istilah akademik Indonesia: SKS, IPS, IPK, UTS, UAS, Ganjil/Genap, dosen, prodi.
- **Prinsip produk**: offline-first, tanpa akun, data milik pengguna sepenuhnya di perangkat.
- **Dokumen rujukan**: `docs/ARCHITECTURE.md`, `docs/DATA_MODEL.md`, `docs/ACADEMIC_CALCULATION_RULES.md`, `docs/upgrade/AUDIT.md`, dan prompt fase di `docs/upgrade/prompts/`.

## 2. Arsitektur (wajib dipertahankan)

- **Feature-first + MVVM + Repository Pattern.** Struktur: `lib/app`, `lib/core`, `lib/features/<fitur>/{data/{models,repositories},presentation/{views,view_models,widgets}}`.
- **View** hanya merender state dan meneruskan aksi. Dilarang ada SQL, rumus akademik, atau logika bisnis di widget.
- **ViewModel** (`ChangeNotifier` + `provider`) memegang state UI dan memanggil repository/service.
- **Repository** = kontrak abstrak + implementasi SQLite (`Sqlite*Repository`) + implementasi in-memory untuk test.
- **Kalkulasi akademik** hanya di fungsi murni (`AcademicCalculator` dan turunannya). IPS/IPK = rata-rata berbobot SKS; rumus ini **tidak boleh** dibuat bisa diubah user.
- **Navigasi** dengan `go_router`; semua nama rute di `AppRoutes`. Jangan memakai string path mentah di widget.
- **Paket Material**: proyek memakai `package:material_ui/material_ui.dart` (Material yang dipisah dari framework). Sebelum menambah paket UI pihak ketiga yang mengimpor `package:flutter/material.dart`, verifikasi kompatibilitasnya (tidak ada konflik tipe `ThemeData`/`Color`/widget). Jika konflik, implementasikan sendiri dengan widget bawaan.
- **Penambahan dependensi**: pakai `flutter pub add <paket>` agar versi terbaru yang kompatibel terpilih. Setiap dependensi baru harus dijelaskan alasannya di walkthrough. Hindari paket yang tidak terawat atau yang bisa diganti beberapa puluh baris kode sendiri.

## 3. Basis Data

- SQLite via `sqflite`. Skema dan versi di `lib/core/database/database_schema.dart`; migrasi lewat `DatabaseMigrationManager`.
- **Setiap perubahan skema = migrasi bernomor baru** (`MigrationV1ToV2`, dst.). Dilarang mengubah DDL versi lama yang sudah dirilis atau menghapus database pengguna.
- `onUpgrade` milik sqflite sudah berjalan di dalam transaksi: jangan membuka transaksi bersarang dengan objek `Database` (gunakan `DatabaseExecutor`/`txn` yang diberikan) agar tidak deadlock.
- Mengubah nullability/constraint kolom di SQLite = *table rebuild* (buat tabel baru → salin data → drop → rename → buat ulang indeks), lalu jalankan `PRAGMA foreign_key_check`.
- Waktu disimpan sebagai ISO-8601 **UTC**; konversi ke lokal hanya di lapisan presentasi.
- Semua query terparameterisasi. Mutasi multi-tabel wajib dalam satu transaksi.
- Data turunan (mis. status "terlambat") **dihitung**, tidak disimpan.

## 4. Design System & Tema (berlaku setelah Fase 2)

- **Dilarang** memakai `AppColors.*` atau literal `Color(0x…)`/`Colors.*` langsung di widget fitur. Ambil warna dari `Theme.of(context).colorScheme` atau `ThemeExtension` aplikasi (lihat Fase 2). `AppColors` hanya boleh dipakai di dalam `lib/app/theme/`.
- Spasi, radius, durasi, dan kurva animasi hanya dari token (`AppSpacing`, `AppRadius`, `AppMotion`).
- Semua layar wajib benar di **mode terang dan gelap**, dengan setiap pilihan warna aksen.
- Warna status (terlambat/mendesak/selesai) bersifat **semantik** dan **tidak** ikut warna aksen user.
- Kontras teks minimal WCAG AA (4.5:1 untuk teks normal, 3:1 untuk teks besar & ikon penting).
- Target sentuh minimal 48×48 dp.

## 5. Motion

- Animasi harus **bermakna** (menjelaskan perubahan state/hierarki), cepat, dan halus. Pakai token `AppMotion` (durasi pendek 150–200 ms, sedang 250–350 ms, panjang ≤ 500 ms; kurva *emphasized* Material 3).
- Hormati `MediaQuery.disableAnimations` **dan** pengaturan "Kurangi animasi" aplikasi: saat aktif, ganti animasi gerak dengan fade singkat atau tanpa animasi.
- Jangan pernah memblokir input user menunggu animasi. Tidak ada animasi berulang tanpa henti kecuali indikator loading.

## 6. UX Writing & Interaksi

- Pesan error untuk user: jelaskan apa yang terjadi + apa yang bisa dilakukan. **Jangan** menampilkan `e.toString()`, nama exception, atau kode internal ke user.
- Aksi destruktif: konfirmasi yang menyebut objeknya secara spesifik, atau sediakan **Urungkan** (snackbar) bila aksi bisa dibalik.
- Setiap daftar wajib punya *empty state* yang informatif + aksi utama.
- Form pakai halaman penuh atau bottom sheet, bukan `AlertDialog` berisi banyak field. Validasi inline, `textInputAction` yang benar, dan keyboard tidak menutupi field.
- Tanggal/jam pakai lokal `id_ID` dan format 24 jam (kecuali user memilih lain di Pengaturan).

## 7. Kualitas Kode

- Null-safety ketat, tanpa `!` yang tidak perlu. `copyWith` untuk field nullable harus bisa meng-*set* `null` secara eksplisit (pakai pola sentinel atau `ValueGetter<T?>?`).
- Dilarang `catch (_) {}` kosong. Tangkap error → petakan ke `AppFailure` dengan `code` → log via `debugPrint`/logger → tampilkan pesan ramah.
- File > ~400 baris (view) atau > ~600 baris (repository) wajib dipecah sesuai tanggung jawab.
- Widget yang dipakai ≥ 2 fitur pindah ke `lib/core/widgets/`.
- `const` di mana pun memungkinkan; hindari rebuild yang tidak perlu (`context.select`, `Selector`, `ValueListenableBuilder`).
- Komentar dan dokumentasi dalam Bahasa Indonesia, konsisten dengan kode yang ada.
- Jalankan `dart format lib` sebelum menyelesaikan fase.

## 8. Aturan Pengujian (PENTING)

- **Selama Fase 1–10: JANGAN menjalankan `flutter test` dan JANGAN menulis test baru.** Pengujian dikerjakan terpusat di **Fase 11**.
- Pemeriksaan wajib di akhir setiap fase hanya: `dart format lib` dan `flutter analyze lib` dengan **0 error dan 0 warning**. (Analisis dibatasi ke `lib/` karena test lama memang akan tertinggal sampai Fase 11.)
- Fase yang mengubah konfigurasi Android/Gradle/manifest juga wajib lulus `flutter build apk --debug`.
- Tetap rancang kode agar mudah diuji: logika murni dipisah dari plugin/IO, dependensi di-inject lewat konstruktor, waktu "sekarang" bisa di-inject (`Clock`).

## 9. Alur Kerja Agen per Fase

1. Baca prompt fase, `AGENTS.md`, dan bagian relevan `docs/upgrade/AUDIT.md`. Periksa kode yang akan disentuh sebelum merencanakan.
2. Buat **Implementation Plan** (daftar file yang diubah/dibuat, keputusan desain, risiko, urutan kerja). **Tunggu persetujuan** sebelum mengubah kode.
3. Kerjakan bertahap; jaga aplikasi tetap bisa dikompilasi di setiap langkah besar.
4. Jangan melebar keluar ruang lingkup fase. Jika menemukan masalah di luar lingkup, catat di bagian "Temuan untuk fase berikutnya" pada walkthrough.
5. Akhiri dengan **Walkthrough**: ringkasan perubahan, file yang disentuh, migrasi/dependensi baru, keputusan yang diambil, hal yang sengaja ditunda, dan langkah uji manual singkat untuk user.
6. Perbarui dokumentasi yang terdampak (`docs/*.md`, `README.md`).
7. Buat commit lokal dengan format Conventional Commits (contoh: `feat(tasks): tambah subtugas dan kategori`). **Jangan push.**

## 10. Privasi

- Jangan pernah menulis data pribadi nyata (nama, NIM, email) ke kode, seed, test, atau dokumentasi. Data contoh harus fiktif.
- Tidak ada analitik, telemetri, atau permintaan jaringan tanpa instruksi eksplisit.
