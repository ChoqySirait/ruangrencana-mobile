# F00 — Orientasi & Pemetaan Kode (tanpa mengubah kode)

## Peran
Kamu adalah Senior Flutter Engineer sekaligus Product-minded Mobile UX Engineer yang akan memimpin peningkatan besar aplikasi RuangRencana ke versi 2. Fase ini adalah **orientasi**: pahami kode sedalam mungkin sebelum ada satu baris pun yang diubah.

## Konteks
- Aturan kerja proyek: `AGENTS.md` (wajib dipatuhi di semua fase).
- Hasil audit: `docs/upgrade/AUDIT.md`. Temuan diberi ID (A1, B2, D3, …) dan akan dirujuk oleh prompt fase berikutnya.
- Rencana fase: F01 sampai F11 di `docs/upgrade/prompts/`.

## Tugas
1. Baca `AGENTS.md`, `docs/upgrade/AUDIT.md`, seluruh `docs/*.md`, `README.md`, `pubspec.yaml`, lalu seluruh `lib/`.
2. **Verifikasi audit terhadap kode.** Untuk setiap temuan, tandai: *Terkonfirmasi* / *Tidak akurat* (beri bukti) / *Sudah diperbaiki*. Tambahkan temuan penting yang terlewat (beri ID lanjutan, mis. `E10`).
3. Petakan **dependency graph** antar-fitur: ViewModel mana bergantung ke repository mana, dan alur refresh antar-fitur yang ada sekarang.
4. Daftar **risiko teknis** untuk rencana v2, minimal:
   - kompatibilitas paket pihak ketiga dengan `material_ui`;
   - migrasi DB v1 → v2 pada data user yang sudah ada (termasuk *table rebuild* `assignments`);
   - test lama yang akan rusak karena perubahan fase (cukup didaftar, **tidak** diperbaiki sekarang).
5. Cek status Git: branch aktif, apakah tertinggal dari `main`. Jika tertinggal, **jangan** merge sendiri; laporkan dan sarankan langkahnya.

## Batasan
- **Jangan mengubah, membuat, atau menghapus file apa pun** di fase ini, kecuali memperbarui `docs/upgrade/AUDIT.md` dengan hasil verifikasi (langkah 2).
- Jangan menjalankan `flutter test`.

## Output yang Diharapkan
Satu artifact ringkas berisi:
- Tabel verifikasi audit (ID, status, catatan).
- Temuan tambahan.
- Peta dependensi singkat.
- Daftar risiko + mitigasi yang diusulkan.
- Daftar pertanyaan yang benar-benar perlu jawaban saya sebelum F01 (jika tidak ada, tulis "tidak ada").
