# F04 — Tugas 2.0

## Peran
Senior Flutter Engineer yang terbiasa membangun aplikasi produktivitas kelas atas (setara Todoist/TickTick) dengan UX yang cepat dan memuaskan.

## Tujuan
Membuat pencatatan & penyelesaian tugas terasa **instan, fleksibel, dan menyenangkan**. Tugas tidak lagi wajib terikat mata kuliah, punya kategori, subtugas, pengingat, dan pengulangan.

Temuan yang diselesaikan: **B2, B3 (tugas), B5, C4, E2 (data), E5**.

## Ruang Lingkup

### 1. Responsivitas & data
- *Optimistic update* di `TasksViewModel`: centang/hapus/ubah langsung mengubah state lokal, lalu menulis ke DB; jika gagal, kembalikan state + snackbar ramah.
- Repository tidak lagi me-reload seluruh tabel setelah setiap mutasi; perbarui cache item yang berubah saja (K5), lalu pancarkan `TasksChanged`.
- Hitung daftar terfilter/terurut di ViewModel dengan memoisasi (hitung ulang hanya saat data/filter berubah). Pencarian di-*debounce* ~250 ms.

### 2. Daftar tugas
- **Pengelompokan default berdasarkan waktu** (bisa diganti di menu): *Terlambat*, *Hari ini*, *Besok*, *Minggu ini*, *Nanti*, *Tanpa tenggat*, *Selesai*. Header grup *sticky*, bisa diciutkan (`ExpandableSection`), menampilkan jumlah. Grup *Selesai* default terciut.
- Mode pengelompokan alternatif: per mata kuliah, per kategori, per prioritas.
- Filter lanjutan (bottom sheet): mata kuliah (termasuk "Pribadi"), kategori, prioritas, status. Filter aktif tampil sebagai chip yang bisa dihapus satu per satu.
- Kartu tugas baru: strip/titik warna mata kuliah atau kategori, judul, konteks (matkul/kategori), tenggat relatif, progres subtugas (mis. `2/5`), ikon pengingat bila ada, badge prioritas yang ringkas. Tidak menumpuk 3 badge sekaligus.
- **Gestur**: geser kanan = selesai/buka lagi, geser kiri = hapus (keduanya dengan latar warna + ikon yang muncul progresif, haptic di ambang). Hapus & selesai menampilkan snackbar **Urungkan**.
- Animasi: item selesai → `AnimatedCheckCircle`, lalu item berpindah grup dengan animasi (implisit/`AnimatedList`/`SliverAnimatedList`), bukan hilang tiba-tiba.
- `hideCompletedAfterDays` dan `urgentThresholdHours` dari settings dihormati.

### 3. Tambah cepat
- FAB → **bottom sheet tambah cepat**: field judul (autofokus), baris chip cepat: Tenggat (Hari ini/Besok/Minggu depan/Pilih…/Tanpa tenggat), Mata kuliah (atau Pribadi), Kategori, Prioritas. Tombol "Simpan" + "Detail lengkap" (membuka form penuh dengan isian yang sudah diketik).
- Jika dibuka dari halaman detail mata kuliah, mata kuliah terisi otomatis.
- Default tenggat: pukul 23.59 hari yang dipilih (bisa diubah).

### 4. Form penuh & detail
- Form halaman penuh: Judul, Mata kuliah (dropdown dengan warna; opsi "Pribadi / tanpa mata kuliah"), Kategori (kelola langsung: tambah kategori baru dari picker), Tenggat (tanggal + jam, 24 jam sesuai settings), Prioritas (`SegmentedButton`), **Subtugas** (daftar bisa ditambah, diurutkan dengan drag, dicentang), **Pengingat** (multi-pilih: saat tenggat, 1 jam, 3 jam, 1 hari, 2 hari, 1 minggu sebelumnya; default dari settings), **Ulangi** (Tidak / Setiap minggu / Setiap 2 minggu / Setiap bulan, opsional "sampai tanggal"), Catatan (multiline).
- Peringatan "perubahan belum disimpan" saat keluar dari form yang sudah diubah.
- Halaman detail: header berwarna lembut sesuai mata kuliah/kategori (dengan `Hero` dari kartu), status & tenggat besar, progres subtugas yang bisa dicentang langsung, daftar pengingat, catatan, aksi: Selesai, Ubah, Duplikat, Hapus.

### 5. Pengulangan (recurrence)
- `recurrence_rule` JSON: `{"freq":"weekly|biweekly|monthly","until":"<ISO date>|null"}`.
- Saat tugas berulang diselesaikan, buat **satu** instans berikutnya (judul, matkul, kategori, prioritas, pengingat, subtugas dengan status direset; `recurrence_parent_id` menunjuk induk). Jangan pra-generate banyak instans.
- Logika penghitungan tanggal berikutnya ditulis sebagai **fungsi murni** (siap diuji di F11), menangani akhir bulan (31 Jan → 28/29 Feb) dan zona waktu lokal.

### 6. Kategori
- Kelola kategori di Pengaturan → Tugas (tambah, ubah nama/warna/ikon dari palet kurasi, urutkan dengan drag, hapus). Menghapus kategori yang dipakai: konfirmasi yang menyebut jumlah tugas terdampak, tugas jadi tanpa kategori.
- Kategori sistem boleh diganti nama/warna tetapi tidak dihapus bila menjadi default; jelaskan aturan pilihanmu.

### 7. Pengaturan → Tugas
Urutan default, pengelompokan default, batas "mendesak" (24/48/72 jam), sembunyikan tugas selesai setelah (tidak pernah/1/7/30 hari), pengingat default untuk tugas baru, kelola kategori.

## Catatan Integrasi
- Jadwalkan/batalkan notifikasi **belum** dikerjakan di fase ini; cukup simpan data pengingat dan pancarkan event. Integrasi notifikasi di F08.
- Pastikan Kalender dan Beranda tetap benar dengan tugas pribadi (tanpa mata kuliah).

## Definition of Done
- [ ] Centang tugas terasa instan (tanpa jeda menunggu DB) dengan animasi + haptic + Urungkan.
- [ ] Bisa membuat tugas pribadi, berkategori, dengan subtugas, pengingat, dan pengulangan.
- [ ] Menyelesaikan tugas berulang membuat satu instans berikutnya dengan tanggal yang benar.
- [ ] Pengelompokan waktu & filter lanjutan berfungsi dan konsisten dengan hitungan di header.
- [ ] Swipe kiri/kanan berfungsi dengan aman (hapus selalu bisa diurungkan).
- [ ] Rapi di 360×640, skala teks 1.3, terang & gelap; aksesibel (aksi swipe juga tersedia lewat menu/semantics untuk TalkBack).
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough + commit lokal `feat(tasks): …`.
