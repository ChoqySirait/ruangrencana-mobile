# F03 — Onboarding & Pengalaman Pertama Kali

## Peran
Senior Flutter Engineer + UX Designer untuk *first-run experience*.

## Tujuan
User baru langsung memakai RuangRencana dengan **datanya sendiri** dalam < 2 menit, tanpa melihat "Mahasiswa Demo". User yang ingin melihat-lihat dulu tetap bisa mencoba dengan data contoh, lalu menghapusnya dengan satu ketukan.

Temuan yang diselesaikan: **D4**, sebagian **D3** (semester dari sumber tunggal).

## Alur
Rute baru `/onboarding` di luar shell. `GoRouter.redirect`: jika `onboardingCompleted == false` → `/onboarding`; jika sudah → larang kembali ke onboarding. Setelah selesai, buka tab sesuai `startTab`.

Langkah (satu `PageView` dengan indikator progres, tombol Kembali/Lanjut, bisa digeser hanya bila langkah valid):

1. **Sambutan** — logo/wordmark, tagline, 3 poin manfaat singkat (jadwal, tugas, IPK). Dua aksi:
   - **Mulai** (utama) → langkah 2.
   - **Coba dengan data contoh** (sekunder) → panggil `DemoDataSeeder.seed()`, set `demoDataLoaded = true`, `onboardingCompleted = true`, tampilkan banner "Kamu sedang memakai data contoh" di Beranda (dengan aksi "Mulai dengan data sendiri").
2. **Tentang kamu** — Nama panggilan (wajib), Nama lengkap (opsional), Kampus (opsional), Program studi (opsional). NIM **tidak** diminta di sini (opsional, bisa diisi nanti di Profil). Validasi inline.
3. **Semester aktif** — Tahun akademik (pilihan cerdas: tahun ini/tahun lalu, format `2026/2027`), Ganjil/Genap/Pendek (`SegmentedButton`), Semester ke- (stepper 1–14), Tanggal mulai & selesai (opsional, dengan saran default sesuai ganjil/genap). Data ini membuat baris `academic_terms` aktif lewat `TermRepository` (bukan lewat profil).
4. **Skala nilai** — pilih preset yang sudah ada (Standar 4.0 A–E, Plus/Minus, dll.) dengan pratinjau tabel ringkas; tautan "Atur sendiri nanti di Akademik".
5. **Hari kuliah** — pilih hari aktif (chip Sen–Min, default Sen–Jum), lalu `activeWeekdays` tersimpan.
6. **Tampilan** — pilih tema & warna aksen (pakai komponen F02, pratinjau langsung). Boleh dilewati.
7. **Selesai** — ringkasan singkat + dua ajakan: "Tambah mata kuliah pertama" (langsung ke form mata kuliah) dan "Nanti saja". Izin notifikasi **tidak** diminta di sini (diminta kontekstual di F08 saat user pertama kali mengaktifkan pengingat).

Simpan progres sementara di ViewModel; tulis ke DB **satu kali** dalam satu transaksi saat menekan "Selesai" (atomik). Jika app ditutup di tengah onboarding, onboarding diulang dari awal tanpa data setengah jadi.

## Data Contoh
- `DemoDataSeeder` memakai data fiktif yang ada sekarang, diperbarui agar memakai fitur v2 (warna mata kuliah, kategori tugas, beberapa subtugas, 1–2 `academic_events`). Tanggal **relatif terhadap hari ini** agar selalu terlihat realistis (ada tugas besok, minggu depan, satu yang terlambat, satu selesai).
- "Hapus data contoh" (dipanggil dari banner Beranda sekarang, dan dari Pengaturan → Data di F09): konfirmasi → kosongkan semua tabel data pengguna dalam satu transaksi → seed ulang hal wajib (skala default, kategori default) → set `demoDataLoaded = false`, `onboardingCompleted = false` → arahkan ke onboarding.

## Empty State Setelah Onboarding
User nyata akan mulai dengan data kosong. Pastikan setiap layar punya *empty state* yang membimbing (pakai `EmptyState` dari F02):
- Beranda tanpa mata kuliah: kartu "Mulai susun semestermu" dengan langkah 1-2-3 (Tambah mata kuliah → Atur jadwal → Catat tugas), langkah yang sudah selesai tercentang.
- Jadwal kosong, Tugas kosong, Akademik tanpa nilai: masing-masing dengan aksi utama yang tepat.
- IPS/IPK tanpa data: tampilkan "—" dengan penjelasan singkat, **bukan** `0.00`.

## Desain
- Ilustrasi ringan tanpa aset bitmap besar (komposisi ikon + bentuk sederhana bertema warna aksen), animasi masuk `FadeSlideIn`, transisi antar-langkah *shared axis* horizontal.
- Tombol utama selalu di area jempol (bawah), aman dari keyboard.
- Bahasa santai dan hangat, contoh: "Hai! Kita siapkan ruang belajarmu dulu, ya."

## Di Luar Lingkup
Notifikasi, backup, perubahan fitur tugas/jadwal selain empty state.

## Definition of Done
- [ ] Instal baru → onboarding; tidak ada data demo kecuali user memilihnya.
- [ ] User lama (DB v1 yang di-upgrade) **tidak** dipaksa onboarding.
- [ ] Menyelesaikan onboarding membuat profil + semester aktif + skala + hari aktif secara atomik.
- [ ] Mode data contoh menampilkan banner dan bisa dihapus bersih kembali ke onboarding.
- [ ] Semua layar utama punya empty state yang membimbing; tidak ada `0.00` palsu.
- [ ] Rapi di 360×640, skala teks 1.3, terang & gelap.
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `feat(onboarding): …`.
