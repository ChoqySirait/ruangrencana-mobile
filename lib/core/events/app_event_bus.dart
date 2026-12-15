import 'dart:async';

/// Basis seluruh event sinkronisasi lintas-fitur RuangRencana.
sealed class AppEvent {
  const AppEvent();
}

/// Dipancarkan setelah tugas, subtugas, pengingat, atau kategori tugas berubah.
final class TasksChanged extends AppEvent {
  const TasksChanged({this.categoriesChanged = false});

  /// Bernilai `true` bila perubahan berasal dari mutasi kategori tugas
  /// (nama, warna, ikon, urutan, atau penghapusan kategori).
  final bool categoriesChanged;
}

/// Dipancarkan setelah mata kuliah, komponen penilaian, atau skor berubah.
final class CoursesChanged extends AppEvent {
  const CoursesChanged();
}

/// Dipancarkan setelah jadwal kuliah atau agenda akademik berubah.
final class SchedulesChanged extends AppEvent {
  const SchedulesChanged();
}

/// Dipancarkan setelah semester akademik ditambah, diubah, dihapus, atau diaktifkan.
final class TermChanged extends AppEvent {
  const TermChanged();
}

/// Dipancarkan setelah profil skala konversi nilai atau rentang nilainya berubah.
final class GradingScaleChanged extends AppEvent {
  const GradingScaleChanged();
}

/// Dipancarkan setelah pengaturan aplikasi (`AppSettings`) berubah.
final class SettingsChanged extends AppEvent {
  const SettingsChanged();
}

/// Dipancarkan setelah profil mahasiswa berubah.
final class ProfileChanged extends AppEvent {
  const ProfileChanged();
}

/// Dipancarkan saat tanggal kalender lokal berganti (tengah malam atau resume di hari berbeda).
final class DayChanged extends AppEvent {
  const DayChanged(this.date);

  final DateTime date;
}

/// Dipancarkan saat aplikasi kembali ke foreground dari background.
final class AppResumed extends AppEvent {
  const AppResumed();
}

/// Dipancarkan setelah seluruh repositori dimuat ulang secara massal
/// (mis. selesai onboarding, memuat data contoh, atau reset data).
final class DataReloaded extends AppEvent {
  const DataReloaded();
}

/// Event bus ringan berbasis `StreamController.broadcast` untuk menggantikan
/// rantai callback manual antar-ViewModel.
class AppEventBus {
  final StreamController<AppEvent> _controller =
      StreamController<AppEvent>.broadcast();

  /// Stream seluruh event aplikasi.
  Stream<AppEvent> get stream => _controller.stream;

  /// Stream tersaring hanya untuk jenis event [T].
  Stream<T> on<T extends AppEvent>() =>
      _controller.stream.where((event) => event is T).cast<T>();

  /// Memancarkan [event] ke seluruh pendengar aktif.
  void emit(AppEvent event) {
    if (_controller.isClosed) return;
    _controller.add(event);
  }

  /// Menutup controller ketika siklus hidup root aplikasi berakhir.
  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
