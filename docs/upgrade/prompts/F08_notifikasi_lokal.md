# F08 — Notifikasi Lokal yang Benar-Benar Berfungsi

## Peran
Senior Flutter/Android Engineer yang memahami penjadwalan alarm Android modern (Doze, izin notifikasi Android 13+, pembatasan *exact alarm* Android 14+, kebijakan Google Play).

## Tujuan
Mengganti toggle notifikasi "palsu" dengan sistem pengingat yang **andal, hemat baterai, jujur soal izin, dan bisa diatur**.

Temuan yang diselesaikan: **D1** (kritis).

## Ruang Lingkup

### 1. Dependensi & konfigurasi Android
- Tambah `flutter_local_notifications`, `timezone`, dan paket untuk membaca zona waktu perangkat (mis. `flutter_timezone`). Ikuti README terbaru plugin untuk: *core library desugaring* di Gradle, receiver manifest (`ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`), dan ikon notifikasi monokrom (`@drawable/ic_stat_ruangrencana`).
- Izin: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, dan `SCHEDULE_EXACT_ALARM` (hanya untuk mode "tepat waktu" opsional). **Jangan** memakai `USE_EXACT_ALARM` (dibatasi kebijakan Play untuk aplikasi jam alarm/kalender).
- Kanal notifikasi terpisah: **Pengingat kelas**, **Pengingat tugas**, **Ringkasan mingguan**, **Umum** (uji). Nama & deskripsi Bahasa Indonesia.

### 2. Arsitektur
- `NotificationPlanner` — **fungsi murni**: `plan({now, settings, activeTerm, schedules, academicEvents, tasks}) → List<PlannedNotification>` untuk jendela **14 hari** ke depan. Setiap item punya `id` deterministik (hash stabil dari jenis + id entitas + waktu kejadian, dalam rentang int 31-bit), `channel`, `scheduledAt` (lokal → `TZDateTime`), `title`, `body`, `payload` (rute deep link).
- `NotificationScheduler` — adaptor plugin: `sync(planned)` membandingkan dengan daftar yang sudah terjadwal (simpan registri id di `app_preferences` atau tabel kecil), membatalkan yang usang, menjadwalkan yang baru. Batas aman total notifikasi terjadwal ±64.
- `NotificationCoordinator` — memanggil `sync` (di-*debounce* ~1 detik) saat: bootstrap, `AppResumed`, `TasksChanged`, `CoursesChanged`, `SchedulesChanged`, `TermChanged`, `SettingsChanged`, perubahan zona waktu, dan setelah restore backup.
- Opsional tapi disarankan: tugas latar harian (`workmanager`) yang menjalankan ulang perencanaan agar pengingat tetap ada walau app tidak dibuka > 14 hari. Jika tidak stabil di versi Flutter proyek, tunda dan jelaskan.
- Mode default **inexact** (`AndroidScheduleMode.inexactAllowWhileIdle`). Jika user mengaktifkan "Pengingat tepat waktu" dan izin exact alarm diberikan → `exactAllowWhileIdle`; jika izin ditolak/dicabut → kembali ke inexact otomatis.

### 3. Aturan pengingat
- **Kelas**: `classReminderMinutes` (5/10/15/30/60) sebelum tiap sesi, hanya pada hari aktif, dalam rentang tanggal semester aktif, **tidak** pada tanggal libur (`academic_events` tipe libur). Isi: "Basis Data mulai 08.00 di R. 301 (15 menit lagi)".
- **Tugas**: setiap `offset_minutes` dari `assignment_reminders` (default dari settings untuk tugas baru). Tidak dijadwalkan untuk tugas selesai, tugas tanpa tenggat, atau waktu yang sudah lewat. Isi menyebut judul, mata kuliah/kategori, dan sisa waktu dalam bahasa natural.
- **Ringkasan mingguan**: pada `weeklySummaryWeekday` + `weeklySummaryTime`: jumlah kelas & tugas minggu depan, tugas terlambat. Teks dibuat saat perencanaan (diperbarui setiap `sync`).
- **Jam tenang** (opsional): pengingat tugas & ringkasan yang jatuh di jam tenang **dimajukan** ke tepat sebelum jam tenang dimulai; pengingat kelas tetap dikirim.
- Tidak ada notifikasi duplikat untuk kejadian yang sama.

### 4. Interaksi notifikasi
- Ketuk → buka rute terkait (detail tugas / detail mata kuliah / Beranda) lewat `go_router`, termasuk saat app dibuka dari keadaan mati (*cold start*).
- Aksi "Tandai selesai" pada pengingat tugas. Jika penanganan di *background isolate* dengan sqflite stabil, kerjakan langsung di latar; jika tidak, aksi membuka app lalu menandai selesai + snackbar Urungkan. Jelaskan pilihanmu.

### 5. UX izin (kontekstual, jujur)
- Jangan meminta izin saat app pertama kali dibuka. Minta saat user pertama kali mengaktifkan jenis pengingat apa pun atau menambah pengingat tugas: tampilkan sheet penjelasan singkat → dialog izin sistem.
- Jika izin ditolak: sakelar tetap tersimpan, tetapi Pengaturan menampilkan status "Notifikasi diblokir" dengan tombol "Buka pengaturan sistem".
- Untuk mode tepat waktu: jelaskan dampaknya pada baterai sebelum meminta izin.

### 6. Pengaturan → Notifikasi
Pindahkan tiga toggle lama dari Profil ke sini (Profil cukup menautkan). Isi: status izin; Pengingat kelas (on/off + menit sebelumnya); Pengingat tugas (on/off + offset default); Ringkasan mingguan (on/off + hari + jam); Jam tenang; Pengingat tepat waktu; tombol **Kirim notifikasi uji**; tautan ke pengaturan kanal sistem.

## Definition of Done
- [ ] Notifikasi uji muncul di perangkat/emulator Android 13+ setelah izin diberikan.
- [ ] Pengingat tugas & kelas terjadwal dengan benar; mengubah/menyelesaikan/menghapus tugas membatalkan/menjadwal ulang pengingatnya.
- [ ] Tidak ada pengingat kelas di hari libur atau di luar rentang semester.
- [ ] Setelah perangkat restart, pengingat tetap ada.
- [ ] Ketuk notifikasi membuka layar yang tepat, termasuk dari *cold start*.
- [ ] Izin ditolak ditangani dengan jelas; tidak ada crash.
- [ ] `NotificationPlanner` murni & tanpa dependensi plugin (siap diuji di F11).
- [ ] `dart format lib`, `flutter analyze lib` bersih, **dan** `flutter build apk --debug` sukses. Tidak menjalankan `flutter test`.
- [ ] Walkthrough berisi langkah uji manual (termasuk cara mempercepat uji dengan pengingat 1 menit di mode debug) + commit lokal `feat(notifications): …`.
