import 'dart:async';

import '../events/app_event_bus.dart';
import '../utils/clock.dart';

/// Pemantau pergantian hari kalender lokal.
///
/// Menjadwalkan timer satu tembakan tepat menuju tengah malam lokal berikutnya
/// dan juga memeriksa perubahan tanggal setiap kali [AppResumed] diterima,
/// sehingga sapaan, status terlambat, dan jadwal hari ini selalu segar (E3).
class DayTicker {
  DayTicker({required this.eventBus, this.clock = const SystemClock()});

  final AppEventBus eventBus;
  final Clock clock;

  Timer? _midnightTimer;
  StreamSubscription<AppResumed>? _resumeSubscription;
  late DateTime _lastKnownDate;
  bool _started = false;

  /// Memulai pemantauan pergantian hari.
  void start() {
    if (_started) return;
    _started = true;
    _lastKnownDate = _dateOnly(clock.now());
    _scheduleNextMidnight();
    _resumeSubscription = eventBus.on<AppResumed>().listen((_) {
      checkDayChange();
    });
  }

  /// Memeriksa apakah hari kalender lokal telah berubah sejak pengecekan terakhir.
  void checkDayChange() {
    if (!_started) return;
    final today = _dateOnly(clock.now());
    if (today != _lastKnownDate) {
      _lastKnownDate = today;
      eventBus.emit(DayChanged(today));
      _scheduleNextMidnight();
    }
  }

  void _scheduleNextMidnight() {
    _midnightTimer?.cancel();
    final now = clock.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);
    final safeDelay = delay.isNegative ? const Duration(seconds: 5) : delay;

    _midnightTimer = Timer(safeDelay, () {
      checkDayChange();
      if (_started) {
        _scheduleNextMidnight();
      }
    });
  }

  /// Menghentikan timer dan membatalkan langganan event.
  void dispose() {
    _started = false;
    _midnightTimer?.cancel();
    _midnightTimer = null;
    unawaited(_resumeSubscription?.cancel());
    _resumeSubscription = null;
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}
