# F09 — Pusat Pengaturan, Profil & Backup/Restore Lokal

## Peran
Senior Flutter Engineer yang teliti soal integritas data dan pengalaman pengaturan yang tertata.

## Tujuan
Menyatukan semua pengaturan menjadi satu pusat yang rapi, merapikan Profil, dan memastikan **data user tidak pernah hilang** saat ganti HP atau terjadi kesalahan.

Temuan yang diselesaikan: **A6, C1 (lengkap), D2, D5**.

## Ruang Lingkup

### 1. Pusat Pengaturan (`/pengaturan`)
Lengkapi struktur dari F02. Grup dan isinya (sebagian sudah dibuat di fase sebelumnya; pastikan konsisten):
- **Tampilan** (F02) + **Halaman pembuka** (Beranda/Jadwal/Tugas/Akademik).
- **Beranda** → buka "Atur Beranda" (F07).
- **Jadwal** (F05). **Tugas** (F04, termasuk Kelola Kategori). **Notifikasi** (F08). **Akademik** (F06 + tautan Skala Nilai & Semester).
- **Data**: Cadangkan, Pulihkan, Hapus data contoh (jika `demoDataLoaded`), Hapus semua data.
- **Tentang**: versi & build (`package_info_plus` atau konstanta build), "Kebijakan privasi" singkat (teks lokal: semua data tersimpan di perangkat, tanpa akun, tanpa pelacakan), lisensi (`showLicensePage`).
- Kotak **cari pengaturan** di atas (filter judul & kata kunci tiap item).
- Setiap item menampilkan nilai saat ini sebagai subjudul; perubahan langsung tersimpan; pilihan memakai sheet/segmented, bukan dialog bertumpuk.

### 2. Profil
- Kartu identitas: avatar inisial dengan warna pilihan (palet kurasi), nama, prodi, kampus. Semester aktif tampil **read-only** dengan tautan "Kelola semester" (sumber kebenaran tunggal dari Manajemen Semester).
- "Ubah profil" menjadi **halaman form penuh**: nama panggilan, nama lengkap, NIM (opsional), email (opsional, divalidasi), kampus, prodi. Validasi inline, `textInputAction` berurutan, tombol simpan di bawah.
- Ringkasan kecil: jumlah semester, SKS lulus, IPK (tautan ke Akademik).
- Hapus sheet skala nilai lama dengan teks usang (D2); ganti dengan tautan ke manajemen Skala Nilai yang sebenarnya.
- Ikon gerigi → Pengaturan.

### 3. Backup & Restore (JSON lokal)
- **Format**: satu berkas `ruangrencana-backup-YYYYMMDD-HHmm.json` berisi `{ "format": "ruangrencana-backup", "formatVersion": 1, "schemaVersion": <db version>, "appVersion": "...", "exportedAt": "<UTC>", "data": { <tabel>: [baris...] } }`. Semua tabel data pengguna + preferensi (kecuali preferensi khusus perangkat, mis. status izin). Tanggal tetap ISO UTC.
- **Ekspor**: buat berkas, lalu beri pilihan "Simpan ke perangkat" (SAF / `file_picker` save) dan "Bagikan" (`share_plus`) — pastikan kompatibel dengan `material_ui`. Perbarui `lastBackupAt`. Tampilkan "Cadangan terakhir: 3 hari lalu" di Pengaturan → Data, beri pengingat lembut bila > 30 hari.
- **Impor**:
  1. Pilih berkas → validasi `format`, `formatVersion`, `schemaVersion` (lebih baru dari app = tolak dengan pesan jelas; lebih lama = jalankan transformasi migrasi yang setara).
  2. Validasi isi (tipe, FK, rentang nilai) **sebelum** menyentuh DB.
  3. Tampilkan pratinjau: nama profil, jumlah semester, mata kuliah, tugas, tanggal cadangan.
  4. Konfirmasi "Ganti semua data saat ini" (**restore = replace**, bukan merge; jelaskan di UI).
  5. Buat **cadangan otomatis** data saat ini ke penyimpanan internal app sebelum mengganti.
  6. Ganti seluruh data dalam **satu transaksi**; gagal di tengah = rollback penuh.
  7. Muat ulang semua repository, pancarkan event, `sync` notifikasi, tampilkan ringkasan hasil.
- Logika serialisasi/validasi/transformasi ditulis terpisah dari IO (siap uji *round-trip* di F11).

### 4. Hapus data
- "Hapus semua data": konfirmasi dua langkah (ketik `HAPUS`), tawarkan "Cadangkan dulu", lalu kosongkan semua tabel, batalkan semua notifikasi, reset settings ke default, arahkan ke onboarding.

## Definition of Done
- [ ] Semua pengaturan dari F02–F08 berada di satu pusat yang konsisten dan bisa dicari.
- [ ] Profil tidak lagi memakai `AlertDialog` multi-field dan tidak menulis data semester.
- [ ] Ekspor → hapus semua data → impor menghasilkan data identik (cek manual jumlah baris tiap tabel & beberapa nilai sampel; jelaskan di walkthrough).
- [ ] Berkas rusak/versi lebih baru ditolak dengan pesan jelas, tanpa mengubah data.
- [ ] Restore gagal di tengah tidak meninggalkan data setengah jadi.
- [ ] `dart format lib`, `flutter analyze lib` bersih, `flutter build apk --debug` sukses (ada dependensi platform baru). Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `feat(settings): …`.
