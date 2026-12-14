# F06 — Akademik 2.0: Komponen Nilai, Target & Visualisasi Progres

## Peran
Senior Flutter Engineer dengan ketelitian numerik tinggi + Data-viz designer.

## Tujuan
Halaman Akademik berubah dari "tabel angka" menjadi **alat perencanaan**: user paham posisinya sekarang, tahu nilai minimal yang dibutuhkan, dan melihat tren semesternya. Kebenaran perhitungan adalah prioritas mutlak.

Temuan yang diselesaikan: **D6**, item roadmap Tahap 4 "nilai UAS minimal agar dapat huruf X".

## Aturan Perhitungan (tidak boleh dilanggar)
- Ikuti `docs/ACADEMIC_CALCULATION_RULES.md` dan `AcademicCalculator` yang ada. Rumus IPS/IPK tetap rata-rata berbobot SKS; **tidak** dibuat bisa diubah user.
- Semua logika baru berupa **fungsi murni** di `lib/core/utils/` (atau `lib/features/academic/domain/`), menerima input eksplisit, tanpa akses DB/`DateTime.now()`. Siap diuji di F11.
- Hasil yang mustahil dicapai harus dinyatakan jujur ("Tidak mungkin tercapai walau semua komponen tersisa bernilai 100"), bukan angka > 100.
- Batas ambang skala nilai memakai aturan pembulatan yang sudah ada (jangan membuat aturan baru yang bertentangan).

## Ruang Lingkup

### 1. "Nilai minimal yang dibutuhkan" per mata kuliah
- Fungsi `requiredScoreForTarget(components, targetMinScore)` → nilai rata-rata minimal pada komponen yang **belum dinilai** agar nilai akhir ≥ ambang huruf target; jika hanya satu komponen tersisa, sebutkan nilai untuk komponen itu (contoh: "UAS minimal 78,5 untuk A-").
- Tampilkan di tab **Penilaian** detail mata kuliah (dari F05): pilih huruf target (chip dari skala aktif) → hasil langsung berubah dengan `AnimatedCount`. Tunjukkan juga "huruf tertinggi yang masih mungkin" dan "huruf yang sudah terkunci" (minimal yang pasti didapat walau sisa komponen 0).
- Tangani: bobot belum 100%, komponen opsional (`is_required = 0`), semua komponen sudah dinilai, tidak ada komponen.

### 2. Editor komponen penilaian
- Daftar komponen bisa diurutkan dengan drag, ditambah dari **template cepat** (mis. "Tugas 20 / Kuis 10 / UTS 30 / UAS 40", "Praktikum 30 / UTS 30 / UAS 40") lalu disesuaikan.
- Bilah total bobot real-time (warna `success` tepat 100%, `warning` kurang/lebih) + pesan jelas. Simpan tetap diizinkan saat < 100% (nilai disebut "sementara"), tetapi beri peringatan.
- Input nilai 0–100 dengan keyboard desimal; koma & titik sama-sama diterima (`,` umum di Indonesia); penolakan (bukan *clamping* diam-diam) tetap dipertahankan.

### 3. Halaman Akademik
- **Hero**: IPK kumulatif besar (`AnimatedCount`), IPS semester aktif (sementara/resmi dibedakan jelas), SKS lulus / target SKS dengan *progress ring*.
- **Target IPK** (`targetIpk` di settings): kartu progres "IPK target 3,50 — butuh IPS rata-rata 3,62 di 3 semester tersisa" (pakai solver yang sudah ada di simulator bila memungkinkan; jangan menduplikasi logika). Jika belum di-set, tampilkan ajakan mengatur.
- **Grafik tren IPS per semester** (+ garis IPK kumulatif): gambar sendiri dengan `CustomPainter` (ringan, sesuai tema, beranimasi saat muncul, label sumbu terbaca, ketuk titik → tooltip nilai). Hanya pakai paket chart bila jelas kompatibel dengan `material_ui`.
- Distribusi huruf mutu semester aktif (bar horizontal sederhana).
- Daftar mata kuliah semester aktif: warna, nama, SKS, nilai sementara + huruf, progres bobot terisi; ketuk → detail.
- Riwayat semester (sudah ada): pertahankan, rapikan dengan `ExpandableSection` & warna.
- Empty state yang jelas bila belum ada nilai.

### 4. Simulator
- Rapikan visual sesuai F02; tambah pintasan "Simulasikan dari kondisi sekarang" yang mengisi nilai hipotetis = nilai sementara + sisa komponen.
- Isolasi dari data asli tetap terjamin (tidak ada penulisan DB).

### 5. Pengaturan → Akademik
Target IPK (opsional, 0,00–4,00 sesuai skala maksimal aktif), target SKS lulus (default 144), pintasan ke Skala Nilai & Semester.

## Definition of Done
- [ ] "Nilai minimal" benar untuk: 1 komponen tersisa, beberapa tersisa, tidak ada yang tersisa, target mustahil, target sudah pasti tercapai, bobot ≠ 100%.
- [ ] Input menerima `78,5` dan `78.5` dengan hasil sama.
- [ ] Grafik tren rapi di terang & gelap, 1 semester maupun 8+ semester.
- [ ] Target IPK & SKS bisa diatur dan tercermin di Akademik.
- [ ] Tidak ada duplikasi rumus; semua perhitungan baru berupa fungsi murni.
- [ ] `dart format lib`, `flutter analyze lib` bersih. Tidak menjalankan `flutter test`.
- [ ] Walkthrough (sertakan 3 contoh perhitungan manual yang kamu cek) + commit lokal `feat(academic): …`.
