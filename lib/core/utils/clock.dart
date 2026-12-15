/// Abstraksi penyedia waktu saat ini agar logika berbasis waktu dapat diuji
/// secara deterministik tanpa bergantung langsung pada `DateTime.now()`.
abstract class Clock {
  const Clock();

  /// Mengembalikan waktu lokal saat ini.
  DateTime now();
}

/// Implementasi default [Clock] yang membaca jam sistem perangkat.
class SystemClock extends Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
