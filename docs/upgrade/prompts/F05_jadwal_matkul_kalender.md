# F05 — Jadwal, Mata Kuliah & Kalender 2.0

## Peran
Senior Flutter Engineer dengan pengalaman membangun tampilan kalender/timetable yang padat informasi namun tetap bersih.

## Tujuan
Jadwal harus menjawab dalam sekali lirik: **"Sekarang kelas apa, berikutnya apa, di mana, jam berapa?"** Mata kuliah punya identitas warna yang konsisten di seluruh aplikasi, dan kalender menyatukan kelas, tugas, serta agenda akademik.

Temuan yang diselesaikan: **A5, A6 (mata kuliah), B3 (jadwal & kalender), C3, C5**, sebagian **K4** (`course_detail_view.dart`).

## Ruang Lingkup

### 1. Layanan waktu kelas (logika murni)
Buat `ClassTimelineService` (fungsi murni, menerima `Clock` & data jadwal) yang menghasilkan:
- `currentClass` (sedang berlangsung + progres 0–1 + sisa menit),
- `nextClass` (bisa di hari lain dalam 7 hari ke depan, menghormati `activeWeekdays` serta tanggal mulai/selesai semester aktif),
- daftar kelas per hari dengan **jeda** antar-kelas (mis. "Istirahat 1 j 30 m").
Dipakai oleh Jadwal (fase ini), Beranda (F07), dan Notifikasi (F08).

### 2. Halaman Jadwal
- Pemilih hari mengikuti `activeWeekdays` & `weekStartsOn` (Minggu didukung). Hari ini ditandai; tersedia tombol "Hari ini".
- **Tampilan Hari** (default): `PageView` yang bisa digeser antar-hari; daftar kelas berupa *timeline* vertikal (jam di kiri, kartu berwarna mata kuliah di kanan), indikator garis "sekarang" yang bergerak pada hari ini, kartu "Sedang berlangsung" disorot dengan progres, jeda antar-kelas ditampilkan tipis.
- **Tampilan Minggu**: grid jam × hari (timetable) yang bisa digulir, blok warna mata kuliah berisi kode + ruang, ketuk blok → detail mata kuliah. Toggle Hari/Minggu di AppBar; default dari settings.
- Bentrok jadwal ditandai jelas (ikon + warna `warning`) di kedua tampilan.
- Kartu jadwal: warna mata kuliah, nama, jam (12/24 sesuai settings), ruang, dosen, `session_type` (Kuliah/Praktikum/Responsi) sebagai label kecil.
- Empty state per hari yang ramah, dengan aksi "Tambah jadwal".

### 3. Mata kuliah
- **Warna & ikon**: pilih dari palet kurasi (`ColorSwatchPicker`) dan set ikon kecil (±16 ikon akademik). Warna dipakai konsisten di jadwal, tugas, kalender, akademik, dan simulator.
- Form tambah/ubah mata kuliah menjadi halaman penuh yang rapi (bukan dialog), berisi: kode, nama, SKS (stepper), dosen, warna, ikon, dan editor **jadwal mingguan** (tambah beberapa sesi: hari, jam mulai–selesai, ruang, jenis sesi) dengan deteksi bentrok langsung saat mengisi.
- **Redesign detail mata kuliah** (pecah `course_detail_view.dart` menjadi beberapa widget/berkas):
  - Header berwarna lembut (warna matkul) dengan `Hero` dari kartu, kode, nama, SKS, dosen.
  - Tab atau segmen: **Ringkasan** (nilai sementara/akhir, huruf mutu, progres bobot terisi), **Jadwal**, **Tugas** (tugas matkul ini + tambah cepat yang otomatis mengisi matkul), **Penilaian** (komponen, lihat F06).
  - Semua sunting komponen/jadwal lewat bottom sheet/halaman, bukan `AlertDialog` multi-field.
- Daftar mata kuliah: kartu dengan warna, SKS, nilai sementara, jumlah tugas aktif; urutkan nama/kode/SKS; arsip ditampilkan di bagian terpisah yang bisa diciutkan.

### 4. Kalender akademik
- Geser kiri/kanan antar-bulan dengan animasi; tombol "Hari ini".
- Penanda per tanggal: titik warna mata kuliah untuk tugas (maks 3 + "+n"), tanda khusus untuk agenda akademik; hari libur diberi latar lembut.
- Mode **Bulan** dan **Minggu** (strip mingguan yang bisa digeser + daftar hari).
- Panel hari terpilih: kelas hari itu (dari jadwal mingguan, hanya dalam rentang tanggal semester), tugas bertenggat hari itu, dan agenda akademik.
- **Agenda akademik** (tabel `academic_events`): tambah/ubah/hapus (UTS, UAS, Libur, Registrasi/KRS, Lainnya) dengan rentang tanggal. Minggu UTS/UAS ditampilkan sebagai pita di kalender. Saat libur, kelas pada hari itu **tidak** ditampilkan (dan dipakai F08 untuk tidak mengirim pengingat kelas).

### 5. Pengaturan → Jadwal
Hari kuliah aktif, awal minggu (Senin/Minggu), format jam (24/12), tampilan default (Hari/Minggu).

## Definition of Done
- [ ] "Sedang berlangsung" & "Berikutnya" benar untuk kasus: di tengah kelas, di antara kelas, setelah kelas terakhir (berikutnya = hari aktif berikutnya), akhir pekan, di luar rentang semester, dan hari libur.
- [ ] Kelas hari Minggu bisa dibuat dan tampil bila Minggu diaktifkan.
- [ ] Warna mata kuliah konsisten di semua layar dan terbaca di mode terang & gelap.
- [ ] `course_detail_view.dart` sudah dipecah; tidak ada view > ~400 baris.
- [ ] Geser hari (jadwal) & geser bulan (kalender) halus; "Kurangi animasi" dihormati.
- [ ] Rapi di 360×640 & skala teks 1.3 (tampilan minggu boleh digulir horizontal, tetapi tidak boleh overflow).
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `feat(schedule): …`.
