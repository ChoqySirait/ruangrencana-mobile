# F07 — Beranda yang Cerdas & Bisa Diatur

## Peran
Senior Flutter Engineer + Product Designer yang fokus pada *glanceable information*.

## Tujuan
Beranda menjawab **"apa yang perlu saya perhatikan sekarang?"** dalam 3 detik, dan setiap user bisa menyusun Berandanya sendiri.

Temuan yang diselesaikan: **C2, E1, E2, E3**.

## Ruang Lingkup

### 1. Kartu Hero kontekstual (selalu di atas, tidak bisa disembunyikan)
Sapaan sesuai waktu + nama panggilan + tanggal lengkap (`id_ID`), lalu **satu** pesan paling relevan, dipilih berurutan:
1. Kelas **sedang berlangsung** → nama, ruang, progres, "selesai 35 menit lagi".
2. Kelas **berikutnya hari ini** dalam ≤ 3 jam → hitung mundur ("Mulai 25 menit lagi di R. 301").
3. Ada tugas **terlambat** → "2 tugas terlambat" + aksi lihat.
4. Ada tugas bertenggat **hari ini** → ringkas.
5. Kelas berikutnya (hari lain) → "Kelas berikutnya: Senin, 08.00 — Basis Data".
6. Tidak ada apa-apa → pesan positif + saran (mis. "Tidak ada tenggat minggu ini 🎉").
Gunakan `ClassTimelineService` (F05). Hero diperbarui tiap menit selama layar terlihat (ticker yang berhenti saat app di background), saat `AppResumed`, dan saat `DayChanged`. **Hapus** logika lama "Minggu/kosong → tampilkan Senin" (E1).

### 2. Bagian Beranda (bisa diatur)
Setiap bagian adalah widget mandiri yang membaca ViewModel-nya sendiri (`context.select`), dengan empty state masing-masing:
- `ringkasanAkademik` — IPS sementara, IPK, SKS aktif (`MetricTile` + `AnimatedCount`; "—" bila belum ada data).
- `kelasHariIni` — timeline ringkas kelas hari ini (atau "Tidak ada kelas hari ini" + kelas berikutnya). Judulnya selalu jujur.
- `tugasMendesak` — terlambat + tenggat dalam `urgentThresholdHours`, terlambat ditampilkan terpisah di atas (E2).
- `tugasMendatang` — 7 hari ke depan, maks 5, dengan centang langsung (optimistic, animasi, Urungkan).
- `progresMingguIni` — tugas selesai minggu ini vs total, *streak* hari produktif (hitung dari `completed_at`).
- `targetAkademik` — progres target IPK/SKS (dari F06) atau ajakan mengatur target.
- `agendaAkademik` — agenda terdekat (UTS/UAS/libur) dari `academic_events`.
- `aksiCepat` — 4 tombol pilihan user dari katalog: Tambah tugas, Tambah mata kuliah, Simulasi nilai, Lihat jadwal, Kalender, Tambah agenda, Input nilai.

Default (urutan): ringkasanAkademik, kelasHariIni, tugasMendesak, aksiCepat, tugasMendatang, progresMingguIni; lainnya tersembunyi.

### 3. "Atur Beranda"
- Masuk dari tombol di bagian bawah Beranda dan dari Pengaturan → Beranda.
- `ReorderableListView` berisi semua bagian dengan pegangan drag, sakelar tampil/sembunyi, pratinjau ringkas tiap bagian, tombol "Kembalikan ke default".
- Pemilih aksi cepat: pilih tepat 4 dari katalog (urutan bisa diatur).
- Disimpan ke `dashboardLayout` (JSON berversi). Bagian baru di versi mendatang otomatis ditambahkan sebagai tersembunyi tanpa merusak susunan user.

### 4. Gerak & detail
- Bagian masuk dengan `FadeSlideIn` bertahap saat pertama kali tampil (bukan setiap rebuild).
- Tarik untuk menyegarkan (memicu reload + hitung ulang waktu).
- Banner data contoh dari F03 tetap tampil di atas hero bila aktif.
- Perubahan dari tab lain (centang tugas, tambah kelas) tercermin tanpa reload penuh, lewat `AppEventBus`.

## Definition of Done
- [ ] Hero benar untuk keenam kondisi di atas (jelaskan di walkthrough cara kamu mensimulasikan waktu, mis. lewat `Clock` palsu di mode debug).
- [ ] Tidak ada lagi kondisi yang menampilkan kelas hari lain dengan judul "Kelas <hari ini>".
- [ ] Susunan & visibilitas bagian serta 4 aksi cepat bisa diatur, bertahan setelah restart, dan "Kembalikan ke default" berfungsi.
- [ ] Beranda tetap mulus (tanpa jank terlihat) saat ticker per menit berjalan; rebuild hanya pada bagian yang berubah.
- [ ] Rapi di 360×640 & skala teks 1.3; terang & gelap.
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `feat(dashboard): …`.
